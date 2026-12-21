import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/models/entry_kind.dart';
import 'package:my_expenses/repositories/ledger_repository.dart';
import 'package:my_expenses/repositories/local/local_ledger_repository.dart';
import 'package:my_expenses/repositories/local/local_store.dart';
import 'package:my_expenses/repositories/local/local_test_tools.dart';
import 'package:my_expenses/repositories/local/sample_data.dart';
import 'package:my_expenses/repositories/sync/sheet_client.dart';
import 'package:my_expenses/repositories/sync/sheet_sync_exception.dart';
import 'package:my_expenses/repositories/sync/sheet_sync_service.dart';
import 'package:my_expenses/repositories/sync/sync_state.dart';
import 'package:my_expenses/repositories/sync/synced_ledger_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_sheet_script.dart';

/// One open app (or browser tab) with a link to [script]. Call everything
/// inside fakeAsync: [run] waits until the action is done.
class _Device {
  _Device(this.async, this.script, {String Function()? key}) {
    store = run(LocalStore.open());
    local = LocalLedgerRepository(
      store: store,
      currentUserId: () => ownerUserId,
    );
    sync = SheetSyncService(
      store: store,
      client: () => linked
          ? SheetClient(
              link: 'https://script.google.com/macros/s/A/exec',
              key: key?.call() ?? 'secret',
              http: script.client,
              followRedirects: false,
            )
          : null,
    );
    ledger = SyncedLedgerRepository(local, onChanged: sync.changed);
    tools = LocalTestTools(
      store: store,
      ledger: local,
      onDataReplaced: sync.refresh,
    );
    addTearDown(sync.dispose);
  }

  final FakeAsync async;
  final FakeSheetScript script;
  bool linked = true;
  int _number = 0;
  late final LocalStore store;
  late final LocalLedgerRepository local;
  late final SheetSyncService sync;
  late final SyncedLedgerRepository ledger;
  late final LocalTestTools tools;

  T run<T>(Future<T> future) {
    late T result;
    var done = false;
    future.then((value) {
      result = value;
      done = true;
    });
    async.elapse(const Duration(milliseconds: 1));
    if (!done) fail('Not finished.');
    return result;
  }

  /// Copies this device's data to the empty Sheet.
  void connectEmpty() {
    final result = run(sync.connect()) as NeedsChoice;
    expect(result.sheet.isEmpty, isTrue);
    expect(run(sync.replaceSheet(result.sheet)), isTrue);
  }

  void addEntry([String note = 'note']) {
    run(
      ledger.createTransaction(
        accountId: 'acc-mom',
        kind: EntryKind.sent,
        amountMinor: 100,
        requestId: '${identityHashCode(this)}-${_number++}',
        detail: note,
      ),
    );
  }

  void wait([Duration time = const Duration(seconds: 4)]) => async.elapse(time);

  bool hasNote(String note) =>
      script.rows('transactions').any((e) => (e as Map)['detail'] == note);

  void expectSame() {
    expect(script.snapshot, store.exportSnapshot().toJson());
    expect(sync.state.waiting, 0);
    expect(sync.state.revision, script.revision);
    expect(sync.state.pause, SyncPause.none);
    expect(sync.problem, isNull);
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  void inTime(
    String name,
    void Function(_Device device, FakeSheetScript script) body,
  ) => test(
    name,
    () => fakeAsync((async) {
      final script = FakeSheetScript();
      body(_Device(async, script), script);
    }),
  );

  inTime('nothing is sent before the user connects', (device, script) {
    device.addEntry();
    device.wait(const Duration(minutes: 10));
    device.run(device.sync.resume());
    expect(script.actions, isEmpty);
  });

  inTime('no link: nothing is counted or sent', (device, script) {
    device.linked = false;
    device.addEntry();
    device.wait();
    expect(script.actions, isEmpty);
    expect(device.sync.state.changes, 0);
  });

  inTime('an empty Sheet gets this device\'s data, then every change', (
    device,
    script,
  ) {
    device.connectEmpty();
    device.expectSame();
    expect(script.revision, 1);

    // Five quick changes are one push.
    for (var i = 0; i < 5; i++) {
      device.addEntry('quick $i');
      device.wait(const Duration(seconds: 1));
    }
    expect(device.sync.state.waiting, 5);
    device.wait();
    device.expectSame();
    expect(script.revision, 2);
    expect(device.hasNote('quick 4'), isTrue);
  });

  inTime('another device: load the Sheet, or replace it', (device, script) {
    device.addEntry('from the first');
    device.connectEmpty();

    SharedPreferences.setMockInitialValues({});
    final second = _Device(device.async, script);
    final choice = second.run(second.sync.connect()) as NeedsChoice;
    expect(choice.sheet.isEmpty, isFalse);
    expect(choice.sheet.people, 4);
    // Until the user chooses, nothing goes out.
    second.addEntry();
    second.wait();
    expect(script.revision, 1);

    expect(second.run(second.sync.loadSheet()), isTrue);
    second.expectSame();
    expect(
      second.store.loadEntries().any((e) => e.detail == 'from the first'),
      isTrue,
    );

    // Replace: exactly what the user saw, or nothing.
    script.changedElsewhere();
    expect(second.run(second.sync.replaceSheet(choice.sheet)), isFalse);
    expect(second.sync.problem!.code, SheetSyncCode.conflict);
    final again = second.run(second.sync.connect()) as NeedsChoice;
    expect(second.run(second.sync.replaceSheet(again.sheet)), isTrue);
    second.expectSame();
  });

  inTime('a conflict stops sending until the user chooses', (device, script) {
    device.connectEmpty();
    script.changedElsewhere();
    device.addEntry('mine');
    device.wait();
    expect(device.sync.state.pause, SyncPause.conflict);
    final asked = script.actions.length;
    device.addEntry();
    device.wait(const Duration(hours: 1));
    expect(script.actions.length, asked);
    expect(device.hasNote('mine'), isFalse);

    final choice = device.run(device.sync.connect()) as NeedsChoice;
    expect(device.run(device.sync.replaceSheet(choice.sheet)), isTrue);
    device.expectSame();
    expect(device.hasNote('mine'), isTrue);
  });

  inTime('sync now finds a change on another device', (device, script) {
    device.connectEmpty();
    expect(device.run(device.sync.syncNow()), isTrue);
    expect(script.pushes, 1);
    script.changedElsewhere();
    expect(device.run(device.sync.syncNow()), isFalse);
    expect(device.sync.state.pause, SyncPause.conflict);
  });

  inTime('a lost reply, then a newer change: both arrive, no conflict', (
    device,
    script,
  ) {
    device.connectEmpty();
    script.loseNextReply = true;
    device.addEntry('first');
    device.wait();
    expect(device.hasNote('first'), isTrue);
    expect(device.sync.problem!.code, SheetSyncCode.noReply);
    device.addEntry('second');
    device.wait();
    device.expectSame();
    expect(device.hasNote('second'), isTrue);
    expect(script.revision, 3);
  });

  inTime('a lost reply, found again after a restart: not sent twice', (
    device,
    script,
  ) {
    device.connectEmpty();
    script.loseNextReply = true;
    device.addEntry();
    device.wait();
    device.linked = false; // the app is closed

    final reopened = _Device(device.async, script);
    reopened.run(reopened.sync.resume());
    reopened.expectSame();
    expect(script.revision, 2);
  });

  inTime('the reply of the first copy is lost', (device, script) {
    final choice = device.run(device.sync.connect()) as NeedsChoice;
    script.loseNextReply = true;
    expect(device.run(device.sync.replaceSheet(choice.sheet)), isFalse);
    expect(device.sync.state.connected, isFalse);
    expect(device.run(device.sync.connect()), isA<Connected>());
    device.expectSame();
    expect(script.revision, 1);
  });

  inTime('offline: tries again after 10 s, 30 s, 2 min, 5 min, 5 min', (
    device,
    script,
  ) {
    device.connectEmpty();
    script.offline = true;
    device.addEntry();
    final tries = <int>[];
    var seconds = 0;
    device.sync.addListener(() {
      if (device.sync.running) tries.add(seconds);
    });
    for (; seconds < 900; seconds++) {
      device.async.elapse(const Duration(seconds: 1));
    }
    final gaps = [
      for (var i = 1; i < tries.length; i++) tries[i] - tries[i - 1],
    ];
    expect(gaps, [10, 30, 120, 300, 300]);

    script.offline = false;
    device.run(device.sync.resume());
    device.expectSame();
  });

  inTime('a change while a push runs is sent after it', (device, script) {
    device.connectEmpty();
    device.addEntry('first');
    script.duringPush = () async {
      await device.ledger.createCategory(name: 'During');
    };
    device.wait(const Duration(seconds: 3, milliseconds: 100));
    expect(device.sync.state.waiting, 1);
    device.wait();
    device.expectSame();
    expect(script.revision, 3);
  });

  inTime('reset or start empty ends the connection, also during a push', (
    device,
    script,
  ) {
    device.connectEmpty();
    device.run(device.tools.resetData());
    expect(device.sync.state.connected, isFalse);
    device.addEntry();
    device.wait();
    expect(script.revision, 1);

    final choice = device.run(device.sync.connect()) as NeedsChoice;
    device.run(device.sync.replaceSheet(choice.sheet));
    device.addEntry();
    script.duringPush = device.tools.startEmpty;
    device.wait();
    // The late reply does not connect it again.
    expect(device.sync.state.connected, isFalse);
    device.wait(const Duration(minutes: 10));
    expect(script.rows('accounts'), isNotEmpty);
  });

  inTime('two tabs of one browser do not get in conflict', (device, script) {
    device.connectEmpty();
    final other = _Device(device.async, script);
    device.addEntry('tab one');
    other.addEntry('tab two');
    device.wait();
    expect(device.hasNote('tab one') && device.hasNote('tab two'), isTrue);
    other.addEntry('later');
    other.wait();
    device.addEntry('last');
    device.wait();
    device.expectSame();
    other.expectSame();
    expect(device.hasNote('last') && device.hasNote('later'), isTrue);
  });

  test('a wrong key stops sending until the key is right', () {
    fakeAsync((async) {
      final script = FakeSheetScript();
      var key = 'secret';
      final device = _Device(async, script, key: () => key)..connectEmpty();
      key = 'wrong';
      device.addEntry();
      device.wait(const Duration(hours: 1));
      expect(device.sync.state.pause, SyncPause.badKey);
      expect(script.actions, ['ping', 'push', 'push']);
      key = 'secret';
      expect(device.run(device.sync.connect()), isA<Connected>());
      device.expectSame();
    });
  });

  inTime('restore: a bad cell or an empty Sheet changes nothing', (
    device,
    script,
  ) {
    final before = device.store.exportSnapshot().toJson();
    expect(device.run(device.sync.loadSheet()), isFalse);
    expect(device.sync.problem!.code, SheetSyncCode.emptySheet);

    device.connectEmpty();
    (script.rows('transactions')[1] as Map)['amount_minor'] = 'abc';
    expect(device.run(device.sync.loadSheet()), isFalse);
    expect(
      '${device.sync.problem}',
      contains('Transactions row 3 amount_minor'),
    );
    expect(device.store.exportSnapshot().toJson(), before);
  });

  test('a reload during a write does not bring the old value back', () async {
    final store = await LocalStore.open();
    final people = store.loadAccounts();
    final reload = store.reload();
    final save = store.saveAccounts([people.first]);
    final counts = [
      for (var i = 0; i < 3; i++) store.updateSync((s) => s.withChange()),
    ];
    await Future.wait([reload, save, store.reload(), ...counts]);
    expect(store.loadAccounts(), hasLength(1));
    expect(store.syncState.changes, 3);
  });

  inTime('every change is counted; reads and refused changes are not', (
    device,
    script,
  ) {
    var count = 0;
    final ledger = SyncedLedgerRepository(
      device.local,
      onChanged: () => count++,
    );
    void changes(Future<Object?> action) {
      final before = count;
      device.run(action);
      expect(count, before + 1);
    }

    final entry = device.store.loadEntries().firstWhere(
      (e) => e.accountId == 'acc-mom',
    );
    changes(ledger.createAccount(displayName: 'Kim', requestId: 'r1'));
    changes(ledger.updateAccount(accountId: 'acc-sam', displayName: 'Sami'));
    changes(ledger.deleteAccount(accountId: 'acc-sam'));
    changes(ledger.restoreAccount(accountId: 'acc-sam'));
    changes(
      ledger.updateTransaction(
        accountId: 'acc-mom',
        entryId: entry.id,
        kind: entry.kind,
        amountMinor: 700,
      ),
    );
    changes(ledger.deleteTransaction(accountId: 'acc-mom', entryId: entry.id));
    changes(ledger.restoreTransaction(entryId: entry.id));
    changes(
      ledger.reorderDay(
        accountId: 'acc-mom',
        occurredOn: null,
        entryIds: [
          for (final e in device.store.loadEntries())
            if (e.accountId == 'acc-mom' && e.occurredOn == null) e.id,
        ],
      ),
    );
    changes(ledger.createCategory(name: 'New'));
    changes(ledger.renameCategory(name: 'New', newName: 'Newer'));
    changes(ledger.deleteCategory(name: 'Newer'));

    // A lost reply: the change is saved.
    device.local.loseNextReply = true;
    final before = count;
    Object? error;
    ledger
        .createAccount(displayName: 'Lost', requestId: 'r2')
        .then(
          (_) {},
          onError: (Object e) {
            error = e;
          },
        );
    device.wait();
    expect((error! as LedgerException).code, LedgerErrorCode.noReply);
    expect(count, before + 1);

    // Refused.
    ledger
        .createAccount(displayName: ' ', requestId: 'r3')
        .then(
          (_) {},
          onError: (Object e) {
            error = e;
          },
        );
    device.wait();
    expect((error! as LedgerException).code, LedgerErrorCode.invalidInput);
    device.run(ledger.listAccounts());
    device.run(ledger.listCategories());
    device.run(ledger.listDeletedTransactions());
    device.run(ledger.listDeletedAccounts());
    device.run(ledger.searchTransactions(const EntrySearch(text: 'a')));
    device.run(ledger.getReport());
    expect(count, before + 1);
  });
}
