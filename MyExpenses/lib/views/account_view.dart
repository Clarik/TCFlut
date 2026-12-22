import 'package:material_ui/material_ui.dart';

import '../models/account_summary.dart';
import '../models/entry_kind.dart';
import '../repositories/ledger_repository.dart';
import '../view_models/entry_order.dart';
import '../view_models/ledger_view_model.dart';
import 'entry_form_view.dart';
import 'search_view.dart';
import 'widgets/balance_label.dart';
import 'widgets/entry_actions.dart';
import 'widgets/entry_category_filter.dart';
import 'widgets/entry_labels.dart';
import 'widgets/entry_order_button.dart';
import 'widgets/entry_tile.dart';
import 'widgets/history_sections.dart';
import 'widgets/l10n.dart';
import 'widgets/panel_dialog.dart';
import 'widgets/person_actions.dart';
import 'widgets/person_avatar.dart';
import 'widgets/person_dialog.dart';
import 'widgets/search_bar_button.dart';
import 'widgets/section_header.dart';
import 'widgets/settings_scope.dart';

/// A search of one person's entries, the balance with Settle, the two entry buttons, the period
/// picker, the totals by category, and the entries by day, in the chosen
/// order, of every category or only the chosen ones. More days show as you scroll down; more than two screens down,
/// a small round button goes back to the top. The pencil and trash next to
/// the name edit the name or remove the person.
class AccountView extends StatefulWidget {
  const AccountView({super.key, required this.ledger, required this.accountId});

  final LedgerViewModel ledger;
  final String accountId;

  @override
  State<AccountView> createState() => _AccountViewState();
}

class _AccountViewState extends State<AccountView> {
  final _scroll = ScrollController();

  /// How many days of entries are shown. Starts with one.
  int _shownDays = 1;

  /// The categories picked in "Choose categories": each has a bubble above
  /// the entries. It starts empty each time the screen opens, so no entry
  /// is hidden by an old choice.
  Set<CategoryFilter> _chosen = const {};

  /// The bubbles that are on: only their entries show. None on: every entry.
  Set<CategoryFilter> _active = const {};

  /// Whether "Back to top" shows: the page is scrolled more than two
  /// screens down.
  final _deep = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final position = _scroll.position;
      _deep.value = position.pixels > position.viewportDimension * 2;
    });
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.ledger.openAccount(widget.accountId),
    );
  }

  void _openForm(AccountSummary summary, EntryKind kind) {
    showEntryForm(
      context,
      EntryFormView(
        ledger: widget.ledger,
        account: summary.account,
        initialKind: kind,
      ),
    );
  }

  void _chooseCategories(AccountHistory history) {
    showPanel(
      context,
      CategoryFilterPanel(
        choices: categoryChoices(history.categoryTotals, _chosen),
        chosen: _chosen,
        onChanged: _setChosen,
      ),
    );
  }

  /// A newly picked category starts on; the others stay as they were.
  void _setChosen(Set<CategoryFilter> chosen) => setState(() {
    _active = {
      for (final c in chosen)
        if (_active.contains(c) || !_chosen.contains(c)) c,
    };
    _chosen = chosen;
  });

  void _toggleCategory(CategoryFilter category) => setState(() {
    _active = _active.contains(category)
        ? _active.difference({category})
        : {..._active, category};
  });

  /// Shows one more day while the end of the list is in view or close to
  /// it: the page fills with whole days first, then grows as you scroll.
  void _showMoreIfNeeded(int dayCount) {
    if (!mounted || !_scroll.hasClients || _shownDays >= dayCount) return;
    if (_scroll.position.extentAfter < 400) setState(() => _shownDays++);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _deep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final history = ledger.history?.summary.account.id == widget.accountId
            ? ledger.history
            : null;
        final summary = history?.summary ?? ledger.summaryFor(widget.accountId);
        // Removed, for example in another tab, and the list is up to date.
        final gone =
            summary == null &&
            ledger.accountList != null &&
            !ledger.loadingAccounts;
        final filtered = _active.isNotEmpty;
        // Undated entries are in no month, so only "All months" shows them.
        final days = history == null
            ? const <DayGroup>[]
            : groupByDay(
                sortEntries(
                  [
                    ...history.entries,
                    if (!ledger.hasPeriod) ...history.undatedEntries,
                  ].where(
                    (item) => !filtered || _active.any((c) => c.matches(item)),
                  ),
                  context.entryOrder,
                ),
              );
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _showMoreIfNeeded(days.length),
        );
        final entriesTitle = switch ((ledger.month, ledger.range)) {
          (final String m, _) => l10n.entriesInMonth(l10n.formatMonth(m)),
          (_, final DateRange r) => l10n.entriesInRange(
            l10n.formatDate(r.from),
            l10n.formatDate(r.to),
          ),
          _ => l10n.entries,
        };

        return Scaffold(
          appBar: AppBar(title: Text(summary?.account.displayName ?? '')),
          floatingActionButton: ValueListenableBuilder(
            valueListenable: _deep,
            builder: (context, deep, _) => AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: deep
                  ? FloatingActionButton.small(
                      key: const Key('back-to-top'),
                      heroTag: null,
                      tooltip: l10n.backToTop,
                      onPressed: () => _scroll.animateTo(
                        0,
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeOutCubic,
                      ),
                      child: const Icon(Icons.arrow_upward),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          floatingActionButtonLocation: const PageEndFloat(),
          body: summary == null
              ? Center(
                  child: gone
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            l10n.personGone,
                            textAlign: TextAlign.center,
                          ),
                        )
                      : const CircularProgressIndicator(),
                )
              : RefreshIndicator(
                  onRefresh: ledger.refreshHistory,
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (_) {
                      _showMoreIfNeeded(days.length);
                      return false;
                    },
                    child: ListView(
                      controller: _scroll,
                      // Room for Back to top under the last entry.
                      padding: const EdgeInsets.only(bottom: 80),
                      children: [
                        PageWidth(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  16,
                                  0,
                                ),
                                child: SearchBarButton(
                                  key: const Key('search-person'),
                                  label: l10n.searchEntriesOf(
                                    summary.account.displayName,
                                  ),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => SearchView(
                                        ledger: ledger,
                                        accountId: widget.accountId,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              _SummaryCard(summary: summary, ledger: ledger),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: _EqualButtons(
                                  buttons: _actions(l10n, summary),
                                  labels: [
                                    for (final kind in EntryKind.values)
                                      kindChoice(
                                        l10n,
                                        kind,
                                        summary.account.displayName,
                                      ),
                                  ],
                                ),
                              ),
                              if (ledger.historyError != null)
                                ListTile(
                                  title: Text(
                                    l10n.ledgerProblem(ledger.historyError!),
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .error,
                                    ),
                                  ),
                                  trailing: TextButton(
                                    onPressed: ledger.refreshHistory,
                                    child: Text(l10n.tryAgain),
                                  ),
                                ),
                              PeriodPicker(ledger: ledger),
                              if (history != null)
                                CategoryTotals(
                                  totals: history.categoryTotals,
                                  personName: summary.account.displayName,
                                ),
                              SectionHeader(
                                entriesTitle,
                                trailing: history == null
                                    ? null
                                    : EntryOrderButton(
                                        filtered: _chosen.isNotEmpty,
                                        onChooseCategories: () =>
                                            _chooseCategories(history),
                                      ),
                              ),
                              if (history != null && _chosen.isNotEmpty)
                                CategoryBubbles(
                                  chosen: [
                                    for (final c in categoryChoices(
                                      history.categoryTotals,
                                      _chosen,
                                    ))
                                      if (_chosen.contains(c)) c,
                                  ],
                                  active: _active,
                                  onToggle: _toggleCategory,
                                  onClear: () => _setChosen(const {}),
                                ),
                              if (history == null)
                                const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                )
                              else if (days.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: Text(
                                    filtered
                                        ? l10n.noEntriesInCategories
                                        : l10n.noEntries,
                                  ),
                                )
                              else if (!filtered)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    4,
                                  ),
                                  child: Text(
                                    l10n.reorderTip,
                                    key: const Key('reorder-tip'),
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                  ),
                                ),
                              for (final group in days.take(_shownDays)) ...[
                                DayHeader(
                                  group.date == null
                                      ? l10n.dateNotRecorded
                                      : l10n.formatDate(group.date!),
                                ),
                                DayList(
                                  group: group,
                                  ledger: ledger,
                                  accountId: widget.accountId,
                                  canMove: !filtered,
                                  tile: (item) => EntryTile(
                                    item: item,
                                    personName: summary.account.displayName,
                                    onEdit: () => openEditForm(
                                      context,
                                      ledger,
                                      item.entry,
                                    ),
                                    onRemove: () => confirmAndRemove(
                                      context,
                                      ledger,
                                      item.entry,
                                    ),
                                  ),
                                ),
                              ],
                            ],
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

  List<Widget> _actions(AppLocalizations l10n, AccountSummary summary) {
    final name = summary.account.displayName;
    // Two equal choices, so they look equal: the same quiet button.
    return [
      FilledButton.tonalIcon(
        key: const Key('send'),
        onPressed: () => _openForm(summary, EntryKind.sent),
        icon: Icon(kindIcon(EntryKind.sent)),
        label: Text(kindChoice(l10n, EntryKind.sent, name)),
      ),
      FilledButton.tonalIcon(
        key: const Key('receive'),
        onPressed: () => _openForm(summary, EntryKind.received),
        icon: Icon(kindIcon(EntryKind.received)),
        label: Text(kindChoice(l10n, EntryKind.received, name)),
      ),
    ];
  }
}

/// Buttons of one width: side by side in equal halves when every label
/// fits there, otherwise one under the other at full width. Either way
/// none looks more important than the other.
class _EqualButtons extends StatelessWidget {
  const _EqualButtons({required this.buttons, required this.labels});

  final List<Widget> buttons;

  /// The buttons' texts, to measure.
  final List<String> labels;

  static const _gap = 8.0;

  /// Icon (18), its gap (8), the side padding (16 + 24), and room to spare.
  static const _around = 18 + 8 + 16 + 24 + 8;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge;
    final scale = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final half = (box.maxWidth - _gap) / 2;
        final fits = labels.every((label) {
          final painter = TextPainter(
            text: TextSpan(text: label, style: style),
            textDirection: Directionality.of(context),
            textScaler: scale,
            maxLines: 1,
          )..layout();
          return painter.width + _around <= half;
        });
        if (fits) {
          return Row(
            children: [
              for (var i = 0; i < buttons.length; i++) ...[
                if (i > 0) const SizedBox(width: _gap),
                Expanded(child: buttons[i]),
              ],
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < buttons.length; i++) ...[
              if (i > 0) const SizedBox(height: _gap),
              buttons[i],
            ],
          ],
        );
      },
    );
  }
}

/// Who this screen is about. The first line has the name, with Edit name
/// (pencil) and Remove person (trash) at its right end. The second line has
/// the balance, with Settle at its right end while the balance is not 0.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary, required this.ledger});

  final AccountSummary summary;
  final LedgerViewModel ledger;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final name = summary.account.displayName;
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 12, 16),
        child: Row(
          children: [
            PersonAvatar(name: name, radius: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          key: const Key('person-name'),
                          style: text.titleLarge,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        key: const Key('edit-person'),
                        tooltip: l10n.editPersonName,
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => showRenamePersonDialog(
                          context,
                          ledger,
                          summary.account,
                        ),
                      ),
                      IconButton(
                        key: const Key('remove-person'),
                        tooltip: l10n.removePerson,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: ledger.saving
                            ? null
                            : () => confirmAndRemovePerson(
                                context,
                                ledger,
                                summary,
                              ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: BalanceLabel(
                            key: const Key('balance'),
                            balanceMinor: summary.balanceMinor,
                            style: text.titleMedium,
                          ),
                        ),
                        if (summary.balanceMinor != 0) ...[
                          const SizedBox(width: 12),
                          SettleButton(
                            key: const Key('settle'),
                            ledger: ledger,
                            summary: summary,
                          ),
                        ],
                      ],
                    ),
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
