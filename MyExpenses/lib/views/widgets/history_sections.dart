import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../../models/category.dart';
import '../../repositories/ledger_repository.dart';
import '../../view_models/entry_order.dart';
import '../../view_models/ledger_view_model.dart';
import 'category_icon.dart';
import 'date_range_popup.dart';
import 'entry_actions.dart';
import 'l10n.dart';
import 'menu_field.dart';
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
    final current = range != null ? _dateRange : month ?? _allMonths;
    final shown = switch (current) {
      _dateRange => rangeText ?? l10n.dateRange,
      _allMonths => l10n.allMonths,
      final m => l10n.formatMonth(m),
    };
    // Looks like the form fields: an outlined box with the label "Show"
    // and a calendar icon. Its menu opens right under it, as wide as it.
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: MenuField<String>(
              key: const Key('month'),
              label: l10n.historyShow,
              prefixIcon: Icons.calendar_month_outlined,
              value: current,
              shownText: shown,
              shownKey: const Key('period-shown'),
              choices: [
                MenuChoice(_allMonths, l10n.allMonths),
                for (final m in months) MenuChoice(m, l10n.formatMonth(m)),
                MenuChoice(
                  _dateRange,
                  rangeText ?? l10n.dateRange,
                  key: const Key('date-range'),
                ),
              ],
              // Also when the range is picked again, so it can be changed.
              onSelected: (value) => _onPeriodPicked(context, value),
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
/// The largest few show first; "Show all" opens the rest, so a long list
/// does not push the entries far down.
class CategoryTotals extends StatefulWidget {
  const CategoryTotals({
    super.key,
    required this.totals,
    required this.personName,
  });

  final List<CategoryTotal> totals;
  final String personName;

  /// How many categories show before "Show all".
  static const shortCount = 5;

  @override
  State<CategoryTotals> createState() => _CategoryTotalsState();
}

class _CategoryTotalsState extends State<CategoryTotals> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final totals = widget.totals;
    // One more than the short list shows whole: a button to see one more
    // row is no help.
    final long = totals.length > CategoryTotals.shortCount + 1;
    final shown = long && !_showAll
        ? totals.take(CategoryTotals.shortCount).toList()
        : totals;
    final rule = Divider(
      height: 1,
      // From the start of the names: 16 padding, the 32 icon, a 12 gap.
      indent: 60,
      endIndent: 16,
      color: Theme.of(context).colorScheme.outlineVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(l10n.byCategory),
        if (totals.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(l10n.noTotals),
          ),
        for (final (i, total) in shown.indexed) ...[
          if (i > 0) rule,
          _TotalTile(total: total, personName: widget.personName),
        ],
        if (long)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: TextButton.icon(
                key: const Key('category-show-all'),
                onPressed: () => setState(() => _showAll = !_showAll),
                icon: Icon(_showAll ? Icons.expand_less : Icons.expand_more),
                label: Text(
                  _showAll
                      ? l10n.showFewerCategories
                      : l10n.showAllCategories(totals.length),
                ),
              ),
            ),
          ),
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
    final title = l10n.categoryGroupName(total.group, total.name);
    final parts = [
      if (total.sentMinor > 0)
        l10n.youSentAmount(amounts.format(total.sentMinor)),
      if (total.receivedMinor > 0)
        l10n.theySentAmount(personName, amounts.format(total.receivedMinor)),
    ];
    final theme = Theme.of(context);
    final figure = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    // The category on the left, its totals in a right-aligned column, so
    // the figures of all categories line up like a ledger.
    return Padding(
      key: ValueKey('total-${total.group.name}-${total.name ?? ''}'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          CategoryBadge(total.group, total.name),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: theme.textTheme.bodyLarge)),
          const SizedBox(width: 16),
          // Half the row, the figures against its right edge; a long amount
          // wraps on a phone.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final part in parts)
                  Text(part, style: figure, textAlign: TextAlign.end),
              ],
            ),
          ),
        ],
      ),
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
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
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
    this.canMove = true,
  }) : super(key: ValueKey('day-${group.date ?? 'undated'}'));

  final DayGroup group;
  final LedgerViewModel ledger;
  final String accountId;
  final Widget Function(HistoryItem item) tile;

  /// Off while some entries of the day are hidden: an order needs them all.
  final bool canMove;

  @override
  Widget build(BuildContext context) {
    final items = group.items;
    final enabled = canMove && !ledger.saving && items.length > 1;
    final rule = Theme.of(context).colorScheme.outlineVariant;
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
          // A hairline between entries, from the start of the text: 16
          // padding, the 40 icon, a 16 gap.
          return ReorderableDelayedDragStartListener(
            key: ValueKey('drag-${item.entry.id}'),
            index: index,
            enabled: enabled,
            child: index == 0
                ? tile(item)
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Divider(
                        height: 1,
                        indent: 72,
                        endIndent: 16,
                        color: rule,
                      ),
                      tile(item),
                    ],
                  ),
          );
        },
      ),
    );
  }
}
