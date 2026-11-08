import '../repositories/ledger_repository.dart';

/// How entry lists are sorted. The user picks it; it is saved on the device.
enum EntryOrder {
  /// By the entry's date, newest first. Undated entries come last.
  newestDate,

  /// By the entry's date, oldest first. Undated entries come last.
  oldestDate,

  /// By the time the entry was recorded, newest first.
  recentlyAdded;

  /// The order saved as [name], or the default for an unknown name.
  static EntryOrder fromName(String? name) =>
      values.asNameMap()[name] ?? newestDate;
}

/// [items] sorted by [order]. Ties keep a fixed order: the one recorded
/// last comes first, then by ID.
List<HistoryItem> sortEntries(Iterable<HistoryItem> items, EntryOrder order) {
  int byRecorded(HistoryItem a, HistoryItem b) {
    final byTime = b.entry.recordedAt.compareTo(a.entry.recordedAt);
    return byTime != 0 ? byTime : a.entry.id.compareTo(b.entry.id);
  }

  int byDate(HistoryItem a, HistoryItem b, {required bool newest}) {
    final dateA = a.entry.occurredOn;
    final dateB = b.entry.occurredOn;
    if (dateA == null || dateB == null) {
      // Undated entries go last; among them, the newest recorded first.
      if (dateA != null) return -1;
      if (dateB != null) return 1;
      return byRecorded(a, b);
    }
    final compared = newest ? dateB.compareTo(dateA) : dateA.compareTo(dateB);
    return compared != 0 ? compared : byRecorded(a, b);
  }

  final sorted = items.toList();
  switch (order) {
    case EntryOrder.newestDate:
      sorted.sort((a, b) => byDate(a, b, newest: true));
    case EntryOrder.oldestDate:
      sorted.sort((a, b) => byDate(a, b, newest: false));
    case EntryOrder.recentlyAdded:
      sorted.sort(byRecorded);
  }
  return sorted;
}
