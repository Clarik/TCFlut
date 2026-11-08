import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/models/entry_kind.dart';
import 'package:my_expenses/models/ledger_entry.dart';
import 'package:my_expenses/repositories/ledger_repository.dart';
import 'package:my_expenses/view_models/entry_order.dart';

void main() {
  // id, date, recorded on day N of November.
  final items = [
    _item('old-date-added-last', '2026-10-01', recordedDay: 25),
    _item('new-date', '2026-11-20', recordedDay: 20),
    _item('undated-early', null, recordedDay: 2),
    _item('same-date-early', '2026-11-05', recordedDay: 5),
    _item('same-date-late', '2026-11-05', recordedDay: 6),
    _item('undated-late', null, recordedDay: 24),
  ];

  List<String> ids(EntryOrder order) => [
    for (final i in sortEntries(items, order)) i.entry.id,
  ];

  test('newest date first; same date: recorded last first; undated last', () {
    expect(ids(EntryOrder.newestDate), [
      'new-date',
      'same-date-late',
      'same-date-early',
      'old-date-added-last',
      'undated-late',
      'undated-early',
    ]);
  });

  test('oldest date first; undated still last', () {
    expect(ids(EntryOrder.oldestDate), [
      'old-date-added-last',
      'same-date-late',
      'same-date-early',
      'new-date',
      'undated-late',
      'undated-early',
    ]);
  });

  test('recently added first, dated or not', () {
    expect(ids(EntryOrder.recentlyAdded), [
      'old-date-added-last',
      'undated-late',
      'new-date',
      'same-date-late',
      'same-date-early',
      'undated-early',
    ]);
  });

  test('the same time: a fixed order by ID', () {
    final tied = [
      _item('b', null, recordedDay: 1),
      _item('a', null, recordedDay: 1),
    ];
    expect(sortEntries(tied, EntryOrder.recentlyAdded).map((i) => i.entry.id), [
      'a',
      'b',
    ]);
  });

  test('an empty list and the input list stay as they are', () {
    expect(sortEntries(const [], EntryOrder.newestDate), isEmpty);
    final copy = [...items];
    sortEntries(items, EntryOrder.oldestDate);
    expect(items, copy);
  });

  test('a saved name reads back; an unknown one gives the default', () {
    expect(EntryOrder.fromName('oldestDate'), EntryOrder.oldestDate);
    expect(EntryOrder.fromName('sideways'), EntryOrder.newestDate);
    expect(EntryOrder.fromName(null), EntryOrder.newestDate);
  });
}

HistoryItem _item(String id, String? date, {required int recordedDay}) =>
    HistoryItem(
      LedgerEntry(
        id: id,
        accountId: 'acc-1',
        kind: EntryKind.sent,
        amountMinor: 100,
        balanceDeltaMinor: 100,
        occurredOn: date,
        recordedAt: DateTime.utc(2026, 11, recordedDay),
        recordedBy: 'user-owner',
      ),
    );
