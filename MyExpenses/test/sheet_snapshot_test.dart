import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/repositories/local/local_store.dart';
import 'package:my_expenses/repositories/sync/sheet_snapshot.dart';
import 'package:my_expenses/repositories/sync/sheet_sync_exception.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'full_storage.dart';

Map<String, dynamic> _entry([Map<String, dynamic> changes = const {}]) => {
  'id': 'e1',
  'account_id': 'a1',
  'kind': 'received',
  'amount_minor': 1200,
  'balance_delta_minor': -1200,
  'occurred_on': '2026-11-30',
  'recorded_at': '2026-11-30T01:02:03.000Z',
  'recorded_by': 'owner',
  'updated_at': null,
  'updated_by': null,
  'category': 'Food',
  'detail': '=1+1',
  'source_ref': null,
  ...changes,
};

Map<String, dynamic> _data([Map<String, dynamic> changes = const {}]) => {
  'appSchema': '2',
  'accounts': [
    {'id': 'a1', 'display_name': 'Mom'},
  ],
  'transactions': [
    _entry(),
    _entry({'id': 'e2', 'position': 0, 'settlement': true}),
  ],
  'categories': [
    {'name': 'Food', 'last_used_at': '2026-11-30T01:02:03.000Z'},
  ],
  'deleted': [
    {
      'entry': _entry({'id': 'e3', 'account_id': 'a2'}),
      'deleted_at': '2026-12-01T00:00:00.000Z',
      'deleted_by': 'owner',
    },
  ],
  'deletedAccounts': [
    {
      'account': {'id': 'a2', 'display_name': 'Sam'},
      'deleted_at': '2026-12-01T00:00:00.000Z',
      'deleted_by': 'owner',
    },
  ],
  ...changes,
};

Matcher _refusedAt(String tab, int row, String column) => throwsA(
  isA<SheetSyncException>()
      .having((e) => e.code, 'code', SheetSyncCode.badValue)
      .having((e) => (e.tab, e.row, e.column), 'place', (tab, row, column)),
);

Matcher _refused(SheetSyncCode code) =>
    throwsA(isA<SheetSyncException>().having((e) => e.code, 'code', code));

void main() {
  test('nothing is lost on the way to the Sheet and back', () {
    final text = jsonEncode(SheetSnapshot.fromJson(_data()).toJson());
    expect(jsonDecode(text), _data());
  });

  test('unknown extra keys are ignored, 12.0 is 12', () {
    final snapshot = SheetSnapshot.fromJson(
      _data({
        'transactions': [
          _entry({
            'my notes': 'x',
            'amount_minor': 1200.0,
            'balance_delta_minor': -1200.0,
          }),
        ],
      }),
    );
    expect(snapshot.entries.single.amountMinor, 1200);
  });

  test('a wrong value is refused with its tab, row and column', () {
    void entry(Map<String, dynamic> changes, String column) => expect(
      () => SheetSnapshot.fromJson(
        _data({
          'transactions': [
            _entry(),
            _entry({'id': 'e2', ...changes}),
          ],
        }),
      ),
      _refusedAt('Transactions', 3, column),
      reason: '$changes',
    );

    entry({'id': 'e1'}, 'id');
    entry({'id': null}, 'id');
    entry({'account_id': 'nobody'}, 'account_id');
    entry({'kind': 'gift'}, 'kind');
    entry({'amount_minor': 12.5}, 'amount_minor');
    entry({'amount_minor': '12'}, 'amount_minor');
    entry({'amount_minor': null}, 'amount_minor');
    entry({'amount_minor': 0}, 'amount_minor');
    entry({'amount_minor': 100000000000000}, 'amount_minor');
    entry({'balance_delta_minor': 1200}, 'balance_delta_minor');
    entry({'occurred_on': '30/11/2026'}, 'occurred_on');
    entry({'occurred_on': '2026-02-30'}, 'occurred_on');
    entry({'recorded_at': 'yesterday'}, 'recorded_at');
    entry({'detail': 'x' * 501}, 'detail');
    entry({'position': 1.5}, 'position');
    entry({'settlement': 'maybe'}, 'settlement');

    expect(
      () => SheetSnapshot.fromJson(
        _data({
          'accounts': [
            {'id': 'a1', 'display_name': 'Mom'},
            {'id': 'a3', 'display_name': ' mom '},
          ],
        }),
      ),
      _refusedAt('Accounts', 3, 'display_name'),
    );
    expect(
      () => SheetSnapshot.fromJson(
        _data({
          'categories': [
            {'name': 'Food', 'last_used_at': '2026-11-30T01:02:03.000Z'},
            {'name': 'food', 'last_used_at': '2026-11-30T01:02:03.000Z'},
          ],
        }),
      ),
      _refusedAt('Categories', 3, 'name'),
    );
  });

  test('an empty Sheet, newer data, and a missing list', () {
    expect(
      () => SheetSnapshot.fromJson(_data({'appSchema': null})),
      _refused(SheetSyncCode.emptySheet),
    );
    expect(
      () => SheetSnapshot.fromJson(_data({'appSchema': '3'})),
      _refused(SheetSyncCode.newerData),
    );
    expect(
      () => SheetSnapshot.fromJson(_data()..remove('deleted')),
      _refused(SheetSyncCode.unexpected),
    );
  });

  test('replaceAll keeps a backup; a full storage changes nothing', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = FullStoragePrefs(await SharedPreferences.getInstance());
    final store = LocalStore(prefs);
    await store.upgrade();
    final before = jsonEncode(store.exportSnapshot().toJson());

    prefs.mode = FullMode.throws;
    await expectLater(
      store.replaceAll(SheetSnapshot.fromJson(_data())),
      throwsA(anything),
    );
    prefs.mode = FullMode.off;
    expect(jsonEncode(store.exportSnapshot().toJson()), before);

    await store.replaceAll(SheetSnapshot.fromJson(_data()));
    expect(store.exportSnapshot().toJson(), _data());
    expect(prefs.getString('sync.backup'), isNotNull);
  });
}
