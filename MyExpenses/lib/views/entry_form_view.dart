import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/entry_kind.dart';
import '../models/ledger_entry.dart';
import '../models/tracked_account.dart';
import '../repositories/ledger_repository.dart'
    show maxAmountMinor, maxNoteLength;
import '../view_models/ledger_view_model.dart';
import 'widgets/category_dialog.dart';
import 'widgets/entry_labels.dart';
import 'widgets/l10n.dart';
import 'widgets/person_dialog.dart';
import 'widgets/text_limit.dart';

/// Opens the form filled with [entry]. Saving changes it in place.
void openEditForm(
  BuildContext context,
  LedgerViewModel ledger,
  LedgerEntry entry,
) {
  final account = ledger.accountFor(entry.accountId);
  if (account == null) return;
  showEntryForm(
    context,
    EntryFormView(ledger: ledger, account: account, editing: entry),
  );
}

/// Opens the form for a new entry with any person: the form asks who it is
/// with. After saving, a message says what was saved.
void openQuickAdd(BuildContext context, LedgerViewModel ledger) {
  showEntryForm(context, EntryFormView(ledger: ledger));
}

/// Opens [form] as a popup. A tap outside closes it (not while it saves).
Future<void> showEntryForm(BuildContext context, EntryFormView form) =>
    showDialog<void>(context: context, builder: (_) => form);

/// Records one entry, or edits one, in a popup (see [showEntryForm]). Shows Saving while it waits, and Retry
/// (same request ID) when the reply is lost.
class EntryFormView extends StatefulWidget {
  const EntryFormView({
    super.key,
    required this.ledger,
    this.account,
    this.initialKind = EntryKind.sent,
    this.editing,
  });

  final LedgerViewModel ledger;

  /// The person. Null for a quick add: then the form has a person field.
  final TrackedAccount? account;
  final EntryKind initialKind;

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

  /// The chosen person. A quick add with only one person starts with them.
  late String? _accountId = widget.account?.id ?? _onlyPerson();

  /// Save was pressed with no person chosen.
  bool _personMissing = false;

  bool get _quickAdd => widget.account == null;

  String? _onlyPerson() {
    final people = widget.ledger.accountList?.accounts ?? const [];
    return people.length == 1 ? people.single.account.id : null;
  }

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
    final start = widget.editing?.amountMinor;
    if (start != null) _amount.text = context.amounts.toInput(start);
  }

  @override
  void dispose() {
    _amount.dispose();
    _detail.dispose();
    super.dispose();
  }

  /// The person's name, or null while a quick add has no person.
  String? get _name {
    final id = _accountId;
    if (id == null) return null;
    return widget.ledger.accountFor(id)?.displayName ??
        widget.account?.displayName;
  }

  /// Adds a person from a quick add, and picks them.
  Future<void> _newPerson() async {
    final ledger = widget.ledger;
    final before = {
      for (final s in ledger.accountList?.accounts ?? const []) s.account.id,
    };
    await showAddPersonDialog(context, ledger);
    if (!mounted) return;
    final added = [
      for (final s in ledger.accountList?.accounts ?? const [])
        if (!before.contains(s.account.id)) s.account.id,
    ];
    if (added.length == 1) {
      setState(() {
        _accountId = added.single;
        _personMissing = false;
      });
    }
  }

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
    final initial = _date == null ? DateTime.now() : DateTime.parse(_date!);
    final limits = pickerLimits([initial]);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: limits.first,
      lastDate: limits.last,
    );
    if (picked == null) return;
    setState(() => _date = toIsoDate(picked));
  }

  Future<void> _newCategory() async {
    final added = await showNewCategoryDialog(context, widget.ledger);
    if (added != null && mounted) setState(() => _category = added.name);
  }

  Future<void> _save() async {
    final valid = _formKey.currentState!.validate();
    final accountId = _accountId;
    if (accountId == null) setState(() => _personMissing = true);
    if (!valid || accountId == null) return;
    final ledger = widget.ledger;
    final category = _selected(ledger.categories ?? const []);
    final draft = EntryDraft(
      accountId: accountId,
      kind: _kind,
      amountMinor: AmountFormat.parse(_amount.text)!,
      occurredOn: _date,
      category: category == _none ? null : category,
      detail: _detail.text.trim().isEmpty ? null : _detail.text.trim(),
    );
    final original = widget.editing;
    if (original == null) {
      final onSaved = _savedMessage();
      return _finish(() => ledger.saveEntry(draft, onSaved: onSaved));
    }
    if (draft == EntryDraft.fromEntry(original)) {
      // Nothing changed, so there is nothing to save.
      Navigator.of(context).pop();
      return;
    }
    await _finish(() => ledger.editEntry(original, draft));
  }

  /// A quick add says what was saved, on the main screen after the form
  /// closes. Null for the other forms.
  void Function(LedgerEntry entry)? _savedMessage() {
    if (!_quickAdd || widget.editing != null) return null;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final amounts = context.amounts;
    final name = _name ?? '';
    return (entry) => messenger.showSnackBar(
      SnackBar(
        content: Text(
          l10n.entrySaved(
            entryTitle(l10n, entry.kind, name),
            amounts.format(entry.amountMinor),
          ),
        ),
      ),
    );
  }

  Future<void> _finish(Future<bool> Function() action) async {
    final saved = await action();
    if (saved && mounted) Navigator.of(context).pop();
  }

  /// Leaves without retrying. Everything reloads (see
  /// [LedgerViewModel.discardPending]), so the screens show whether the
  /// entry was saved after all.
  void _discard() {
    widget.ledger.discardPending();
    Navigator.of(context).pop();
  }

  /// Who the entry is with, for a quick add. "New person" adds one.
  Widget _personField(BuildContext context, bool locked) {
    final l10n = context.l10n;
    final ledger = widget.ledger;
    final people = ledger.accountList?.accounts ?? const [];
    final value = people.any((s) => s.account.id == _accountId)
        ? _accountId
        : null;
    return InputDecorator(
      decoration: InputDecoration(
        labelText: l10n.personLabel,
        errorText: _personMissing && value == null ? l10n.personRequired : null,
        contentPadding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      ),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                key: const Key('person'),
                isExpanded: true,
                value: value,
                hint: Text(l10n.personRequired),
                items: [
                  for (final s in people)
                    DropdownMenuItem(
                      value: s.account.id,
                      child: Text(
                        s.account.displayName,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: locked
                    ? null
                    : (id) => setState(() {
                        _accountId = id;
                        _personMissing = false;
                      }),
              ),
            ),
          ),
          TextButton.icon(
            key: const Key('new-person'),
            onPressed: locked ? null : _newPerson,
            icon: const Icon(Icons.person_add_alt),
            label: Text(l10n.newPerson),
          ),
        ],
      ),
    );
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
        final title = widget.editing == null
            ? l10n.newEntryTitle
            : l10n.editEntryTitle;
        // A popup over the screen. A tap outside, Back, or the close
        // button closes it, but not while it saves.
        return PopScope(
          canPop: !saving,
          onPopInvokedWithResult: (didPop, _) {
            // After a lost reply this reloads everything, as Discard does.
            if (didPop) ledger.discardPending();
          },
          child: Dialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 24,
            ),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(title, style: theme.textTheme.titleLarge),
                        ),
                        IconButton(
                          key: const Key('close-form'),
                          tooltip: l10n.close,
                          icon: const Icon(Icons.close),
                          onPressed: saving
                              ? null
                              : () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: Form(
                      key: _formKey,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_quickAdd) ...[
                              _personField(context, locked),
                              const SizedBox(height: 16),
                            ],
                            SegmentedButton<EntryKind>(
                              key: const Key('kind'),
                              showSelectedIcon: false,
                              segments: [
                                for (final kind in EntryKind.values)
                                  ButtonSegment(
                                    value: kind,
                                    icon: Icon(kindIcon(kind)),
                                    label: Text(switch ((_name, kind)) {
                                      (final String name, _) => kindChoice(
                                        l10n,
                                        kind,
                                        name,
                                      ),
                                      (null, EntryKind.sent) =>
                                        l10n.kindSentGeneric,
                                      (null, EntryKind.received) =>
                                        l10n.kindReceivedGeneric,
                                    }, key: Key('kind-${kind.wireName}')),
                                  ),
                              ],
                              selected: {_kind},
                              onSelectionChanged: locked
                                  ? null
                                  : (kinds) =>
                                        setState(() => _kind = kinds.single),
                            ),
                            const SizedBox(height: 12),
                            _NoteBox(
                              icon: Icons.info_outline,
                              text: _name == null
                                  ? l10n.choosePersonFirst
                                  : entryEffect(l10n, _kind, _name!),
                              background: theme.colorScheme.secondaryContainer,
                              foreground:
                                  theme.colorScheme.onSecondaryContainer,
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
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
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
                                  ),
                                  validator: (text) {
                                    final value = AmountFormat.parse(
                                      text ?? '',
                                    );
                                    if (value == null || value <= 0) {
                                      return l10n.amountInvalid;
                                    }
                                    if (value > maxAmountMinor) {
                                      return l10n.amountTooLarge(
                                        context.amounts.formatTyped(
                                          maxAmountMinor,
                                        ),
                                      );
                                    }
                                    return null;
                                  },
                                );
                              },
                            ),
                            const SizedBox(height: 16),
                            InputDecorator(
                              decoration: InputDecoration(
                                labelText: l10n.dateOptional,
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
                                      _date == null
                                          ? l10n.setDate
                                          : l10n.changeDate,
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
                                                () =>
                                                    _category = value ?? _none,
                                              ),
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    key: const Key('new-category'),
                                    onPressed:
                                        locked || ledger.changingCategories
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
                              // The server refuses a longer note.
                              inputFormatters: const [
                                Utf16LengthLimit(maxNoteLength),
                              ],
                              decoration: InputDecoration(
                                labelText: l10n.noteOptional,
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
                                      onPressed: () {
                                        final onSaved = _savedMessage();
                                        _finish(
                                          () => ledger.retry(onSaved: onSaved),
                                        );
                                      },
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
                    ),
                  ),
                ],
              ),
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
