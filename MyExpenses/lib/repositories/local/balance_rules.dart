// The balance rules. The server owns these. Later they are copied to the
// `ledger` Edge Function in TypeScript, and both versions must pass
// test/fixtures/balance_cases.json.

import '../../models/entry_kind.dart';
import '../../models/ledger_entry.dart';
import '../../models/tracked_account.dart';

/// The signed change that one new entry makes to its account's balance.
///
/// Positive: the person or group owes you more. Negative: you owe them more.
int balanceDelta(EntryKind kind, int amountMinor) {
  switch (kind) {
    case EntryKind.paidForParty:
    case EntryKind.advanceToParty:
    case EntryKind.repaymentSent:
      return amountMinor;
    case EntryKind.repaymentReceived:
    case EntryKind.partyPaidForMe:
      return -amountMinor;
    case EntryKind.spentFromAdvance:
    case EntryKind.personalExpense:
    case EntryKind.voidEntry:
      return 0;
    case EntryKind.openingBalance:
    case EntryKind.legacyEntry:
      throw ArgumentError.value(
        kind,
        'kind',
        'Imported entries carry their own signed change',
      );
  }
}

/// Whether [entry] counts in the spending report of [account].
///
/// A tracked account counts direct expenses you covered and purchases made
/// with advances. Personal counts your own expenses and bills that someone
/// else paid for you, in any account.
bool countsAsSpendingFor(TrackedAccount account, LedgerEntry entry) {
  if (account.isPersonal) {
    return entry.kind == EntryKind.partyPaidForMe ||
        (entry.kind == EntryKind.personalExpense &&
            entry.accountId == account.id);
  }
  return entry.accountId == account.id &&
      (entry.kind == EntryKind.paidForParty ||
          entry.kind == EntryKind.spentFromAdvance);
}

/// The first copy of each entry ID. Each ID counts once.
List<LedgerEntry> uniqueById(Iterable<LedgerEntry> entries) {
  final seen = <String>{};
  return [
    for (final entry in entries)
      if (seen.add(entry.id)) entry,
  ];
}

/// IDs of the entries that a void row cancels.
Set<String> voidedIds(Iterable<LedgerEntry> entries) => {
  for (final entry in uniqueById(entries))
    if (entry.kind == EntryKind.voidEntry && entry.linkedId != null)
      entry.linkedId!,
};

/// The entries that count in balances and spending: each ID once, with
/// void rows and voided entries left out.
List<LedgerEntry> countedEntries(Iterable<LedgerEntry> entries) {
  final unique = uniqueById(entries);
  final voided = voidedIds(unique);
  return [
    for (final entry in unique)
      if (entry.kind != EntryKind.voidEntry && !voided.contains(entry.id))
        entry,
  ];
}

class LedgerTotals {
  const LedgerTotals({
    required this.balanceMinor,
    required this.spendingMinor,
    required this.monthlySpendingMinor,
    required this.undatedSpendingMinor,
  });

  final int balanceMinor;
  final int spendingMinor;

  /// Spending per `YYYY-MM`, newest month first.
  final Map<String, int> monthlySpendingMinor;

  /// Spending with no recorded date, kept apart from the monthly totals.
  final int undatedSpendingMinor;
}

/// Balance and spending of [account], from all rows of the Transactions tab.
LedgerTotals totalsFor(TrackedAccount account, Iterable<LedgerEntry> entries) {
  final counted = countedEntries(entries);
  var balance = 0;
  var spending = 0;
  var undated = 0;
  final monthly = <String, int>{};
  for (final entry in counted) {
    if (entry.accountId == account.id) balance += entry.balanceDeltaMinor;
    if (!countsAsSpendingFor(account, entry)) continue;
    spending += entry.amountMinor;
    final month = entry.month;
    if (month == null) {
      undated += entry.amountMinor;
    } else {
      monthly[month] = (monthly[month] ?? 0) + entry.amountMinor;
    }
  }
  final months = monthly.keys.toList()..sort((a, b) => b.compareTo(a));
  return LedgerTotals(
    balanceMinor: balance,
    spendingMinor: spending,
    monthlySpendingMinor: {for (final m in months) m: monthly[m]!},
    undatedSpendingMinor: undated,
  );
}
