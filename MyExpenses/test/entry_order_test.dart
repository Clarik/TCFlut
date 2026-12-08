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

  test('the same day: moved entries by place, new ones on top', () {
    final day = [
      _item('moved-2', '2026-11-05', recordedDay: 9, position: 2),
      _item('moved-0', '2026-11-05', recordedDay: 1, position: 0),
      _item('new', '2026-11-05', recordedDay: 10),
      _item('moved-1', '2026-11-05', recordedDay: 20, position: 1),
      _item('other-day', '2026-11-06', recordedDay: 1, position: 0),
    ];
    final expected = ['new', 'moved-0', 'moved-1', 'moved-2'];
    expect(sortEntries(day, EntryOrder.newestDate).map((i) => i.entry.id), [
      'other-day',
      ...expected,
    ]);
    // Oldest date first flips the days, not the order inside a day.
    expect(sortEntries(day, EntryOrder.oldestDate).map((i) => i.entry.id), [
      ...expected,
      'other-day',
    ]);
  });

  test('undated entries use the same rule', () {
    final undated = [
      _item('late', null, recordedDay: 9),
      _item('moved', null, recordedDay: 1, position: 0),
      _item('early', null, recordedDay: 2),
    ];
    expect(sortEntries(undated, EntryOrder.newestDate).map((i) => i.entry.id), [
      'late',
      'early',
      'moved',
    ]);
  });

  test('the same time: a fixed order by ID', () {
    final tied = [
      _item('b', null, recordedDay: 1),
      _item('a', null, recordedDay: 1),
    ];
    expect(sortEntries(tied, EntryOrder.newestDate).map((i) => i.entry.id), [
      'a',
      'b',
    ]);
  });

  test('groups by day keep the order', () {
    final groups = groupByDay(sortEntries(items, EntryOrder.newestDate));
    expect(groups.map((g) => g.date), [
      '2026-11-20',
      '2026-11-05',
      '2026-10-01',
      null,
    ]);
    expect(groups[1].items.map((i) => i.entry.id), [
      'same-date-late',
      'same-date-early',
    ]);
    expect(groupByDay(const []), isEmpty);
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
    // Removed: phones that saved it get the default.
    expect(EntryOrder.fromName('recentlyAdded'), EntryOrder.newestDate);
    expect(EntryOrder.fromName(null), EntryOrder.newestDate);
  });
}

HistoryItem _item(
  String id,
  String? date, {
  required int recordedDay,
  int? position,
}) => HistoryItem(
  LedgerEntry(
    id: id,
    accountId: 'acc-1',
    kind: EntryKind.sent,
    amountMinor: 100,
    balanceDeltaMinor: 100,
    occurredOn: date,
    recordedAt: DateTime.utc(2026, 11, recordedDay),
    recordedBy: 'user-owner',
    position: position,
  ),
);
