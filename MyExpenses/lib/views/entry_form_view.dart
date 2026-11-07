import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/entry_kind.dart';
import '../models/ledger_entry.dart';
import '../models/tracked_account.dart';
import '../view_models/ledger_view_model.dart';
import 'widgets/entry_labels.dart';
import 'widgets/l10n.dart';
import 'widgets/section_header.dart';

/// What the owner can record in a tracked account.
const ownerPartyKinds = [
  EntryKind.paidForParty,
  EntryKind.advanceToParty,
  EntryKind.repaymentReceived,
  EntryKind.partyPaidForMe,
  EntryKind.repaymentSent,
  EntryKind.spentFromAdvance,
];

/// What the owner can record in [account].
List<EntryKind> ownerKindsFor(TrackedAccount account) =>
    account.isPersonal ? const [EntryKind.personalExpense] : ownerPartyKinds;

/// Whether the owner can fix [entry] with the form. Imported entries, such
/// as an opening balance, can only be voided.
bool canFix(LedgerViewModel ledger, LedgerEntry entry) {
  final account = ledger.accountFor(entry.accountId);
  return ledger.isOwner &&
      account != null &&
      ownerKindsFor(account).contains(entry.kind);
}

/// Opens the form filled with [entry]. Saving voids [entry] and saves the
/// new values in its place.
void openFixForm(
  BuildContext context,
  LedgerViewModel ledger,
  LedgerEntry entry,
) {
  final account = ledger.accountFor(entry.accountId);
  if (account == null) return;
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => EntryFormView(
        ledger: ledger,
        account: account,
        kinds: ownerKindsFor(account),
        initialKind: entry.kind,
        replaces: entry,
      ),
    ),
  );
}

/// Records one entry, or fixes one. Shows Saving while it waits, and Retry
/// (same request ID) when the reply is lost.
class EntryFormView extends StatefulWidget {
  const EntryFormView({
    super.key,
    required this.ledger,
    required this.account,
    required this.kinds,
    required this.initialKind,
    this.initialAmountMinor,
    this.replaces,
  });

  final LedgerViewModel ledger;
  final TrackedAccount account;

  /// The kinds this user may record here.
  final List<EntryKind> kinds;
  final EntryKind initialKind;

  /// Fills in the amount, as Settle up does.
  final int? initialAmountMinor;

  /// The entry being fixed. The form starts with its values.
  final LedgerEntry? replaces;

  @override
  State<EntryFormView> createState() => _EntryFormViewState();
}

class _EntryFormViewState extends State<EntryFormView> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController();
  late final _category = TextEditingController(
    text: widget.replaces?.category ?? '',
  );
  late final _detail = TextEditingController(
    text: widget.replaces?.detail ?? '',
  );
  final _categoryFocus = FocusNode();
  late EntryKind _kind = widget.initialKind;
  late String? _date = widget.replaces == null
      ? _defaultDate(widget.initialKind)
      : widget.replaces!.occurredOn;

  /// A fix keeps the old date when the kind changes.
  late bool _dateChanged = widget.replaces != null;

  @override
  void initState() {
    super.initState();
    // Forget an old failed write, so its error is not shown here.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.ledger.discardPending(),
    );
  }

  bool _amountFilled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Once: the text uses the language's decimal separator, like "12,50".
    if (_amountFilled) return;
    _amountFilled = true;
    final start = widget.replaces?.amountMinor ?? widget.initialAmountMinor;
    if (start != null) _amount.text = context.amounts.toInput(start);
  }

  @override
  void dispose() {
    _amount.dispose();
    _category.dispose();
    _detail.dispose();
    _categoryFocus.dispose();
    super.dispose();
  }

  /// A new purchase starts at today. Money movements start with no date.
  static String? _defaultDate(EntryKind kind) =>
      kind.isPurchase ? toIsoDate(DateTime.now()) : null;

  String _title(AppLocalizations l10n) {
    if (widget.replaces != null) return l10n.fixEntryTitle;
    if (widget.kinds.length > 1) return l10n.addEntry;
    return widget.kinds.single == EntryKind.spentFromAdvance
        ? l10n.addSpending
        : l10n.addExpense;
  }

  void _setKind(EntryKind kind) {
    setState(() {
      _kind = kind;
      if (!_dateChanged) _date = _defaultDate(kind);
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date == null ? now : DateTime.parse(_date!),
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return;
    setState(() {
      _date = toIsoDate(picked);
      _dateChanged = true;
    });
  }

  void _clearDate() {
    setState(() {
      _date = null;
      _dateChanged = true;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ledger = widget.ledger;
    final draft = EntryDraft(
      accountId: widget.account.id,
      kind: _kind,
      amountMinor: AmountFormat.parse(_amount.text)!,
      occurredOn: _date,
      category: _kind.isPurchase ? ledger.knownSpelling(_category.text) : null,
      detail: _clean(_detail.text),
    );
    final original = widget.replaces;
    if (original == null) return _finish(() => ledger.saveEntry(draft));
    if (draft == EntryDraft.fromEntry(original)) {
      // Nothing changed, so there is nothing to fix.
      Navigator.of(context).pop();
      return;
    }
    await _finish(() => ledger.fixEntry(original, draft));
  }

  Future<void> _finish(Future<bool> Function() action) async {
    final saved = await action();
    if (saved && mounted) Navigator.of(context).pop();
  }

  /// Leaves without retrying. The account screen reloads, so it shows
  /// whether the entry was saved after all.
  void _discard() {
    final ledger = widget.ledger;
    ledger.discardPending();
    ledger.loadAccounts();
    ledger.refreshHistory();
    Navigator.of(context).pop();
  }

  static String? _clean(String text) =>
      text.trim().isEmpty ? null : text.trim();

  /// Categories used before that contain what the user typed.
  Iterable<String> _categoryOptions(TextEditingValue value) {
    final typed = value.text.trim().toLowerCase();
    return widget.ledger.knownCategories.where((category) {
      final lower = category.toLowerCase();
      return lower != typed && lower.contains(typed);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final theme = Theme.of(context);
        final saving = ledger.saving;
        final canRetry = ledger.canRetry;
        final locked = saving || canRetry;
        final saveError = ledger.saveError;
        return Scaffold(
          appBar: AppBar(title: Text(_title(l10n))),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                PageWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.accountName(widget.account),
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      if (widget.replaces != null) ...[
                        _NoteBox(
                          icon: Icons.edit_note,
                          text: l10n.fixEntryNote,
                          background: theme.colorScheme.tertiaryContainer,
                          foreground: theme.colorScheme.onTertiaryContainer,
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (widget.kinds.length > 1) ...[
                        DropdownButtonFormField<EntryKind>(
                          key: const Key('kind'),
                          initialValue: _kind,
                          decoration: InputDecoration(
                            labelText: l10n.whatHappened,
                            border: const OutlineInputBorder(),
                          ),
                          items: [
                            for (final kind in widget.kinds)
                              DropdownMenuItem(
                                value: kind,
                                child: Text(
                                  entryTitle(
                                    l10n,
                                    kind,
                                    ownerView: ledger.isOwner,
                                    ownerName: ledger.ownerName,
                                  ),
                                ),
                              ),
                          ],
                          onChanged: locked
                              ? null
                              : (kind) {
                                  if (kind != null) _setKind(kind);
                                },
                        ),
                        const SizedBox(height: 12),
                      ],
                      _NoteBox(
                        icon: Icons.info_outline,
                        text: entryEffect(
                          l10n,
                          _kind,
                          ownerView: ledger.isOwner,
                        ),
                        background: theme.colorScheme.secondaryContainer,
                        foreground: theme.colorScheme.onSecondaryContainer,
                      ),
                      const SizedBox(height: 16),
                      ListenableBuilder(
                        listenable: _amount,
                        builder: (context, _) {
                          final typed = AmountFormat.parse(_amount.text);
                          return TextFormField(
                            key: const Key('amount'),
                            controller: _amount,
                            enabled: !locked,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp('[0-9.,]'),
                              ),
                              LengthLimitingTextInputFormatter(16),
                            ],
                            decoration: InputDecoration(
                              labelText: l10n.amountLabel,
                              // Shows "1,500,000", so a missing or extra
                              // zero is easy to see.
                              helperText: typed == null || typed <= 0
                                  ? l10n.amountHelper
                                  : l10n.amountPreview(
                                      context.amounts.formatTyped(typed),
                                    ),
                              border: const OutlineInputBorder(),
                            ),
                            validator: (text) {
                              final value = AmountFormat.parse(text ?? '');
                              return value == null || value <= 0
                                  ? l10n.amountInvalid
                                  : null;
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      InputDecorator(
                        decoration: InputDecoration(
                          labelText: l10n.dateOptional,
                          border: const OutlineInputBorder(),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _date == null
                                    ? l10n.dateNotRecorded
                                    : l10n.formatDate(_date!),
                                key: const Key('date'),
                              ),
                            ),
                            TextButton(
                              onPressed: locked ? null : _pickDate,
                              child: Text(
                                _date == null ? l10n.setDate : l10n.changeDate,
                              ),
                            ),
                            if (_date != null)
                              IconButton(
                                key: const Key('clear-date'),
                                tooltip: l10n.clearDate,
                                icon: const Icon(Icons.clear),
                                onPressed: locked ? null : _clearDate,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_kind.isPurchase) ...[
                        Autocomplete<String>(
                          textEditingController: _category,
                          focusNode: _categoryFocus,
                          optionsBuilder: _categoryOptions,
                          fieldViewBuilder:
                              (context, controller, focusNode, onSubmitted) =>
                                  TextFormField(
                                    key: const Key('category'),
                                    controller: controller,
                                    focusNode: focusNode,
                                    enabled: !locked,
                                    textCapitalization:
                                        TextCapitalization.sentences,
                                    decoration: InputDecoration(
                                      labelText: l10n.categoryOptional,
                                      hintText: l10n.categoryHint,
                                      border: const OutlineInputBorder(),
                                    ),
                                    onFieldSubmitted: (_) => onSubmitted(),
                                  ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        key: const Key('note'),
                        controller: _detail,
                        enabled: !locked,
                        minLines: 1,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: l10n.noteOptional,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (saveError != null) ...[
                        _NoteBox(
                          icon: Icons.error_outline,
                          text: canRetry
                              ? '${l10n.ledgerProblem(saveError)}\n'
                                    '${l10n.entryRetryNote}'
                              : l10n.ledgerProblem(saveError),
                          background: theme.colorScheme.errorContainer,
                          foreground: theme.colorScheme.onErrorContainer,
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (canRetry)
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                key: const Key('retry'),
                                onPressed: () => _finish(ledger.retry),
                                child: Text(l10n.retry),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: _discard,
                              child: Text(l10n.discard),
                            ),
                          ],
                        )
                      else
                        FilledButton(
                          key: const Key('save'),
                          onPressed: saving ? null : _save,
                          child: saving
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const SizedBox.square(
                                      dimension: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(l10n.saving),
                                  ],
                                )
                              : Text(l10n.save),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NoteBox extends StatelessWidget {
  const _NoteBox({
    required this.icon,
    required this.text,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: foreground, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: foreground)),
          ),
        ],
      ),
    );
  }
}
