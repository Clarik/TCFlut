import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../repositories/ledger_repository.dart';
import '../view_models/entry_order.dart';
import '../view_models/ledger_view_model.dart';
import 'entry_form_view.dart';
import 'widgets/entry_actions.dart';
import 'widgets/entry_order_button.dart';
import 'widgets/entry_tile.dart';
import 'widgets/l10n.dart';
import 'widgets/section_header.dart';
import 'widgets/settings_scope.dart';

/// One person's entries for all months, one month, or a date range, with
/// what was sent each way per category. Undated entries are listed apart.
class HistoryView extends StatelessWidget {
  const HistoryView({super.key, required this.ledger, required this.accountId});

  final LedgerViewModel ledger;
  final String accountId;

  /// Dropdown values besides the `YYYY-MM` months.
  static const _allMonths = '';
  static const _dateRange = 'range';

  Future<void> _onPeriodPicked(BuildContext context, String? value) async {
    if (value == null) return;
    if (value == _dateRange) return _pickRange(context);
    await ledger.setMonth(value == _allMonths ? null : value);
  }

  /// Opens the date range picker. Cancel keeps the period as it was.
  Future<void> _pickRange(BuildContext context) async {
    final initial = _initialRange();
    final limits = pickerLimits([initial.start, initial.end]);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: limits.first,
      lastDate: limits.last,
      initialDateRange: initial,
    );
    if (picked == null) return;
    await ledger.setRange((
      from: toIsoDate(picked.start),
      to: toIsoDate(picked.end),
    ));
  }

  /// Where the picker starts: the chosen range, the chosen month, or the
  /// 1st of this month to today. A filled-in range also keeps the picker's
  /// header short: without one it shows "Start Date – End Date", which
  /// does not fit on a narrow phone in every language.
  DateTimeRange _initialRange() {
    final range = ledger.range;
    if (range != null) {
      return DateTimeRange(
        start: DateTime.parse(range.from),
        end: DateTime.parse(range.to),
      );
    }
    final month = ledger.month;
    if (month != null) {
      final first = DateTime.parse('$month-01');
      // Day 0 of the next month is the last day of this one.
      return DateTimeRange(
        start: first,
        end: DateTime(first.year, first.month + 1, 0),
      );
    }
    final now = DateTime.now();
    return DateTimeRange(
      start: DateTime(now.year, now.month),
      end: DateTime(now.year, now.month, now.day),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final history = ledger.history?.summary.account.id == accountId
            ? ledger.history
            : null;
        final account =
            history?.summary.account ?? ledger.accountFor(accountId);
        final name = account?.displayName ?? '';
        final month = ledger.month;
        final range = ledger.range;
        final order = context.entryOrder;

        Widget tile(HistoryItem item) => EntryTile(
          item: item,
          personName: name,
          onEdit: () => openEditForm(context, ledger, item.entry),
          onRemove: () => confirmAndRemove(context, ledger, item.entry),
        );

        Widget note(String text) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(text),
        );

        final rangeText = range == null
            ? null
            : '${l10n.formatDate(range.from)} – ${l10n.formatDate(range.to)}';
        // The chosen month stays in the list, even when its last entry was
        // just moved or removed: the dropdown needs its value as an item.
        final months = [
          ...?history?.months,
          if (month != null && !(history?.months.contains(month) ?? false))
            month,
        ]..sort((a, b) => b.compareTo(a));

        final entriesTitle = switch ((month, range)) {
          (final String m, _) => l10n.entriesInMonth(l10n.formatMonth(m)),
          (_, final DateRange r) => l10n.entriesInRange(
            l10n.formatDate(r.from),
            l10n.formatDate(r.to),
          ),
          _ => l10n.entries,
        };

        return Scaffold(
          appBar: AppBar(title: Text(l10n.historyTitle(name))),
          body: history == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: ledger.refreshHistory,
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 32),
                    children: [
                      PageWidth(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                              child: Row(
                                children: [
                                  Text(l10n.historyShow),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: DropdownButton<String>(
                                      key: const Key('month'),
                                      isExpanded: true,
                                      value: range != null
                                          ? _dateRange
                                          : month ?? _allMonths,
                                      items: [
                                        DropdownMenuItem(
                                          value: _allMonths,
                                          child: Text(l10n.allMonths),
                                        ),
                                        for (final m in months)
                                          DropdownMenuItem(
                                            value: m,
                                            child: Text(l10n.formatMonth(m)),
                                          ),
                                        DropdownMenuItem(
                                          key: const Key('date-range'),
                                          value: _dateRange,
                                          child: Text(
                                            rangeText ?? l10n.dateRange,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                      // Also called when the range is picked
                                      // again, so it can be changed.
                                      onChanged: (value) =>
                                          _onPeriodPicked(context, value),
                                    ),
                                  ),
                                  if (range != null)
                                    IconButton(
                                      key: const Key('change-range'),
                                      tooltip: l10n.dateRange,
                                      icon: const Icon(Icons.edit_calendar),
                                      onPressed: () => _pickRange(context),
                                    ),
                                ],
                              ),
                            ),
                            if (ledger.historyError != null)
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  l10n.ledgerProblem(ledger.historyError!),
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                            SectionHeader(l10n.byCategory),
                            if (history.categoryTotals.isEmpty)
                              note(l10n.noTotals),
                            for (final total in history.categoryTotals)
                              _TotalTile(total: total, personName: name),
                            SectionHeader(
                              entriesTitle,
                              trailing: const EntryOrderButton(),
                            ),
                            if (history.entries.isEmpty)
                              note(l10n.noDatedEntries),
                            for (final item in sortEntries(
                              history.entries,
                              order,
                            ))
                              tile(item),
                            SectionHeader(l10n.dateNotRecorded),
                            if (history.undatedEntries.isEmpty)
                              note(l10n.everyEntryHasDate),
                            // No date to sort by: newest recorded first.
                            for (final item in sortEntries(
                              history.undatedEntries,
                              EntryOrder.recentlyAdded,
                            ))
                              tile(item),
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

/// One category: what you sent and what they sent.
class _TotalTile extends StatelessWidget {
  const _TotalTile({required this.total, required this.personName});

  final CategoryTotal total;
  final String personName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final amounts = context.amounts;
    final title = switch (total.group) {
      CategoryGroup.named => total.name!,
      CategoryGroup.none => l10n.noCategory,
      CategoryGroup.deleted => l10n.deletedCategory,
    };
    final parts = [
      if (total.sentMinor > 0)
        l10n.youSentAmount(amounts.format(total.sentMinor)),
      if (total.receivedMinor > 0)
        l10n.theySentAmount(personName, amounts.format(total.receivedMinor)),
    ];
    return ListTile(
      key: ValueKey('total-${total.group.name}-${total.name ?? ''}'),
      leading: const Icon(Icons.label_outline),
      title: Text(title),
      subtitle: Text(parts.join(' · ')),
    );
  }
}
