import '../models/ledger_entry.dart';
import '../repositories/ledger_repository.dart';

/// How entry lists are sorted. The user picks it; it is saved on the device.
///
/// Only the order of the days changes. Inside one day the order is always
/// the one from [compareInDay], which the user can change by dragging.
enum EntryOrder {
  /// By the entry's date, newest first. Undated entries come last.
  newestDate,

  /// By the entry's date, oldest first. Undated entries come last.
  oldestDate;

  /// The order saved as [name], or the default for an unknown name, such as
  /// `recentlyAdded`, which was removed.
  static EntryOrder fromName(String? name) =>
      values.asNameMap()[name] ?? newestDate;
}

/// [items] sorted by [order]. Undated entries go last.
List<HistoryItem> sortEntries(Iterable<HistoryItem> items, EntryOrder order) {
  int compare(HistoryItem a, HistoryItem b) {
    final dateA = a.entry.occurredOn;
    final dateB = b.entry.occurredOn;
    if (dateA != dateB) {
      if (dateA == null) return 1;
      if (dateB == null) return -1;
      return order == EntryOrder.newestDate
          ? dateB.compareTo(dateA)
          : dateA.compareTo(dateB);
    }
    return compareInDay(a.entry, b.entry);
  }

  return items.toList()..sort(compare);
}

/// The entries of one day, in order. [date] is null for undated entries.
class DayGroup {
  const DayGroup(this.date, this.items);

  final String? date;
  final List<HistoryItem> items;
}

/// [sorted] (from [sortEntries]) cut into one group per day, in the same
/// order.
List<DayGroup> groupByDay(List<HistoryItem> sorted) {
  final groups = <DayGroup>[];
  for (final item in sorted) {
    final date = item.entry.occurredOn;
    if (groups.isEmpty || groups.last.date != date) {
      groups.add(DayGroup(date, []));
    }
    groups.last.items.add(item);
  }
  return groups;
}
