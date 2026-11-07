import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/entry_kind.dart';
import '../models/ledger_entry.dart';
import '../models/tracked_account.dart';
import '../view_models/ledger_view_model.dart';
import 'widgets/category_dialog.dart';
import 'widgets/entry_labels.dart';
import 'widgets/l10n.dart';
import 'widgets/section_header.dart';

/// Opens the form filled with [entry]. Saving changes it in place.
void openEditForm(
  BuildContext context,
  LedgerViewModel ledger,
  LedgerEntry entry,
) {
  final account = ledger.accountFor(entry.accountId);
  if (account == null) return;
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          EntryFormView(ledger: ledger, account: account, editing: entry),
    ),
  );
}

/// Records one entry, or edits one. Shows Saving while it waits, and Retry
/// (same request ID) when the reply is lost.
class EntryFormView extends StatefulWidget {
  const EntryFormView({
    super.key,
    required this.ledger,
    required this.account,
    this.initialKind = EntryKind.sent,
    this.initialAmountMinor,
    this.editing,
  });

  final LedgerViewModel ledger;
  final TrackedAccount account;
  final EntryKind initialKind;

  /// Fills in the amount, as Settle up does.
  final int? initialAmountMinor;

  /// The entry being edited. The form starts with its values.
  final LedgerEntry? editing;

  @override
  State<EntryFormView> createState() => _EntryFormViewState();
}

class _EntryFormViewState extends State<EntryFormView> {
  /// The dropdown value for "No category".
  static const _none = '';

  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController();
  late final _detail = TextEditingController(
    text: widget.editing?.detail ?? '',
  );
  late EntryKind _kind = widget.editing?.kind ?? widget.initialKind;

  /// A new entry starts at today. An edit keeps the entry's date.
  late String? _date = widget.editing == null
      ? toIsoDate(DateTime.now())
      : widget.editing!.occurredOn;

  /// The chosen category name, or [_none].
  late String _category = widget.editing?.category ?? _none;

  bool _amountFilled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Forget an old failed write, so its error is not shown here.
      widget.ledger.discardPending();
      widget.ledger.loadCategories();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Once: the text uses the language's decimal separator, like "12,50".
    if (_amountFilled) return;
    _amountFilled = true;
    final start = widget.editing?.amountMinor ?? widget.initialAmountMinor;
    if (start != null) _amount.text = context.amounts.toInput(start);
  }

  @override
  void dispose() {
    _amount.dispose();
    _detail.dispose();
    super.dispose();
  }

  String get _name => widget.account.displayName;

  /// The chosen category as the list spells it now. A name that is not in
  /// the list (a deleted category on an edited entry) stays as it is.
  String _selected(List<Category> categories) {
    if (_category == _none) return _none;
    final key = categoryKey(_category);
    for (final c in categories) {
      if (c.key == key) return c.name;
    }
    return _category;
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
    setState(() => _date = toIsoDate(picked));
  }

  Future<void> _newCategory() async {
    final added = await showNewCategoryDialog(context, widget.ledger);
    if (added != null && mounted) setState(() => _category = added.name);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final ledger = widget.ledger;
    final category = _selected(ledger.categories ?? const []);
    final draft = EntryDraft(
      accountId: widget.account.id,
      kind: _kind,
      amountMinor: AmountFormat.parse(_amount.text)!,
      occurredOn: _date,
      category: category == _none ? null : category,
      detail: _detail.text.trim().isEmpty ? null : _detail.text.trim(),
    );
    final original = widget.editing;
    if (original == null) return _finish(() => ledger.saveEntry(draft));
    if (draft == EntryDraft.fromEntry(original)) {
      // Nothing changed, so there is nothing to save.
      Navigator.of(context).pop();
      return;
    }
    await _finish(() => ledger.editEntry(original, draft));
  }

  Future<void> _finish(Future<bool> Function() action) async {
    final saved = await action();
    if (saved && mounted) Navigator.of(context).pop();
  }

  /// Leaves without retrying. The person's screen reloads, so it shows
  /// whether the entry was saved after all.
  void _discard() {
    final ledger = widget.ledger;
    ledger.discardPending();
    ledger.loadAccounts();
    ledger.refreshHistory();
    Navigator.of(context).pop();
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
        final categories = ledger.categories ?? const <Category>[];
        final selected = _selected(categories);
        final inList =
            selected == _none || categories.any((c) => c.name == selected);
        return Scaffold(
          appBar: AppBar(
            title: Text(
              widget.editing == null ? l10n.newEntryTitle : l10n.editEntryTitle,
            ),
          ),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                PageWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SegmentedButton<EntryKind>(
                        key: const Key('kind'),
                        showSelectedIcon: false,
                        segments: [
                          for (final kind in EntryKind.values)
                            ButtonSegment(
                              value: kind,
                              icon: Icon(kindIcon(kind)),
                              label: Text(
                                kindChoice(l10n, kind, _name),
                                key: Key('kind-${kind.wireName}'),
                              ),
                            ),
                        ],
                        selected: {_kind},
                        onSelectionChanged: locked
                            ? null
                            : (kinds) => setState(() => _kind = kinds.single),
                      ),
                      const SizedBox(height: 12),
                      _NoteBox(
                        icon: Icons.info_outline,
                        text: entryEffect(l10n, _kind, _name),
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
                                onPressed: locked
                                    ? null
                                    : () => setState(() => _date = null),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      InputDecorator(
                        decoration: InputDecoration(
                          labelText: l10n.categoryLabel,
                          border: const OutlineInputBorder(),
                          contentPadding: const EdgeInsets.fromLTRB(
                            12,
                            4,
                            4,
                            4,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  key: const Key('category'),
                                  isExpanded: true,
                                  value: selected,
                                  items: [
                                    DropdownMenuItem(
                                      value: _none,
                                      child: Text(l10n.noCategory),
                                    ),
                                    for (final c in categories)
                                      DropdownMenuItem(
                                        value: c.name,
                                        child: Text(c.name),
                                      ),
                                    // An edited entry may keep its deleted
                                    // category. Until the list loads, its
                                    // name shows.
                                    if (!inList)
                                      DropdownMenuItem(
                                        value: selected,
                                        child: Text(
                                          ledger.categories == null
                                              ? selected
                                              : l10n.deletedCategory,
                                        ),
                                      ),
                                  ],
                                  onChanged: locked
                                      ? null
                                      : (value) => setState(
                                          () => _category = value ?? _none,
                                        ),
                                ),
                              ),
                            ),
                            TextButton.icon(
                              key: const Key('new-category'),
                              onPressed: locked || ledger.changingCategories
                                  ? null
                                  : _newCategory,
                              icon: const Icon(Icons.add),
                              label: Text(l10n.newCategory),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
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
