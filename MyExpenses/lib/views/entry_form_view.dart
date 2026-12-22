import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/entry_kind.dart';
import '../models/ledger_entry.dart';
import '../models/tracked_account.dart';
import '../repositories/ledger_repository.dart'
    show maxAmountMinor, maxNoteLength;
import '../view_models/ledger_view_model.dart';
import 'widgets/amount_shortcuts.dart';
import 'widgets/category_dialog.dart';
import 'widgets/category_icon.dart';
import 'widgets/entry_actions.dart' show runWithFeedback;
import 'widgets/entry_labels.dart';
import 'widgets/l10n.dart';
import 'widgets/menu_field.dart';
import 'widgets/note_box.dart';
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
  final _amountFocus = FocusNode();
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

  /// Off until a save finds a mistake. Then the fields check themselves as
  /// the user types, so a fixed amount loses its error at once and shows
  /// the "You entered" preview again.
  var _validateMode = AutovalidateMode.disabled;

  bool get _quickAdd => widget.account == null;

  /// The form as it opened, to tell whether anything was changed.
  late final _start = _snapshot();

  (EntryKind, String, String?, String, String) _snapshot() =>
      (_kind, _amount.text.trim(), _date, _category, _detail.text.trim());

  /// Closing would lose something: a new entry with an amount or a note
  /// typed, or an edit with any field changed. (Picking only a person, a
  /// date or a category for a new entry is quick to do again.)
  bool get _changed {
    if (widget.editing != null) return _snapshot() != _start;
    return _amount.text.trim().isNotEmpty || _detail.text.trim().isNotEmpty;
  }

  /// A tap outside, Back, Escape or ✕ on a changed form: ask first.
  Future<void> _confirmClose() async {
    final l10n = context.l10n;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          widget.editing == null
              ? l10n.discardEntryQuestion
              : l10n.discardChangesQuestion,
        ),
        content: Text(l10n.discardNote),
        actions: [
          TextButton(
            key: const Key('keep-editing'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.keepEditing),
          ),
          FilledButton(
            key: const Key('discard-form'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.discard),
          ),
        ],
      ),
    );
    // A plain pop is not stopped by the PopScope.
    if (discard == true && mounted) Navigator.of(context).pop();
  }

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
    _start; // Taken now, with the amount filled in.
  }

  @override
  void dispose() {
    _amount.dispose();
    _amountFocus.dispose();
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
      _focusAmount();
    }
  }

  /// After the person is chosen, the amount is next: the keyboard opens
  /// there, unless an amount is typed already.
  void _focusAmount() {
    // After the frame: the person menu is closing and must not take the
    // focus back.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _amount.text.isEmpty) _amountFocus.requestFocus();
    });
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

  /// Opens the calendar. Its "No date" button is the only way to leave the
  /// date out: it was a one-tap ✕ next to Change, easy to hit by mistake,
  /// and an undated entry hides under every month filter.
  Future<void> _pickDate() async {
    final picked = await showDialog<_DatePick>(
      context: context,
      builder: (_) => _DateDialog(
        initial: _date == null ? DateTime.now() : DateTime.parse(_date!),
      ),
    );
    if (picked == null || !mounted) return;
    setState(
      () => _date = picked.date == null ? null : toIsoDate(picked.date!),
    );
  }

  /// Today, Yesterday, or Other date (the calendar). The chosen day is
  /// written out under the chips.
  Widget _dateField(BuildContext context, bool locked) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final today = toIsoDate(now);
    final yesterday = toIsoDate(DateTime(now.year, now.month, now.day - 1));
    final date = _date;
    final other = date != today && date != yesterday;
    final scheme = Theme.of(context).colorScheme;
    final primary = scheme.primary;
    // Drawn like the I sent / sent me choice above: no fill and the same
    // border when not chosen; a light tint of the main color, with text
    // and border in that color, when chosen.
    Widget chip(
      String key,
      String label,
      bool selected,
      VoidCallback onTap, {
      IconData? icon,
    }) => ChoiceChip(
      key: Key(key),
      avatar: icon == null
          ? null
          : Icon(icon, size: 18, color: selected ? primary : null),
      label: Text(label),
      labelStyle: selected ? TextStyle(color: primary) : null,
      color: WidgetStatePropertyAll(
        selected ? primary.withValues(alpha: 0.10) : Colors.transparent,
      ),
      side: BorderSide(color: selected ? primary : scheme.outline),
      selected: selected,
      showCheckmark: false,
      onSelected: locked ? null : (_) => onTap(),
    );
    return InputDecorator(
      decoration: InputDecoration(
        labelText: l10n.dateLabel,
        helperText: date == null ? l10n.dateNotRecorded : l10n.formatDate(date),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          chip(
            'date-today',
            l10n.dateToday,
            date == today,
            () => setState(() => _date = today),
          ),
          chip(
            'date-yesterday',
            l10n.dateYesterday,
            date == yesterday,
            () => setState(() => _date = yesterday),
          ),
          // An older day shows itself here; so does a missing one.
          chip(
            'date-other',
            switch (date) {
              _ when !other => l10n.dateOther,
              null => l10n.dateNone,
              final iso => l10n.formatDate(iso),
            },
            other,
            _pickDate,
            icon: Icons.calendar_today_outlined,
          ),
        ],
      ),
    );
  }

  Future<void> _newCategory() async {
    final added = await showNewCategoryDialog(context, widget.ledger);
    if (added != null && mounted) setState(() => _category = added.name);
  }

  Future<void> _save() async {
    final valid = _formKey.currentState!.validate();
    if (!valid) {
      setState(() => _validateMode = AutovalidateMode.onUserInteraction);
    }
    final accountId = _accountId;
    if (accountId == null) setState(() => _personMissing = true);
    if (!valid || accountId == null) return;
    final ledger = widget.ledger;
    final category = _selected(ledger.categories ?? const []);
    final draft = EntryDraft(
      accountId: accountId,
      kind: _kind,
      amountMinor: parseAmountInput(_amount.text)!,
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
    await _finish(
      () => ledger.editEntry(original, draft),
      then: _editedMessage(),
    );
  }

  /// After an edit is saved: "Changes saved." with Undo for 8 seconds,
  /// which puts the old values back (the entry keeps its ID). Null for a
  /// new entry.
  VoidCallback? _editedMessage() {
    final original = widget.editing;
    if (original == null) return null;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final ledger = widget.ledger;
    return () => messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.editSaved),
        persist: false,
        duration: const Duration(seconds: 8),
        action: SnackBarAction(
          key: const Key('undo-edit'),
          label: l10n.undo,
          onPressed: () => runWithFeedback(
            messenger,
            l10n,
            ledger,
            () => ledger.editEntry(original, EntryDraft.fromEntry(original)),
            done: l10n.editUndone,
          ),
        ),
      ),
    );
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

  /// Runs [action]; when it saved, closes the form, then runs [then].
  Future<void> _finish(
    Future<bool> Function() action, {
    VoidCallback? then,
  }) async {
    final saved = await action();
    if (!saved) return;
    if (mounted) Navigator.of(context).pop();
    then?.call();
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
    return MenuField<String>(
      key: const Key('person'),
      label: l10n.personLabel,
      hint: l10n.personRequired,
      errorText: _personMissing && value == null ? l10n.personRequired : null,
      value: value,
      choices: [
        for (final s in people) MenuChoice(s.account.id, s.account.displayName),
      ],
      onSelected: locked
          ? null
          : (id) {
              setState(() {
                _accountId = id;
                _personMissing = false;
              });
              _focusAmount();
            },
      trailing: TextButton.icon(
        key: const Key('new-person'),
        onPressed: locked ? null : _newPerson,
        icon: const Icon(Icons.person_add_alt),
        label: Text(l10n.newPerson),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final l10n = context.l10n;
    return ListenableBuilder(
      // The text fields too: whether the form was changed decides if a
      // tap outside closes it or asks first.
      listenable: Listenable.merge([ledger, _amount, _detail]),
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
          // Rebuilt as the fields change (the amount and note controllers
          // are listened to below), so this stays current.
          canPop: !saving && !_changed,
          onPopInvokedWithResult: (didPop, _) {
            // After a lost reply this reloads everything, as Discard does.
            if (didPop) {
              ledger.discardPending();
            } else if (!saving) {
              _confirmClose();
            }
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
                      autovalidateMode: _validateMode,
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
                            NoteBox(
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
                                final typed = parseAmountInput(_amount.text);
                                return TextFormField(
                                  key: const Key('amount'),
                                  controller: _amount,
                                  focusNode: _amountFocus,
                                  // A new entry for a known person starts
                                  // here: the amount is the one thing left
                                  // to type. An edit and a quick add with no
                                  // person yet do not open the keyboard.
                                  autofocus:
                                      widget.editing == null &&
                                      _accountId != null,
                                  enabled: !locked,
                                  // Enter (or Done on the phone) saves.
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) {
                                    if (!locked) _save();
                                  },
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                      amountInputCharacters,
                                    ),
                                    // "9.999.999.999.999,99", the largest
                                    // amount with thousands separators.
                                    LengthLimitingTextInputFormatter(20),
                                  ],
                                  decoration: InputDecoration(
                                    labelText: l10n.amountLabel,
                                    // The phone's number pad has no letters
                                    // for "50k": this adds the zeros.
                                    suffixIcon: _ThousandsButton(
                                      controller: _amount,
                                      focusNode: _amountFocus,
                                      enabled: !locked,
                                    ),
                                    // Shows "1,500,000", so a missing or extra
                                    // zero is easy to see.
                                    helperText: typed == null || typed <= 0
                                        ? l10n.amountHelper
                                        : l10n.amountPreview(
                                            context.amounts.formatTyped(typed),
                                          ),
                                  ),
                                  validator: (text) {
                                    final value = parseAmountInput(text ?? '');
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
                            _dateField(context, locked),
                            const SizedBox(height: 16),
                            MenuField<String>(
                              key: const Key('category'),
                              label: l10n.categoryLabel,
                              value: selected,
                              choices: [
                                MenuChoice(
                                  _none,
                                  l10n.noCategory,
                                  leading: const CategorySign(
                                    CategoryGroup.none,
                                    null,
                                  ),
                                ),
                                for (final c in categories)
                                  MenuChoice(
                                    c.name,
                                    c.name,
                                    leading: CategorySign.named(c.name),
                                  ),
                                // An edited entry may keep its deleted
                                // category. Until the list loads, its name
                                // shows.
                                if (!inList)
                                  MenuChoice(
                                    selected,
                                    ledger.categories == null
                                        ? selected
                                        : l10n.deletedCategory,
                                    leading: ledger.categories == null
                                        ? CategorySign.named(selected)
                                        : const CategorySign(
                                            CategoryGroup.deleted,
                                            null,
                                          ),
                                  ),
                              ],
                              onSelected: locked
                                  ? null
                                  : (value) =>
                                        setState(() => _category = value),
                              trailing: TextButton.icon(
                                key: const Key('new-category'),
                                onPressed: locked || ledger.changingCategories
                                    ? null
                                    : _newCategory,
                                icon: const Icon(Icons.add),
                                label: Text(l10n.newCategory),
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
                              NoteBox(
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
                                          then: _editedMessage(),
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

/// What the calendar returned: a day, or no date ([date] null).
class _DatePick {
  const _DatePick(this.date);
  final DateTime? date;
}

/// A calendar with OK, Cancel, and "No date" (leave the date out).
class _DateDialog extends StatefulWidget {
  const _DateDialog({required this.initial});

  final DateTime initial;

  @override
  State<_DateDialog> createState() => _DateDialogState();
}

class _DateDialogState extends State<_DateDialog> {
  late DateTime _day = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final limits = pickerLimits([widget.initial]);
    return Dialog(
      clipBehavior: Clip.antiAlias,
      // A small side margin: on a 393-412 dp phone the days are then 48 dp
      // wide, big enough to tap (40 dp margins made them 41-44 dp).
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Text(
                l10n.formatDate(toIsoDate(_day)),
                key: const Key('date-chosen'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            CalendarDatePicker(
              initialDate: _day,
              firstDate: limits.first,
              lastDate: limits.last,
              onDateChanged: (day) => setState(() => _day = day),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              // Wraps: "No date" goes on its own line when the buttons do
              // not fit in one (Indonesian, narrow phones).
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  TextButton(
                    key: const Key('date-none'),
                    onPressed: () =>
                        Navigator.of(context).pop(const _DatePick(null)),
                    child: Text(l10n.dateNone),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(l10n.cancel),
                      ),
                      TextButton(
                        key: const Key('date-ok'),
                        onPressed: () =>
                            Navigator.of(context).pop(_DatePick(_day)),
                        child: Text(l10n.ok),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "000" at the end of the amount field: adds three zeros, so 2,000,000 is
/// 2, 000, 000 on the number pad (and 1,500,000 is 1500, 000). Only after whole digits ("1,5" plus
/// zeros would not be an amount).
class _ThousandsButton extends StatelessWidget {
  const _ThousandsButton({
    required this.controller,
    required this.focusNode,
    required this.enabled,
  });

  final TextEditingController controller;

  /// The amount field's: it keeps the focus, so the number pad stays open
  /// and the next digit lands after the zeros.
  final FocusNode focusNode;
  final bool enabled;

  static final _digits = RegExp(r'^\d{1,10}$');

  @override
  Widget build(BuildContext context) {
    final text = controller.text.trim();
    final usable = enabled && _digits.hasMatch(text);
    // Part of the field for taps (a tap here is not "outside"), and never
    // takes the focus itself.
    return TextFieldTapRegion(
      child: ExcludeFocus(
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 4),
          child: TextButton(
            key: const Key('amount-000'),
            onPressed: usable
                ? () {
                    final next = '${text}000';
                    controller.value = TextEditingValue(
                      text: next,
                      selection: TextSelection.collapsed(offset: next.length),
                    );
                    focusNode.requestFocus();
                  }
                : null,
            child: Semantics(
              label: context.l10n.addThreeZeros,
              child: const ExcludeSemantics(child: Text('000')),
            ),
          ),
        ),
      ),
    );
  }
}
