import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/models/entry_kind.dart';
import 'package:my_expenses/models/ledger_entry.dart';
import 'package:my_expenses/repositories/ledger_repository.dart';
import 'package:my_expenses/repositories/local/report_rules.dart';

void main() {
  LedgerEntry entry(
    String id,
    EntryKind kind,
    int amount, {
    String? on,
    String? detail,
  }) => LedgerEntry(
    id: id,
    accountId: 'acc-1',
    kind: kind,
    amountMinor: amount,
    balanceDeltaMinor: kind == EntryKind.sent ? amount : -amount,
    occurredOn: on,
    recordedAt: DateTime.utc(2026, 11, 26),
    recordedBy: 'user-owner',
    detail: detail,
  );

  test('months across a new year, and a single month', () {
    expect(monthsBetween('2025-11', '2026-02'), [
      '2025-11',
      '2025-12',
      '2026-01',
      '2026-02',
    ]);
    expect(monthsBetween('2026-05', '2026-05'), ['2026-05']);
    expect(monthsBetween('2026-06', '2026-05'), isEmpty);
  });

  test('month totals count each ID once and skip undated entries', () {
    final a = entry('a', EntryKind.sent, 100, on: '2026-01-05');
    final totals = monthTotals(
      [
        a,
        a,
        entry('b', EntryKind.received, 40, on: '2026-01-09'),
        entry('c', EntryKind.sent, 7),
      ],
      ['2026-01', '2026-02'],
    );
    expect(totals, const [
      MonthTotal(month: '2026-01', sentMinor: 100, receivedMinor: 40),
      MonthTotal(month: '2026-02', sentMinor: 0, receivedMinor: 0),
    ]);
  });

  test('the balance steps once per day; earlier days make the start', () {
    final series = balanceSeries(
      [
        entry('a', EntryKind.sent, 100, on: '2026-01-01'),
        entry('b', EntryKind.sent, 50),
        entry('c', EntryKind.received, 30, on: '2026-02-01'),
        entry('d', EntryKind.sent, 10, on: '2026-02-01'),
        entry('e', EntryKind.sent, 999, on: '2026-04-01'),
      ],
      from: '2026-01-15',
      to: '2026-03-31',
    );
    expect(series.start, 150);
    expect(series.points, const [
      BalancePoint(date: '2026-02-01', balanceMinor: 130),
    ]);
  });

  test('text: every word, any field, digits in the whole amount', () {
    final e = entry('a', EntryKind.sent, 150000, detail: 'Train tickets');
    bool find(String text) =>
        matchesText(text, e, personName: 'Mom', categoryName: 'Transport');
    expect(find(''), isTrue);
    expect(find('train MOM'), isTrue);
    expect(find('trans'), isTrue);
    expect(find('1,500'), isTrue);
    expect(find('500'), isTrue);
    // Cents are not part of the digits.
    expect(find('150000'), isFalse);
    expect(find('train dad'), isFalse);
  });

  test('text: an amount with cents, typed in either language', () {
    bool find(String text, int amountMinor) => matchesText(
      text,
      entry('a', EntryKind.sent, amountMinor),
      personName: 'Mom',
    );
    // 12.50
    for (final word in ['12.50', '12,50', '12.5', '12,5', '2.50']) {
      expect(find(word, 1250), isTrue, reason: word);
    }
    expect(find('12.55', 1250), isFalse);
    // 12.50 is not 1,250.
    expect(find('12.50', 125000), isFalse);
    // 1,500.50
    for (final word in ['1,500.50', '1.500,50', '1500.5', '500.50']) {
      expect(find(word, 150050), isTrue, reason: word);
    }
    // Three digits after the point: a thousands separator, as before.
    expect(find('1.500', 150050), isTrue);
    expect(find('0.50', 50), isTrue);
    expect(find('0.50', 1050), isTrue);
    expect(find('0.50', 150), isFalse);
  });
}
