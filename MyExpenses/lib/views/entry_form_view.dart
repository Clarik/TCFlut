import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/entry_kind.dart';
import '../models/tracked_account.dart';
import '../view_models/ledger_view_model.dart';
import 'widgets/entry_labels.dart';
import 'widgets/formatting.dart';
import 'widgets/section_header.dart';

/// Records one entry. Shows Saving while it waits, and Retry (same request
/// ID) when the reply is lost.
class EntryFormView extends StatefulWidget {
  const EntryFormView({
    super.key,
    required this.ledger,
    required this.account,
    required this.kinds,
    required this.initialKind,
  });

  final LedgerViewModel ledger;
  final TrackedAccount account;

  /// The kinds this user may record here.
  final List<EntryKind> kinds;
  final EntryKind initialKind;

  @override
  State<EntryFormView> createState() => _EntryFormViewState();
}

class _EntryFormViewState extends State<EntryFormView> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _category = TextEditingController();
  final _detail = TextEditingController();
  late EntryKind _kind = widget.initialKind;
  late String? _date = _defaultDate(widget.initialKind);
  bool _dateChanged = false;

  @override
  void initState() {
    super.initState();
    // Forget an old failed write, so its error is not shown here.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.ledger.discardPending(),
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    _category.dispose();
    _detail.dispose();
    super.dispose();
  }

  /// A new purchase starts at today. Money movements start with no date.
  static String? _defaultDate(EntryKind kind) =>
      kind.isPurchase ? toIsoDate(DateTime.now()) : null;

  String get _title {
    if (widget.kinds.length > 1) return 'Add entry';
    return widget.kinds.single == EntryKind.spentFromAdvance
        ? 'Add spending'
        : 'Add expense';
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

  String? _validateAmount(String? text) {
    final value = int.tryParse(text ?? '');
    if (value == null || value <= 0) return 'Enter an amount above zero.';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final draft = EntryDraft(
      accountId: widget.account.id,
      kind: _kind,
      amountMinor: int.parse(_amount.text),
      occurredOn: _date,
      category: _kind.isPurchase ? _clean(_category.text) : null,
      detail: _clean(_detail.text),
    );
    await _finish(() => widget.ledger.saveEntry(draft));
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

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final theme = Theme.of(context);
        final saving = ledger.saving;
        final canRetry = ledger.canRetry;
        final locked = saving || canRetry;
        return Scaffold(
          appBar: AppBar(title: Text(_title)),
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
                        widget.account.displayName,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      if (widget.kinds.length > 1) ...[
                        DropdownButtonFormField<EntryKind>(
                          key: const Key('kind'),
                          initialValue: _kind,
                          decoration: const InputDecoration(
                            labelText: 'What happened',
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            for (final kind in widget.kinds)
                              DropdownMenuItem(
                                value: kind,
                                child: Text(
                                  entryTitle(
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
                        text: entryEffect(_kind, ownerView: ledger.isOwner),
                        background: theme.colorScheme.secondaryContainer,
                        foreground: theme.colorScheme.onSecondaryContainer,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const Key('amount'),
                        controller: _amount,
                        enabled: !locked,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(12),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Amount',
                          helperText: 'Whole number',
                          border: OutlineInputBorder(),
                        ),
                        validator: _validateAmount,
                      ),
                      const SizedBox(height: 16),
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Date (optional)',
                          border: OutlineInputBorder(),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _date == null
                                    ? 'Date not recorded'
                                    : formatDate(_date!),
                                key: const Key('date'),
                              ),
                            ),
                            TextButton(
                              onPressed: locked ? null : _pickDate,
                              child: Text(
                                _date == null ? 'Set date' : 'Change',
                              ),
                            ),
                            if (_date != null)
                              IconButton(
                                key: const Key('clear-date'),
                                tooltip: 'Clear date',
                                icon: const Icon(Icons.clear),
                                onPressed: locked ? null : _clearDate,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_kind.isPurchase) ...[
                        TextFormField(
                          key: const Key('category'),
                          controller: _category,
                          enabled: !locked,
                          decoration: const InputDecoration(
                            labelText: 'Category (optional)',
                            hintText: 'Food, Travel, Books…',
                            border: OutlineInputBorder(),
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
                        decoration: const InputDecoration(
                          labelText: 'Note (optional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (ledger.saveError != null) ...[
                        _NoteBox(
                          icon: Icons.error_outline,
                          text: canRetry
                              ? '${ledger.saveError}\nRetry sends the same '
                                    'entry. It is counted only once.'
                              : ledger.saveError!,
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
                                child: const Text('Retry'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: _discard,
                              child: const Text('Discard'),
                            ),
                          ],
                        )
                      else
                        FilledButton(
                          key: const Key('save'),
                          onPressed: saving ? null : _save,
                          child: saving
                              ? const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox.square(
                                      dimension: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Text('Saving…'),
                                  ],
                                )
                              : const Text('Save'),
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
