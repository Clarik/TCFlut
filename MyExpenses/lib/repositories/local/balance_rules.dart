// The balance and category rules. The server owns these. Later they are
// copied to the `ledger` Edge Function in TypeScript, and both versions must
// pass test/fixtures/balance_cases.json.

import '../../models/category.dart';
import '../../models/entry_kind.dart';
import '../../models/ledger_entry.dart';

/// The signed change that one entry makes to its account's balance.
///
/// Positive: the person owes you more. Negative: you owe them more.
int balanceDelta(EntryKind kind, int amountMinor) => switch (kind) {
  EntryKind.sent => amountMinor,
  EntryKind.received => -amountMinor,
};

/// The first copy of each entry ID. Each ID counts once.
List<LedgerEntry> uniqueById(Iterable<LedgerEntry> entries) {
  final seen = <String>{};
  return [
    for (final entry in entries)
      if (seen.add(entry.id)) entry,
  ];
}

/// The balance of [accountId], from all rows of the Transactions tab.
int balanceOf(String accountId, Iterable<LedgerEntry> entries) {
  var balance = 0;
  for (final entry in uniqueById(entries)) {
    if (entry.accountId == accountId) balance += entry.balanceDeltaMinor;
  }
  return balance;
}

/// How an entry's stored category shows now: the list's spelling, or
/// deleted when the name is no longer in [categories]. Null when the entry
/// has no category.
({String? name, bool deleted})? resolveCategory(
  String? stored,
  Map<String, Category> categories,
) {
  if (stored == null || stored.trim().isEmpty) return null;
  final match = categories[categoryKey(stored)];
  return match == null
      ? (name: null, deleted: true)
      : (name: match.name, deleted: false);
}

/// The categories by [Category.key], for [resolveCategory].
Map<String, Category> categoriesByKey(Iterable<Category> categories) => {
  for (final c in categories) c.key: c,
};

/// What was sent and received per category in [entries]. Each entry ID
/// counts once. Named categories come first, largest total first, then
/// "No category", then "Deleted category".
List<CategoryTotal> categoryTotals(
  Iterable<LedgerEntry> entries,
  Iterable<Category> categories,
) {
  final byKey = categoriesByKey(categories);
  final sent = <String, int>{};
  final received = <String, int>{};
  final names = <String, String>{};
  const none = '\u0000none';
  const deleted = '\u0000deleted';
  for (final entry in uniqueById(entries)) {
    final resolved = resolveCategory(entry.category, byKey);
    final group = switch (resolved) {
      null => none,
      (deleted: true, name: _) => deleted,
      (deleted: false, name: final name) => categoryKey(name!),
    };
    if (resolved?.name case final name?) names[group] = name;
    final totals = entry.kind == EntryKind.sent ? sent : received;
    totals[group] = (totals[group] ?? 0) + entry.amountMinor;
  }

  CategoryTotal total(String group) => CategoryTotal(
    group: switch (group) {
      none => CategoryGroup.none,
      deleted => CategoryGroup.deleted,
      _ => CategoryGroup.named,
    },
    name: names[group],
    sentMinor: sent[group] ?? 0,
    receivedMinor: received[group] ?? 0,
  );

  int size(CategoryTotal t) => t.sentMinor + t.receivedMinor;
  final named =
      [
        for (final group in {...sent.keys, ...received.keys})
          if (group != none && group != deleted) total(group),
      ]..sort((a, b) {
        final bySize = size(b).compareTo(size(a));
        return bySize != 0 ? bySize : a.name!.compareTo(b.name!);
      });
  bool used(String group) =>
      sent.containsKey(group) || received.containsKey(group);
  return [
    ...named,
    if (used(none)) total(none),
    if (used(deleted)) total(deleted),
  ];
}
