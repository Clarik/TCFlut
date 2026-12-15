import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../../models/category.dart';
import '../../repositories/ledger_repository.dart';
import '../../view_models/entry_order.dart';
import '../../view_models/ledger_view_model.dart';
import 'date_range_popup.dart';
import 'entry_actions.dart';
import 'l10n.dart';
import 'section_header.dart';

/// "Show": all months, one month, or a date range. It limits the dated
/// entries and the category totals of the open person.
class PeriodPicker extends StatelessWidget {
  const PeriodPicker({super.key, required this.ledger});

  final LedgerViewModel ledger;

  /// Dropdown values besides the `YYYY-MM` months.
  static const _allMonths = '';
  static const _dateRange = 'range';

  Future<void> _onPeriodPicked(BuildContext context, String? value) async {
    if (value == null) return;
    if (value == _dateRange) return _pickRange(context);
    await ledger.setMonth(value == _allMonths ? null : value);
  }

  /// Opens the date range popup. Cancel keeps the period as it was.
  Future<void> _pickRange(BuildContext context) async {
    final picked = await showDateRangePopup(context, initial: _initialRange());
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
    final month = ledger.month;
    final range = ledger.range;
    final history = ledger.history;
    final rangeText = range == null
        ? null
        : '${l10n.formatDate(range.from)} – ${l10n.formatDate(range.to)}';
    // The chosen month stays in the list, even when its last entry was
    // just moved or removed: the dropdown needs its value as an item.
    final months = [
      ...?history?.months,
      if (month != null && !(history?.months.contains(month) ?? false)) month,
    ]..sort((a, b) => b.compareTo(a));
    final colors = Theme.of(context).colorScheme;
    // Looks like the form fields: an outlined box with the label "Show"
    // and a calendar icon, so it reads as something to tap.
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: l10n.historyShow,
                prefixIcon: Icon(
                  Icons.calendar_month_outlined,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
                contentPadding: const EdgeInsets.fromLTRB(0, 4, 8, 4),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  key: const Key('month'),
                  isExpanded: true,
                  // No grey box left behind after a choice.
                  focusColor: Colors.transparent,
                  borderRadius: const BorderRadius.all(Radius.circular(12)),
                  value: range != null ? _dateRange : month ?? _allMonths,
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
                  // Also called when the range is picked again, so it can be
                  // changed.
                  onChanged: (value) => _onPeriodPicked(context, value),
                ),
              ),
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
    );
  }
}

/// "By category": what was sent each way per category, for the period.
class CategoryTotals extends StatelessWidget {
  const CategoryTotals({
    super.key,
    required this.totals,
    required this.personName,
  });

  final List<CategoryTotal> totals;
  final String personName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(l10n.byCategory),
        if (totals.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(l10n.noTotals),
          ),
        for (final total in totals)
          _TotalTile(total: total, personName: personName),
      ],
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

/// The small date line above one day's entries.
class DayHeader extends StatelessWidget {
  const DayHeader(this.date, {super.key});

  final String date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Text(
        date,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// The entries of one day. Hold an entry, then drag it to move it. The
/// drag stays inside the day: [DragBoundary] stops it at the first and
/// last place. The new order is saved at once.
class DayList extends StatelessWidget {
  DayList({
    required this.group,
    required this.ledger,
    required this.accountId,
    required this.tile,
  }) : super(key: ValueKey('day-${group.date ?? 'undated'}'));

  final DayGroup group;
  final LedgerViewModel ledger;
  final String accountId;
  final Widget Function(HistoryItem item) tile;

  @override
  Widget build(BuildContext context) {
    final items = group.items;
    final enabled = !ledger.saving && items.length > 1;
    void onReorder(List<String> ids) => runWithFeedback(
      ScaffoldMessenger.of(context),
      context.l10n,
      ledger,
      () => ledger.reorderDay(
        accountId: accountId,
        occurredOn: group.date,
        entryIds: ids,
      ),
      // The list already shows the new order; no message needed.
      done: null,
    );
    return DragBoundary(
      child: ReorderableListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        itemCount: items.length,
        dragBoundaryProvider: DragBoundary.forRectOf,
        onReorderStart: (_) => HapticFeedback.selectionClick(),
        onReorderItem: (from, to) {
          if (from == to) return;
          final ids = [for (final i in items) i.entry.id];
          ids.insert(to, ids.removeAt(from));
          onReorder(ids);
        },
        itemBuilder: (context, index) {
          final item = items[index];
          return ReorderableDelayedDragStartListener(
            key: ValueKey('drag-${item.entry.id}'),
            index: index,
            enabled: enabled,
            child: tile(item),
          );
        },
      ),
    );
  }
}
