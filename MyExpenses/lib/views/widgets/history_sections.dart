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
            child: LayoutBuilder(
              builder: (context, box) {
                Widget item(String value, String label, {Key? key}) =>
                    MenuItemButton(
                      key: key,
                      style: MenuItemButton.styleFrom(
                        minimumSize: Size(box.maxWidth, 48),
                        maximumSize: Size(box.maxWidth, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      trailingIcon: value == current
                          ? Icon(Icons.check, size: 20, color: colors.primary)
                          : null,
                      // Also when the range is picked again, so it can be
                      // changed.
                      onPressed: () => _onPeriodPicked(context, value),
                      child: Text(label, overflow: TextOverflow.ellipsis),
                    );
                return MenuAnchor(
                  style: const MenuStyle(
                    padding: WidgetStatePropertyAll(
                      EdgeInsets.symmetric(vertical: 8),
                    ),
                    maximumSize: WidgetStatePropertyAll(
                      Size(double.infinity, 336),
                    ),
                    shape: WidgetStatePropertyAll(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                    ),
                  ),
                  alignmentOffset: const Offset(0, 4),
                  menuChildren: [
                    item(_allMonths, l10n.allMonths),
                    for (final m in months) item(m, l10n.formatMonth(m)),
                    item(
                      _dateRange,
                      rangeText ?? l10n.dateRange,
                      key: const Key('date-range'),
                    ),
                  ],
                  builder: (context, menu, _) => InkWell(
                    key: const Key('month'),
                    borderRadius: const BorderRadius.all(Radius.circular(10)),
                    // No grey box left behind after a choice.
                    focusColor: Colors.transparent,
                    onTap: () => menu.isOpen ? menu.close() : menu.open(),
                    child: InputDecorator(
                      isFocused: menu.isOpen,
                      decoration: InputDecoration(
                        labelText: l10n.historyShow,
                        prefixIcon: Icon(
                          Icons.calendar_month_outlined,
                          size: 20,
                          color: colors.onSurfaceVariant,
                        ),
                        suffixIcon: Icon(
                          menu.isOpen
                              ? Icons.arrow_drop_up
                              : Icons.arrow_drop_down,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      child: Text(
                        shown,
                        key: const Key('period-shown'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                );
              },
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
