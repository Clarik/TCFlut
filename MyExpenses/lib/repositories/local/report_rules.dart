// The search and report rules. Like balance_rules.dart, the server owns
// these, and the Edge Function must give the same results later.

import '../../models/entry_kind.dart';
import '../../models/ledger_entry.dart';
import '../../models/tracked_account.dart';
import '../ledger_repository.dart';
import 'balance_rules.dart';

/// Every month from [first] to [last] (`YYYY-MM`), both included, oldest
/// first.
List<String> monthsBetween(String first, String last) {
  var year = int.parse(first.substring(0, 4));
  var month = int.parse(first.substring(5, 7));
  final months = <String>[];
  while (true) {
    final text =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
    if (text.compareTo(last) > 0) break;
    months.add(text);
    month++;
    if (month > 12) {
      month = 1;
      year++;
    }
  }
  return months;
}

/// Sent and received per month in [months]. Entries in other months and
/// undated entries are left out. Each entry ID counts once.
List<MonthTotal> monthTotals(
  Iterable<LedgerEntry> entries,
  List<String> months,
) {
  final sent = <String, int>{};
  final received = <String, int>{};
  for (final e in uniqueById(entries)) {
    final month = e.month;
    if (month == null) continue;
    final totals = e.kind == EntryKind.sent ? sent : received;
    totals[month] = (totals[month] ?? 0) + e.amountMinor;
  }
  return [
    for (final m in months)
      MonthTotal(
        month: m,
        sentMinor: sent[m] ?? 0,
        receivedMinor: received[m] ?? 0,
      ),
  ];
}

/// Sent and received per person, for the people in [accounts] that have
/// entries. Largest total first, then by name.
List<PersonTotal> personTotals(
  Iterable<LedgerEntry> entries,
  Iterable<TrackedAccount> accounts,
) {
  final sent = <String, int>{};
  final received = <String, int>{};
  for (final e in uniqueById(entries)) {
    final totals = e.kind == EntryKind.sent ? sent : received;
    totals[e.accountId] = (totals[e.accountId] ?? 0) + e.amountMinor;
  }
  final people = [
    for (final a in accounts)
      if (sent.containsKey(a.id) || received.containsKey(a.id))
        PersonTotal(
          account: a,
          sentMinor: sent[a.id] ?? 0,
          receivedMinor: received[a.id] ?? 0,
        ),
  ];
  int size(PersonTotal t) => t.sentMinor + t.receivedMinor;
  people.sort((a, b) {
    final bySize = size(b).compareTo(size(a));
    if (bySize != 0) return bySize;
    return a.account.displayName.toLowerCase().compareTo(
      b.account.displayName.toLowerCase(),
    );
  });
  return people;
}

/// How the balance of [entries] moves over time.
///
/// `start` is the balance before the period: undated entries count from
/// the beginning, and so do entries dated before [from]. Then one point per
/// day with entries, up to [to], with the balance at the end of that day.
/// Without [from] and [to], every dated entry gets a point.
({int start, List<BalancePoint> points}) balanceSeries(
  Iterable<LedgerEntry> entries, {
  String? from,
  String? to,
}) {
  var start = 0;
  final byDay = <String, int>{};
  for (final e in uniqueById(entries)) {
    final date = e.occurredOn;
    if (date == null || (from != null && date.compareTo(from) < 0)) {
      start += e.balanceDeltaMinor;
    } else if (to == null || date.compareTo(to) <= 0) {
      byDay[date] = (byDay[date] ?? 0) + e.balanceDeltaMinor;
    }
  }
  final days = byDay.keys.toList()..sort();
  var balance = start;
  return (
    start: start,
    points: [
      for (final day in days)
        BalancePoint(date: day, balanceMinor: balance += byDay[day]!),
    ],
  );
}

/// True when every word of [text] is in the note, the category, the
/// person's name, or the amount. Upper and lower case do not matter. A
/// word of digits (with `.` or `,`) also matches when its digits are in
/// the whole amount: "150" finds 150,000 and 1,500. A word that ends with
/// `.` or `,` and 1 or 2 digits has cents, in either language: "12.50",
/// "12,5", and "1.500,50" match amounts that end in those digits and
/// cents, such as 12.50, 112.50, and 1,500.50.
bool matchesText(
  String text,
  LedgerEntry entry, {
  required String personName,
  String? categoryName,
}) {
  final words = text.toLowerCase().split(RegExp(r'\s+'))
    ..removeWhere((w) => w.isEmpty);
  if (words.isEmpty) return true;
  final fields = [
    personName.toLowerCase(),
    if (entry.detail != null) entry.detail!.toLowerCase(),
    if (categoryName != null) categoryName.toLowerCase(),
    // The stored name too, so a deleted category is still found.
    if (entry.category != null) entry.category!.toLowerCase(),
  ];
  final units = (entry.amountMinor ~/ 100).toString();
  // All digits with the cents, such as "1250" for 12.50 and "050" for 0.50.
  final withCents = entry.amountMinor.toString().padLeft(3, '0');
  bool matches(String word) {
    if (fields.any((f) => f.contains(word))) return true;
    if (!RegExp(r'^[\d.,]+$').hasMatch(word)) return false;
    final cents = RegExp(r'^([\d.,]*)[.,](\d{1,2})$').firstMatch(word);
    if (cents != null) {
      final whole = cents[1]!.replaceAll(RegExp(r'[.,]'), '');
      return withCents.endsWith('$whole${cents[2]!.padRight(2, '0')}');
    }
    final digits = word.replaceAll(RegExp(r'[.,]'), '');
    return digits.isNotEmpty && units.contains(digits);
  }

  return words.every(matches);
}
