import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/models/category.dart';
import 'package:my_expenses/models/entry_kind.dart';
import 'package:my_expenses/models/ledger_entry.dart';
import 'package:my_expenses/models/tracked_account.dart';
import 'package:my_expenses/repositories/ledger_repository.dart';
import 'package:my_expenses/repositories/local/local_auth_repository.dart';
import 'package:my_expenses/repositories/local/local_ledger_repository.dart';
import 'package:my_expenses/repositories/local/local_store.dart';
import 'package:my_expenses/repositories/local/sample_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'full_storage.dart';

void main() {
  late SharedPreferences prefs;
  late LocalStore store;
  late LocalLedgerRepository repo;
  String? userId;
  late DateTime clock;

  LocalLedgerRepository newRepo(LocalStore store) => LocalLedgerRepository(
    store: store,
    currentUserId: () => userId,
    now: () => clock,
  );

  setUp(() async {
    clock = DateTime.utc(2026, 11, 26, 9);
    SharedPreferences.setMockInitialValues({});
    // As the app does: open() also marks the data version.
    store = await LocalStore.open();
    prefs = await SharedPreferences.getInstance();
    repo = newRepo(store);
    userId = ownerUserId;
  });

  Future<String> addKim([String requestId = 'req-kim']) async =>
      (await repo.createAccount(displayName: 'Kim', requestId: requestId)).id;

  Future<SavedEntry> record(
    String accountId,
    EntryKind kind,
    int amount, {
    required String requestId,
    String? occurredOn = '2026-11-20',
    String? category,
  }) => repo.createTransaction(
    accountId: accountId,
    kind: kind,
    amountMinor: amount,
    requestId: requestId,
    occurredOn: occurredOn,
    category: category,
  );

  Future<SavedEntry> edit(
    LedgerEntry entry, {
    EntryKind? kind,
    int? amount,
    String? occurredOn,
    String? category,
  }) => repo.updateTransaction(
    accountId: entry.accountId,
    entryId: entry.id,
    kind: kind ?? entry.kind,
    amountMinor: amount ?? entry.amountMinor,
    occurredOn: occurredOn ?? entry.occurredOn,
    category: category,
    detail: entry.detail,
  );

  Future<List<String>> categoryNames() async => [
    for (final c in await repo.listCategories()) c.name,
  ];

  group('access', () {
    List<Future<Object?> Function()> everyAction() => [
      repo.listAccounts,
      () => repo.createAccount(displayName: 'X', requestId: 'r'),
      () => repo.listTransactions(accountId: 'acc-sam'),
      () => record('acc-sam', EntryKind.sent, 10, requestId: 'r'),
      () => repo.updateTransaction(
        accountId: 'acc-sam',
        entryId: 'sample-6',
        kind: EntryKind.sent,
        amountMinor: 10,
      ),
      () => repo.deleteTransaction(accountId: 'acc-sam', entryId: 'sample-6'),
      () => repo.reorderDay(
        accountId: 'acc-sam',
        occurredOn: null,
        entryIds: const [],
      ),
      repo.listDeletedTransactions,
      () => repo.restoreTransaction(entryId: 'sample-6'),
      () => repo.updateAccount(accountId: 'acc-sam', displayName: 'S'),
      () => repo.deleteAccount(accountId: 'acc-sam'),
      repo.listDeletedAccounts,
      () => repo.restoreAccount(accountId: 'acc-sam'),
      repo.listCategories,
      () => repo.createCategory(name: 'Food'),
      () => repo.renameCategory(name: 'Bills', newName: 'Food'),
      () => repo.deleteCategory(name: 'Bills'),
      () => repo.searchTransactions(const EntrySearch()),
      () => repo.getReport(),
    ];

    test('no session: every action says not signed in', () async {
      userId = null;
      for (final action in everyAction()) {
        await _expectCode(action(), LedgerErrorCode.notSignedIn);
      }
    });

    test('a login that is not the owner is denied everything', () async {
      userId = otherUserId;
      for (final action in everyAction()) {
        await _expectCode(action(), LedgerErrorCode.forbidden);
      }
      // Nothing changed.
      userId = ownerUserId;
      expect(await categoryNames(), isNot(contains('Food')));
      expect(await categoryNames(), contains('Bills'));
      expect(
        store.loadAccounts().singleWhere((a) => a.id == 'acc-sam').displayName,
        'Sam',
      );
    });

    test('a sign-out in another tab ends the session in this tab', () async {
      // Two tabs, each with its own copy of the saved data, as on the web.
      final auth = LocalAuthRepository(store);
      await auth.signIn(email: 'owner@test.local', password: 'owner123');
      final saved = {for (final key in prefs.getKeys()) key: prefs.get(key)!};
      SharedPreferences.setMockInitialValues(saved);
      final otherStore = await LocalStore.open();
      final otherAuth = LocalAuthRepository(otherStore);
      await otherAuth.restoreSession();
      final here = LocalLedgerRepository(
        store: store,
        currentUserId: () => auth.activeUserId,
      );
      expect((await here.listAccounts()).accounts, isNotEmpty);

      // The other tab signs out. This tab still has its user in memory,
      // but the saved session is gone: no more access.
      await otherAuth.signOut();
      expect(auth.currentUser, isNotNull);
      await _expectCode(here.listAccounts(), LedgerErrorCode.notSignedIn);

      // Signed in there as someone else: still no access here.
      await otherAuth.signIn(email: 'other@test.local', password: 'other123');
      await _expectCode(here.listAccounts(), LedgerErrorCode.notSignedIn);
    });
  });

  group('people', () {
    test('the report: each person with the balance, by name', () async {
      final list = await repo.listAccounts();
      expect(
        [
          for (final s in list.accounts)
            (s.account.displayName, s.balanceMinor),
        ],
        [('Dad', 25000000), ('Mom', 40000000), ('Rina', -20000000), ('Sam', 0)],
      );
      // The totals on the main screen.
      expect(list.owedToYouMinor, 65000000);
      expect(list.youOweMinor, 20000000);
    });

    test('adding a person gives an empty, settled history', () async {
      final kim = await addKim();
      final history = await repo.listTransactions(accountId: kim);
      expect(history.summary.account.displayName, 'Kim');
      expect(history.summary.balanceMinor, 0);
      expect(history.entries, isEmpty);
      expect(history.categoryTotals, isEmpty);
      final names = (await repo.listAccounts()).accounts.map(
        (s) => s.account.displayName,
      );
      expect(names, ['Dad', 'Kim', 'Mom', 'Rina', 'Sam']);
    });

    test('the same request ID adds the person once', () async {
      final first = await addKim('same');
      final again = await addKim('same');
      expect(again, first);
      expect(store.loadAccounts().where((a) => a.id == first), hasLength(1));
    });

    test('a name is required', () async {
      await _expectCode(
        repo.createAccount(displayName: '   ', requestId: 'r'),
        LedgerErrorCode.invalidInput,
      );
      await _expectCode(
        repo.createAccount(displayName: 'x' * 101, requestId: 'r'),
        LedgerErrorCode.invalidInput,
      );
    });

    test('a name can be changed; the entries stay', () async {
      final kim = await addKim();
      await record(kim, EntryKind.sent, 300, requestId: 'a');

      final renamed = await repo.updateAccount(
        accountId: kim,
        displayName: '  Kimberly ',
      );
      expect(renamed, TrackedAccount(id: kim, displayName: 'Kimberly'));
      final history = await repo.listTransactions(accountId: kim);
      expect(history.summary.account.displayName, 'Kimberly');
      expect(history.summary.balanceMinor, 300);
      // Sending it again has the same effect.
      expect(
        await repo.updateAccount(accountId: kim, displayName: 'Kimberly'),
        renamed,
      );
      // The list is sorted by the new name.
      expect(
        [
          for (final s in (await repo.listAccounts()).accounts)
            s.account.displayName,
        ],
        ['Dad', 'Kimberly', 'Mom', 'Rina', 'Sam'],
      );
    });

    test('two people may not have the same name', () async {
      // Upper and lower case and spaces at the ends do not count.
      await _expectCode(
        repo.createAccount(displayName: ' mom ', requestId: 'new-mom'),
        LedgerErrorCode.invalidInput,
      );
      await _expectCode(
        repo.updateAccount(accountId: 'acc-sam', displayName: 'RINA'),
        LedgerErrorCode.invalidInput,
      );
      // A person may change the case of their own name.
      expect(
        (await repo.updateAccount(
          accountId: 'acc-sam',
          displayName: 'SAM',
        )).displayName,
        'SAM',
      );
      // A retry of an add still returns the saved person.
      final kim = await addKim();
      expect(
        (await repo.createAccount(displayName: 'Kim', requestId: 'req-kim')).id,
        kim,
      );

      // A removed person cannot come back while someone has their name.
      await repo.deleteAccount(accountId: 'acc-dad');
      final dad = await repo.createAccount(
        displayName: 'Dad',
        requestId: 'new-dad',
      );
      await _expectCode(
        repo.restoreAccount(accountId: 'acc-dad'),
        LedgerErrorCode.invalidInput,
      );
      await repo.updateAccount(accountId: dad.id, displayName: 'Dad 2');
      expect(
        (await repo.restoreAccount(accountId: 'acc-dad')).displayName,
        'Dad',
      );
    });

    test('a new name is checked like a first one', () async {
      for (final name in ['  ', 'x' * 101]) {
        await _expectCode(
          repo.updateAccount(accountId: 'acc-sam', displayName: name),
          LedgerErrorCode.invalidInput,
        );
      }
      await _expectCode(
        repo.updateAccount(accountId: 'no-such-person', displayName: 'X'),
        LedgerErrorCode.invalidInput,
      );
      expect(
        store.loadAccounts().singleWhere((a) => a.id == 'acc-sam').displayName,
        'Sam',
      );
    });
  });

  group('remove a person', () {
    late String kim;
    late LedgerEntry removedBefore;

    setUp(() async {
      kim = await addKim();
      await record(kim, EntryKind.sent, 300, requestId: 'a', category: 'Bills');
      await record(
        kim,
        EntryKind.received,
        100,
        requestId: 'b',
        occurredOn: null,
      );
      removedBefore = (await record(
        kim,
        EntryKind.sent,
        50,
        requestId: 'c',
      )).entry;
      await repo.deleteTransaction(accountId: kim, entryId: removedBefore.id);
      clock = clock.add(const Duration(minutes: 1));
    });

    Future<TrackedAccount> removeKim() => repo.deleteAccount(accountId: kim);

    test('the person and their entries leave every list', () async {
      final removed = await removeKim();
      expect(removed.displayName, 'Kim');
      expect(
        (await repo.listAccounts()).accounts.map((s) => s.account.id),
        isNot(contains(kim)),
      );
      await _expectCode(
        repo.listTransactions(accountId: kim),
        LedgerErrorCode.invalidInput,
      );
      await _expectCode(
        record(kim, EntryKind.sent, 1, requestId: 'd'),
        LedgerErrorCode.invalidInput,
      );
      // The entry removed before comes back with the person, not alone.
      expect(await repo.listDeletedTransactions(), isEmpty);

      final listed = (await repo.listDeletedAccounts()).single;
      expect(listed.summary.account, removed);
      expect(listed.summary.balanceMinor, 200);
      expect(listed.entryCount, 2);
      expect(listed.deletedAt, clock);
      expect(listed.expiresAt, clock.add(const Duration(hours: 24)));

      // Removing again (a retry) has the same effect.
      clock = clock.add(const Duration(minutes: 5));
      expect(await removeKim(), removed);
      expect(
        (await repo.listDeletedAccounts()).single.deletedAt,
        listed.deletedAt,
      );
    });

    test('restore within 24 hours brings everything back', () async {
      await removeKim();
      clock = clock.add(const Duration(hours: 23, minutes: 58));

      final restored = await repo.restoreAccount(accountId: kim);
      expect(restored.displayName, 'Kim');
      // Restoring again (a retry) has the same effect.
      expect(await repo.restoreAccount(accountId: kim), restored);

      final history = await repo.listTransactions(accountId: kim);
      expect(history.summary.balanceMinor, 200);
      expect(history.entries, hasLength(1));
      expect(history.undatedEntries, hasLength(1));
      expect(await repo.listDeletedAccounts(), isEmpty);
      expect(
        (await repo.listAccounts()).accounts.where((s) => s.account.id == kim),
        hasLength(1),
      );
      // The entry removed before is listed again, with its own time left.
      expect(
        (await repo.listDeletedTransactions()).single.item.entry.id,
        removedBefore.id,
      );
      // And now it can be restored on its own.
      expect(
        (await repo.restoreTransaction(entryId: removedBefore.id)).balanceMinor,
        250,
      );
    });

    test('after 24 hours the person and all entries are gone', () async {
      await removeKim();
      clock = clock.add(const Duration(hours: 24));

      expect(await repo.listDeletedAccounts(), isEmpty);
      await _expectCode(
        repo.restoreAccount(accountId: kim),
        LedgerErrorCode.invalidInput,
      );
      expect(store.loadEntries().where((e) => e.accountId == kim), isEmpty);
      expect(store.loadDeleted(), isEmpty);
      expect(store.loadDeletedAccounts(), isEmpty);
      // Other people keep their entries.
      expect(
        (await repo.listTransactions(accountId: 'acc-mom')).entries,
        isNotEmpty,
      );
    });

    test('a lost reply still removes, and the retry is the same', () async {
      repo.loseNextReply = true;
      await _expectCode(removeKim(), LedgerErrorCode.noReply);
      expect((await removeKim()).id, kim);
      expect(await repo.listDeletedAccounts(), hasLength(1));
    });

    test('unknown people fail; a removed one cannot change', () async {
      await _expectCode(
        repo.deleteAccount(accountId: 'no-such-person'),
        LedgerErrorCode.invalidInput,
      );
      await _expectCode(
        repo.restoreAccount(accountId: 'no-such-person'),
        LedgerErrorCode.invalidInput,
      );
      await removeKim();
      await _expectCode(
        repo.updateAccount(accountId: kim, displayName: 'K'),
        LedgerErrorCode.invalidInput,
      );
      // An entry removed before the person cannot come back alone (from an
      // old Undo or an old list). It stays in the bin, and comes back with
      // the person.
      await _expectCode(
        repo.restoreTransaction(entryId: removedBefore.id),
        LedgerErrorCode.invalidInput,
      );
      expect(store.loadDeleted().map((r) => r.entryId), [removedBefore.id]);
      expect(
        store.loadEntries().where((e) => e.id == removedBefore.id),
        isEmpty,
      );
      // An old add request with the same ID does not add a copy.
      await _expectCode(addKim(), LedgerErrorCode.invalidInput);
      expect(store.loadAccounts().where((a) => a.id == kim), isEmpty);
    });
  });

  group('entries', () {
    test('the plan example: 300, they send 400, you send 150', () async {
      final kim = await addKim();
      expect(
        (await record(kim, EntryKind.sent, 300, requestId: 'a')).balanceMinor,
        300,
      );
      expect(
        (await record(
          kim,
          EntryKind.received,
          400,
          requestId: 'b',
          occurredOn: null,
        )).balanceMinor,
        -100,
      );
      final last = await record(kim, EntryKind.sent, 150, requestId: 'c');
      expect(last.balanceMinor, 50);

      // Edit the 150 to 100, then send the same edit again.
      expect((await edit(last.entry, amount: 100)).balanceMinor, 0);
      expect((await edit(last.entry, amount: 100)).balanceMinor, 0);
      final history = await repo.listTransactions(accountId: kim);
      expect(history.summary.balanceMinor, 0);
      expect(
        history.entries.where((i) => i.entry.id == last.entry.id),
        hasLength(1),
      );
    });

    test('the same request ID saves the entry once', () async {
      final first = await record(
        'acc-sam',
        EntryKind.sent,
        4000,
        requestId: 'retry-me',
      );
      final again = await record(
        'acc-sam',
        EntryKind.sent,
        4000,
        requestId: 'retry-me',
      );
      expect(again.entry.id, first.entry.id);
      expect(again.balanceMinor, 4000);
      expect(
        store.loadEntries().where((e) => e.id == first.entry.id),
        hasLength(1),
      );
    });

    test('a lost reply still saves, and the retry counts it once', () async {
      repo.loseNextReply = true;
      await _expectCode(
        record('acc-sam', EntryKind.sent, 4000, requestId: 'lost'),
        LedgerErrorCode.noReply,
      );
      expect(repo.loseNextReply, isFalse);
      final retried = await record(
        'acc-sam',
        EntryKind.sent,
        4000,
        requestId: 'lost',
      );
      expect(retried.balanceMinor, 4000);
    });

    test('the server sets who, when, and the change', () async {
      final saved = await record(
        'acc-sam',
        EntryKind.received,
        30,
        requestId: 'r',
      );
      expect(saved.entry.recordedBy, ownerUserId);
      expect(saved.entry.recordedAt, clock);
      expect(saved.entry.balanceDeltaMinor, -30);
      expect(saved.entry.updatedAt, isNull);
    });

    test('an edit changes the row in place and keeps its ID', () async {
      final saved = await record(
        'acc-sam',
        EntryKind.sent,
        500,
        requestId: 'r',
        category: 'Bills',
      );
      clock = clock.add(const Duration(hours: 1));
      final edited = await edit(
        saved.entry,
        kind: EntryKind.received,
        amount: 200,
        occurredOn: '2026-10-01',
        category: 'Transport',
      );
      expect(edited.entry.id, saved.entry.id);
      expect(edited.entry.kind, EntryKind.received);
      expect(edited.entry.amountMinor, 200);
      expect(edited.entry.balanceDeltaMinor, -200);
      expect(edited.entry.occurredOn, '2026-10-01');
      expect(edited.entry.category, 'Transport');
      expect(edited.entry.recordedAt, saved.entry.recordedAt);
      expect(edited.entry.updatedAt, clock);
      expect(edited.entry.updatedBy, ownerUserId);
      expect(edited.balanceMinor, -200);
      expect(
        store.loadEntries().where((e) => e.id == saved.entry.id).single,
        edited.entry,
      );
    });

    test(
      'a Settle entry keeps its mark: saved, edited, removed, restored',
      () async {
        final plain = await record(
          'acc-sam',
          EntryKind.sent,
          100,
          requestId: 'p',
        );
        final saved = await repo.createTransaction(
          accountId: 'acc-sam',
          kind: EntryKind.received,
          amountMinor: 500,
          requestId: 'settle',
          occurredOn: '2026-11-20',
          settlement: true,
        );
        expect(saved.entry.settlement, isTrue);
        expect(plain.entry.settlement, isFalse);
        // Stored only when set, so older data reads the same.
        expect(plain.entry.toJson().containsKey('settlement'), isFalse);
        expect(saved.entry.toJson()['settlement'], isTrue);
        expect(
          store.loadEntries().where((e) => e.id == saved.entry.id).single,
          saved.entry,
        );

        final edited = await repo.updateTransaction(
          accountId: 'acc-sam',
          entryId: saved.entry.id,
          kind: EntryKind.received,
          amountMinor: 450,
          occurredOn: '2026-11-20',
        );
        expect(edited.entry.settlement, isTrue);

        await repo.deleteTransaction(
          accountId: 'acc-sam',
          entryId: saved.entry.id,
        );
        final restored = await repo.restoreTransaction(entryId: saved.entry.id);
        expect(restored.entry.settlement, isTrue);
      },
    );

    test('an edit can clear the date, the category, and the note', () async {
      final saved = await repo.createTransaction(
        accountId: 'acc-sam',
        kind: EntryKind.sent,
        amountMinor: 500,
        requestId: 'r',
        occurredOn: '2026-11-20',
        category: 'Bills',
        detail: 'Water',
      );
      final edited = await repo.updateTransaction(
        accountId: 'acc-sam',
        entryId: saved.entry.id,
        kind: EntryKind.sent,
        amountMinor: 500,
      );
      expect(edited.entry.occurredOn, isNull);
      expect(edited.entry.category, isNull);
      expect(edited.entry.detail, isNull);
    });

    test('bad input is refused with 400', () async {
      Future<void> bad(Future<Object?> f) =>
          _expectCode(f, LedgerErrorCode.invalidInput);

      await bad(record('acc-sam', EntryKind.sent, 0, requestId: 'a'));
      await bad(record('acc-sam', EntryKind.sent, -5, requestId: 'b'));
      await bad(
        record('acc-sam', EntryKind.sent, maxAmountMinor + 1, requestId: 'c'),
      );
      await bad(
        record(
          'acc-sam',
          EntryKind.sent,
          10,
          requestId: 'd',
          occurredOn: '2026-02-30',
        ),
      );
      await bad(
        record(
          'acc-sam',
          EntryKind.sent,
          10,
          requestId: 'e',
          occurredOn: '26/11/2026',
        ),
      );
      await bad(record('no-such', EntryKind.sent, 10, requestId: 'f'));
      await bad(record('acc-sam', EntryKind.sent, 10, requestId: ' '));
      await bad(
        record('acc-sam', EntryKind.sent, 10, requestId: 'g', category: 'Zoo'),
      );
      await bad(repo.listTransactions(accountId: 'acc-sam', month: '2026-13'));
      await bad(
        repo.updateTransaction(
          accountId: 'acc-sam',
          entryId: 'no-such-entry',
          kind: EntryKind.sent,
          amountMinor: 10,
        ),
      );
      // An entry of another person cannot be changed through this one.
      await bad(
        repo.updateTransaction(
          accountId: 'acc-sam',
          entryId: 'sample-1',
          kind: EntryKind.sent,
          amountMinor: 10,
        ),
      );
      final saved = await record('acc-sam', EntryKind.sent, 10, requestId: 'h');
      await bad(edit(saved.entry, amount: 0));
      // Nothing above was saved or changed.
      expect(
        (await repo.listTransactions(accountId: 'acc-sam'))
            .summary
            .balanceMinor,
        10,
      );
    });

    test('amounts are cents, up to 999,999,999,999.99', () async {
      final saved = await record(
        'acc-sam',
        EntryKind.sent,
        maxAmountMinor,
        requestId: 'max',
      );
      expect(saved.entry.amountMinor, 99999999999999);
    });

    test('a month limits dated entries and totals, not undated ones', () async {
      await record(
        'acc-sam',
        EntryKind.sent,
        1000,
        requestId: 'oct',
        occurredOn: '2026-10-15',
        category: 'Bills',
      );
      await record(
        'acc-sam',
        EntryKind.received,
        500,
        requestId: 'undated',
        occurredOn: null,
      );

      final october = await repo.listTransactions(
        accountId: 'acc-sam',
        month: '2026-10',
      );
      expect(october.entries.map((i) => i.entry.month).toSet(), {'2026-10'});
      expect(october.undatedEntries, hasLength(1));
      expect(october.months, ['2026-11', '2026-10']);
      expect(october.categoryTotals, [
        const CategoryTotal(
          group: CategoryGroup.named,
          name: 'Bills',
          sentMinor: 1000,
          receivedMinor: 0,
        ),
      ]);

      final all = await repo.listTransactions(accountId: 'acc-sam');
      expect(all.entries.map((i) => i.entry.occurredOn), [
        '2026-11-20',
        '2026-11-05',
        '2026-10-15',
      ]);
      // All months also count undated entries.
      expect(all.categoryTotals, [
        const CategoryTotal(
          group: CategoryGroup.named,
          name: 'Groceries',
          sentMinor: 7500000,
          receivedMinor: 0,
        ),
        const CategoryTotal(
          group: CategoryGroup.named,
          name: 'Pay back',
          sentMinor: 0,
          receivedMinor: 7500000,
        ),
        const CategoryTotal(
          group: CategoryGroup.named,
          name: 'Bills',
          sentMinor: 1000,
          receivedMinor: 0,
        ),
        const CategoryTotal(
          group: CategoryGroup.none,
          sentMinor: 0,
          receivedMinor: 500,
        ),
      ]);
    });
  });

  group('order of a day', () {
    late String kim;

    /// Adds an entry one minute after the last one.
    Future<LedgerEntry> add(String id, {String? day = '2026-11-20'}) async {
      clock = clock.add(const Duration(minutes: 1));
      return (await record(
        kim,
        EntryKind.sent,
        100,
        requestId: id,
        occurredOn: day,
      )).entry;
    }

    Future<List<LedgerEntry>> day([String? date = '2026-11-20']) async {
      final history = await repo.listTransactions(accountId: kim);
      return [
        for (final i in [...history.entries, ...history.undatedEntries])
          if (i.entry.occurredOn == date) i.entry,
      ];
    }

    Future<void> reorder(
      List<LedgerEntry> order, {
      String? date = '2026-11-20',
    }) => repo.reorderDay(
      accountId: kim,
      occurredOn: date,
      entryIds: [for (final e in order) e.id],
    );

    setUp(() async => kim = await addKim());

    test('new entries go on top; a saved order stays', () async {
      final a = await add('a');
      final b = await add('b');
      final c = await add('c');
      expect(await day(), [c, b, a]);

      await reorder([a, c, b]);
      expect((await day()).map((e) => e.id), [a.id, c.id, b.id]);
      expect((await day()).map((e) => e.position), [0, 1, 2]);

      final d = await add('d');
      expect((await day()).map((e) => e.id), [d.id, a.id, c.id, b.id]);
      // Moving is not an edit.
      expect((await day()).every((e) => e.updatedAt == null), isTrue);
    });

    test('a lost reply: the order is saved, and again is the same', () async {
      final a = await add('a');
      final b = await add('b');
      repo.loseNextReply = true;
      await _expectCode(reorder([a, b]), LedgerErrorCode.noReply);
      await reorder([a, b]);
      expect((await day()).map((e) => e.id), [a.id, b.id]);
    });

    test('refuses a list that is not exactly the day', () async {
      final a = await add('a');
      final b = await add('b');
      final other = await add('other', day: '2026-11-21');
      final sam = (await record(
        'acc-sam',
        EntryKind.sent,
        100,
        requestId: 'sam',
      )).entry;
      for (final ids in [
        [a.id],
        [a.id, b.id, other.id],
        [a.id, b.id, sam.id],
        [a.id, a.id, b.id],
        [a.id, b.id, 'missing'],
      ]) {
        await _expectCode(
          repo.reorderDay(
            accountId: kim,
            occurredOn: '2026-11-20',
            entryIds: ids,
          ),
          LedgerErrorCode.invalidInput,
        );
      }
      await _expectCode(
        repo.reorderDay(accountId: kim, occurredOn: '20 Nov', entryIds: []),
        LedgerErrorCode.invalidInput,
      );
      await _expectCode(
        repo.reorderDay(
          accountId: 'acc-none',
          occurredOn: '2026-11-20',
          entryIds: [a.id, b.id],
        ),
        LedgerErrorCode.invalidInput,
      );
      // Nothing moved.
      expect((await day()).map((e) => e.position), [null, null]);
    });

    test('a new date puts the entry on top of its new day', () async {
      final a = await add('a');
      final b = await add('b');
      final c = await add('c', day: '2026-11-21');
      await reorder([a, b]);
      await reorder([c], date: '2026-11-21');

      // Another change keeps the place.
      await edit((await day()).first, amount: 500);
      expect((await day()).map((e) => e.id), [a.id, b.id]);

      await edit((await day()).last, occurredOn: '2026-11-21');
      final moved = await day('2026-11-21');
      expect(moved.map((e) => e.id), [b.id, c.id]);
      expect(moved.first.position, isNull);
    });

    test('a restored entry goes on top of its day', () async {
      final a = await add('a');
      final b = await add('b');
      await reorder([a, b]);
      await repo.deleteTransaction(accountId: kim, entryId: a.id);
      await repo.restoreTransaction(entryId: a.id);
      expect((await day()).map((e) => e.id), [a.id, b.id]);
      expect((await day()).first.position, isNull);
      await reorder([b, a]);
      expect((await day()).map((e) => e.id), [b.id, a.id]);
    });

    test('undated entries are one group', () async {
      final a = await add('a', day: null);
      final b = await add('b', day: null);
      expect((await day(null)).map((e) => e.id), [b.id, a.id]);
      await reorder([a, b], date: null);
      expect((await day(null)).map((e) => e.id), [a.id, b.id]);
    });

    test('search uses the same order inside a day', () async {
      final a = await add('a');
      final b = await add('b');
      await reorder([a, b]);
      final hits = await repo.searchTransactions(EntrySearch(accountId: kim));
      expect(hits.hits.map((h) => h.item.entry.id), [a.id, b.id]);
    });
  });

  group('date range', () {
    late String kim;

    setUp(() async {
      kim = await addKim();
      for (final (id, kind, amount, date) in [
        ('a', EntryKind.sent, 100, '2026-10-31'),
        ('b', EntryKind.sent, 200, '2026-11-01'),
        ('c', EntryKind.received, 50, '2026-11-15'),
        ('d', EntryKind.sent, 400, '2026-11-16'),
        ('e', EntryKind.sent, 70, null),
      ]) {
        await record(kim, kind, amount, requestId: id, occurredOn: date);
      }
    });

    test('both days count; undated entries are still listed', () async {
      final history = await repo.listTransactions(
        accountId: kim,
        from: '2026-11-01',
        to: '2026-11-15',
      );
      expect(history.entries.map((i) => i.entry.occurredOn), [
        '2026-11-15',
        '2026-11-01',
      ]);
      expect(history.undatedEntries, hasLength(1));
      expect(history.categoryTotals, [
        const CategoryTotal(
          group: CategoryGroup.none,
          sentMinor: 200,
          receivedMinor: 50,
        ),
      ]);
      // The balance is always the whole balance.
      expect(history.summary.balanceMinor, 100 + 200 - 50 + 400 + 70);
      expect(history.months, ['2026-11', '2026-10']);
    });

    test('one day, and a range with nothing in it', () async {
      final oneDay = await repo.listTransactions(
        accountId: kim,
        from: '2026-10-31',
        to: '2026-10-31',
      );
      expect(oneDay.entries.map((i) => i.entry.amountMinor), [100]);

      final empty = await repo.listTransactions(
        accountId: kim,
        from: '2025-01-01',
        to: '2025-12-31',
      );
      expect(empty.entries, isEmpty);
      expect(empty.categoryTotals, isEmpty);
    });

    test('a bad range is refused with 400', () async {
      Future<void> expectInvalid({String? month, String? from, String? to}) =>
          expectLater(
            repo.listTransactions(
              accountId: kim,
              month: month,
              from: from,
              to: to,
            ),
            throwsA(
              isA<LedgerException>().having(
                (e) => e.code,
                'code',
                LedgerErrorCode.invalidInput,
              ),
            ),
          );

      await expectInvalid(from: '2026-11-01');
      await expectInvalid(to: '2026-11-01');
      await expectInvalid(from: '2026-11-15', to: '2026-11-01');
      await expectInvalid(from: '2026-02-30', to: '2026-03-01');
      await expectInvalid(from: '2026-11-1', to: '2026-11-15');
      await expectInvalid(
        month: '2026-11',
        from: '2026-11-01',
        to: '2026-11-15',
      );
    });
  });

  group('categories', () {
    test('one list, most recently used first', () async {
      expect(await categoryNames(), [
        'Pay back',
        'Groceries',
        'Bills',
        'Transport',
      ]);
    });

    test('adding or saving with a category moves it to the top', () async {
      clock = clock.add(const Duration(minutes: 1));
      final food = await repo.createCategory(name: '  Food ');
      expect(food.name, 'Food');
      expect(food.lastUsedAt, clock);
      expect((await categoryNames()).first, 'Food');

      clock = clock.add(const Duration(minutes: 1));
      await record(
        'acc-rina',
        EntryKind.sent,
        100,
        requestId: 'r',
        category: 'Transport',
      );
      expect((await categoryNames()).take(2), ['Transport', 'Food']);

      clock = clock.add(const Duration(minutes: 1));
      final saved = await record(
        'acc-mom',
        EntryKind.sent,
        100,
        requestId: 's',
      );
      clock = clock.add(const Duration(minutes: 1));
      await edit(saved.entry, category: 'Bills');
      expect((await categoryNames()).take(3), ['Bills', 'Transport', 'Food']);
    });

    test('names match without upper or lower case', () async {
      // Adding a name that exists returns it with the list's spelling.
      final again = await repo.createCategory(name: 'GROCERIES');
      expect(again.name, 'Groceries');
      expect(await categoryNames(), hasLength(4));
      expect((await categoryNames()).first, 'Groceries');

      // An entry stores the list's spelling.
      final saved = await record(
        'acc-sam',
        EntryKind.sent,
        100,
        requestId: 'r',
        category: 'pay BACK',
      );
      expect(saved.entry.category, 'Pay back');
    });

    test('a name is required and has a limit', () async {
      await _expectCode(
        repo.createCategory(name: '  '),
        LedgerErrorCode.invalidInput,
      );
      await _expectCode(
        repo.createCategory(name: 'x' * (maxCategoryLength + 1)),
        LedgerErrorCode.invalidInput,
      );
    });

    test('delete Food, then add "food" again', () async {
      await repo.createCategory(name: 'Food');
      final lunch = await record(
        'acc-rina',
        EntryKind.sent,
        300,
        requestId: 'r',
        category: 'Food',
      );

      await repo.deleteCategory(name: 'FOOD');
      expect(await categoryNames(), isNot(contains('Food')));
      var history = await repo.listTransactions(accountId: 'acc-rina');
      var item = history.entries.singleWhere(
        (i) => i.entry.id == lunch.entry.id,
      );
      // The entry keeps the name, but shows "Deleted category".
      expect(item.entry.category, 'Food');
      expect(item.categoryDeleted, isTrue);
      expect(item.categoryName, isNull);
      expect(
        history.categoryTotals.where((t) => t.group == CategoryGroup.deleted),
        [
          const CategoryTotal(
            group: CategoryGroup.deleted,
            sentMinor: 300,
            receivedMinor: 0,
          ),
        ],
      );
      // A new entry cannot use it any more.
      await _expectCode(
        record('acc-rina', EntryKind.sent, 1, requestId: 's', category: 'Food'),
        LedgerErrorCode.invalidInput,
      );
      // Deleting it again has the same effect.
      await repo.deleteCategory(name: 'Food');

      await repo.createCategory(name: 'food');
      history = await repo.listTransactions(accountId: 'acc-rina');
      item = history.entries.singleWhere((i) => i.entry.id == lunch.entry.id);
      expect(item.categoryDeleted, isFalse);
      expect(item.categoryName, 'food');
    });

    test('an edit may keep a deleted category, but not pick one', () async {
      final saved = await record(
        'acc-dad',
        EntryKind.sent,
        100,
        requestId: 'r',
        category: 'Bills',
      );
      await repo.deleteCategory(name: 'Bills');

      final kept = await edit(saved.entry, amount: 200, category: 'Bills');
      expect(kept.entry.category, 'Bills');
      expect(kept.entry.amountMinor, 200);
      // Keeping it does not bring it back to the list.
      expect(await categoryNames(), isNot(contains('Bills')));

      // sample-3 has Transport; it cannot switch to the deleted Bills.
      final other = store.loadEntries().singleWhere((e) => e.id == 'sample-3');
      await _expectCode(
        edit(other, category: 'Bills'),
        LedgerErrorCode.invalidInput,
      );
    });

    test(
      'rename: entries follow, also removed ones; the place stays',
      () async {
        final kept = await record(
          'acc-dad',
          EntryKind.sent,
          100,
          requestId: 'r',
          category: 'Bills',
        );
        final removed = await record(
          'acc-dad',
          EntryKind.sent,
          5,
          requestId: 's',
          category: 'Bills',
        );
        await repo.deleteTransaction(
          accountId: 'acc-dad',
          entryId: removed.entry.id,
        );
        final order = await categoryNames();

        final renamed = await repo.renameCategory(
          name: 'bills',
          newName: ' Utilities ',
        );
        expect(renamed.name, 'Utilities');
        // A rename is not a use, so the place in the list stays.
        expect(await categoryNames(), [
          for (final n in order) n == 'Bills' ? 'Utilities' : n,
        ]);

        final history = await repo.listTransactions(accountId: 'acc-dad');
        final item = history.entries.singleWhere(
          (i) => i.entry.id == kept.entry.id,
        );
        expect(item.entry.category, 'Utilities');
        expect(item.categoryName, 'Utilities');
        // Not an edit of the entry.
        expect(item.entry.updatedAt, isNull);
        expect(
          (await repo.listDeletedTransactions()).single.item.entry.category,
          'Utilities',
        );
        expect(
          store.loadEntries().where((e) => e.category == 'Bills'),
          isEmpty,
        );

        // Sending it again has the same effect.
        expect(
          await repo.renameCategory(name: 'Bills', newName: 'Utilities'),
          renamed,
        );
        // Only the case can change, too.
        await repo.renameCategory(name: 'Utilities', newName: 'utilities');
        expect(
          (await repo.listTransactions(accountId: 'acc-dad')).entries
              .singleWhere((i) => i.entry.id == kept.entry.id)
              .categoryName,
          'utilities',
        );
      },
    );

    test('rename: a taken name, an unknown one, and bad names fail', () async {
      for (final (name, newName) in [
        ('Bills', 'groceries'),
        ('No such category', 'Food'),
        ('Bills', '   '),
        ('Bills', 'x' * 51),
      ]) {
        await _expectCode(
          repo.renameCategory(name: name, newName: newName),
          LedgerErrorCode.invalidInput,
        );
      }
      expect(await categoryNames(), containsAll(['Bills', 'Groceries']));
    });

    test('rename to a deleted name shows its entries again', () async {
      final old = await record(
        'acc-rina',
        EntryKind.sent,
        10,
        requestId: 'r',
        category: 'Groceries',
      );
      await repo.deleteCategory(name: 'Groceries');
      await repo.renameCategory(name: 'Bills', newName: 'Groceries');
      final item = (await repo.listTransactions(accountId: 'acc-rina')).entries
          .singleWhere((i) => i.entry.id == old.entry.id);
      expect(item.categoryDeleted, isFalse);
      expect(item.categoryName, 'Groceries');
    });

    test('a lost reply on rename: the retry finds it done', () async {
      repo.loseNextReply = true;
      await _expectCode(
        repo.renameCategory(name: 'Bills', newName: 'Utilities'),
        LedgerErrorCode.noReply,
      );
      final again = await repo.renameCategory(
        name: 'Bills',
        newName: 'Utilities',
      );
      expect(again.name, 'Utilities');
      expect(await categoryNames(), isNot(contains('Bills')));
    });

    test('a lost reply on add still adds it once', () async {
      repo.loseNextReply = true;
      await _expectCode(
        repo.createCategory(name: 'Food'),
        LedgerErrorCode.noReply,
      );
      await repo.createCategory(name: 'Food');
      expect((await categoryNames()).where((n) => n == 'Food'), hasLength(1));
    });
  });

  group('recently deleted', () {
    late String kim;
    late LedgerEntry gift;

    setUp(() async {
      kim = await addKim();
      await record(kim, EntryKind.sent, 300, requestId: 'a');
      gift = (await record(
        kim,
        EntryKind.sent,
        150,
        requestId: 'b',
        category: 'Bills',
      )).entry;
    });

    Future<SavedEntry> remove() =>
        repo.deleteTransaction(accountId: kim, entryId: gift.id);

    test('removing takes the entry out of history and the balance', () async {
      final removed = await remove();
      expect(removed.entry, gift);
      expect(removed.balanceMinor, 300);

      final history = await repo.listTransactions(accountId: kim);
      expect(history.summary.balanceMinor, 300);
      expect(history.entries.map((i) => i.entry.id), isNot(contains(gift.id)));

      final deleted = (await repo.listDeletedTransactions()).single;
      expect(deleted.item.entry, gift);
      expect(deleted.item.categoryName, 'Bills');
      expect(deleted.accountName, 'Kim');
      expect(deleted.deletedAt, clock);
      expect(deleted.expiresAt, clock.add(const Duration(hours: 24)));

      // Removing it again (a retry) has the same effect.
      clock = clock.add(const Duration(minutes: 5));
      expect((await remove()).balanceMinor, 300);
      expect(
        (await repo.listDeletedTransactions()).single.deletedAt,
        clock.subtract(const Duration(minutes: 5)),
      );
    });

    test('restore within 24 hours puts it back once', () async {
      await remove();
      clock = clock.add(const Duration(hours: 23, minutes: 59));

      final restored = await repo.restoreTransaction(entryId: gift.id);
      expect(restored.entry, gift);
      expect(restored.balanceMinor, 450);
      // Restoring it again (a retry) has the same effect.
      expect(
        (await repo.restoreTransaction(entryId: gift.id)).balanceMinor,
        450,
      );

      final history = await repo.listTransactions(accountId: kim);
      expect(history.summary.balanceMinor, 450);
      expect(history.entries.where((i) => i.entry.id == gift.id), hasLength(1));
      expect(await repo.listDeletedTransactions(), isEmpty);
    });

    test('after 24 hours it is deleted for good', () async {
      await remove();
      clock = clock.add(const Duration(hours: 24));

      expect(await repo.listDeletedTransactions(), isEmpty);
      expect(store.loadDeleted(), isEmpty);
      await _expectCode(
        repo.restoreTransaction(entryId: gift.id),
        LedgerErrorCode.invalidInput,
      );
      final history = await repo.listTransactions(accountId: kim);
      expect(history.summary.balanceMinor, 300);
    });

    test('a removed entry cannot be edited, and unknown ones fail', () async {
      await remove();
      await _expectCode(edit(gift, amount: 1), LedgerErrorCode.invalidInput);
      await _expectCode(
        repo.deleteTransaction(accountId: kim, entryId: 'no-such-entry'),
        LedgerErrorCode.invalidInput,
      );
    });

    test('a lost reply still removes, and the retry is the same', () async {
      repo.loseNextReply = true;
      await _expectCode(remove(), LedgerErrorCode.noReply);
      expect((await remove()).balanceMinor, 300);
      expect(await repo.listDeletedTransactions(), hasLength(1));
    });
  });

  group('search', () {
    Future<List<String>> found(EntrySearch search) async => [
      for (final hit in (await repo.searchTransactions(search)).hits)
        hit.item.entry.id,
    ];

    test('no filter: every entry, newest date first, with totals', () async {
      final result = await repo.searchTransactions(const EntrySearch());
      expect(
        [for (final h in result.hits) h.item.entry.id],
        [
          'sample-7',
          'sample-5',
          'sample-2',
          'sample-4',
          'sample-6',
          'sample-1',
          'sample-3',
        ],
      );
      expect(result.hits.first.accountName, 'Sam');
      expect(result.sentMinor, 92500000);
      expect(result.receivedMinor, 47500000);
    });

    test('words match the note, category, name, and amount', () async {
      expect(await found(const EntrySearch(text: 'PAY')), [
        'sample-7',
        'sample-5',
        'sample-2',
      ]);
      // Every word must match: Mom's entry with Bills.
      expect(await found(const EntrySearch(text: 'mom bills')), ['sample-1']);
      expect(await found(const EntrySearch(text: 'electric')), ['sample-1']);
      // 75,000 has the digits 75; "75.000" is the same digits.
      expect(await found(const EntrySearch(text: '75')), [
        'sample-7',
        'sample-6',
      ]);
      expect(await found(const EntrySearch(text: '75.000')), [
        'sample-7',
        'sample-6',
      ]);
      expect(await found(const EntrySearch(text: 'nothing like this')), []);
    });

    test('filters: person, direction, category, date range', () async {
      expect(await found(const EntrySearch(accountId: 'acc-rina')), [
        'sample-5',
        'sample-4',
      ]);
      expect(await found(const EntrySearch(kind: EntryKind.received)), [
        'sample-7',
        'sample-2',
        'sample-4',
      ]);
      expect(
        await found(EntrySearch(category: CategoryFilter.named('groceries'))),
        ['sample-4', 'sample-6'],
      );
      expect(
        await found(const EntrySearch(from: '2026-11-01', to: '2026-11-10')),
        ['sample-4', 'sample-6', 'sample-1'],
      );
      expect(
        await found(
          const EntrySearch(
            text: 'pay',
            kind: EntryKind.sent,
            accountId: 'acc-rina',
          ),
        ),
        ['sample-5'],
      );
    });

    test('no category, a deleted one, and undated entries', () async {
      final kim = await addKim();
      final plain = await record(
        kim,
        EntryKind.sent,
        100,
        requestId: 'plain',
        occurredOn: null,
      );
      expect(await found(const EntrySearch(category: CategoryFilter.none())), [
        plain.entry.id,
      ]);
      // Undated entries come last, and a date range leaves them out.
      expect((await found(const EntrySearch())).last, plain.entry.id);
      expect(
        await found(const EntrySearch(from: '2026-01-01', to: '2026-12-31')),
        isNot(contains(plain.entry.id)),
      );

      await repo.deleteCategory(name: 'Bills');
      expect(
        await found(const EntrySearch(category: CategoryFilter.deleted())),
        ['sample-1'],
      );
      // The stored name is still found.
      expect(await found(const EntrySearch(text: 'bills')), ['sample-1']);
    });

    test('a removed person\'s entries are hidden', () async {
      await repo.deleteAccount(accountId: 'acc-sam');
      final ids = await found(const EntrySearch());
      expect(ids, isNot(contains('sample-6')));
      expect(ids, hasLength(5));
      await _expectCode(
        repo.searchTransactions(const EntrySearch(accountId: 'acc-sam')),
        LedgerErrorCode.invalidInput,
      );
    });

    test('bad input is refused with 400', () async {
      await _expectCode(
        repo.searchTransactions(const EntrySearch(from: '2026-11-01')),
        LedgerErrorCode.invalidInput,
      );
      await _expectCode(
        repo.searchTransactions(
          const EntrySearch(from: '2026-11-30', to: '2026-11-01'),
        ),
        LedgerErrorCode.invalidInput,
      );
      await _expectCode(
        repo.searchTransactions(EntrySearch(text: 'x' * 501)),
        LedgerErrorCode.invalidInput,
      );
    });
  });

  group('reports', () {
    test('everyone: totals, months, people, and the balance', () async {
      final report = await repo.getReport(from: '2026-10-01', to: '2026-11-30');
      expect(report.sentMinor, 92500000);
      expect(report.receivedMinor, 47500000);
      expect(report.undatedCount, 0);
      expect(report.months, const [
        MonthTotal(month: '2026-10', sentMinor: 25000000, receivedMinor: 0),
        MonthTotal(
          month: '2026-11',
          sentMinor: 67500000,
          receivedMinor: 47500000,
        ),
      ]);
      expect(
        [
          for (final p in report.people)
            (p.account.displayName, p.sentMinor, p.receivedMinor),
        ],
        [
          ('Mom', 50000000, 10000000),
          ('Rina', 10000000, 30000000),
          ('Dad', 25000000, 0),
          ('Sam', 7500000, 7500000),
        ],
      );
      expect(report.categories.first.name, 'Bills');
      expect(report.startBalanceMinor, 0);
      expect(report.balance, const [
        BalancePoint(date: '2026-10-20', balanceMinor: 25000000),
        BalancePoint(date: '2026-11-03', balanceMinor: 75000000),
        BalancePoint(date: '2026-11-05', balanceMinor: 82500000),
        BalancePoint(date: '2026-11-10', balanceMinor: 52500000),
        BalancePoint(date: '2026-11-15', balanceMinor: 42500000),
        BalancePoint(date: '2026-11-18', balanceMinor: 52500000),
        // The sum of every balance on the main screen.
        BalancePoint(date: '2026-11-20', balanceMinor: 45000000),
      ]);
    });

    test('one person: earlier entries make the start balance', () async {
      final report = await repo.getReport(
        accountId: 'acc-rina',
        from: '2026-11-15',
        to: '2026-11-30',
      );
      expect(report.accountId, 'acc-rina');
      expect(report.people, isEmpty);
      expect(report.sentMinor, 10000000);
      expect(report.receivedMinor, 0);
      expect(report.startBalanceMinor, -30000000);
      expect(report.balance, const [
        BalancePoint(date: '2026-11-18', balanceMinor: -20000000),
      ]);
      expect(report.months, const [
        MonthTotal(month: '2026-11', sentMinor: 10000000, receivedMinor: 0),
      ]);
    });

    test('every month of the period shows, also empty ones', () async {
      final report = await repo.getReport(from: '2026-08-15', to: '2026-11-30');
      expect(report.months.map((m) => m.month), [
        '2026-08',
        '2026-09',
        '2026-10',
        '2026-11',
      ]);
      expect(report.months.first.sentMinor, 0);

      // All time: from the first to the last month with an entry.
      final kim = await addKim();
      await record(
        kim,
        EntryKind.sent,
        100,
        requestId: 'old',
        occurredOn: '2026-07-31',
      );
      final all = await repo.getReport();
      expect(all.months.map((m) => m.month), [
        '2026-07',
        '2026-08',
        '2026-09',
        '2026-10',
        '2026-11',
      ]);
    });

    test('undated entries count only for all time', () async {
      final kim = await addKim();
      await record(kim, EntryKind.sent, 1000, requestId: 'u', occurredOn: null);
      await record(kim, EntryKind.received, 300, requestId: 'd');

      final all = await repo.getReport(accountId: kim);
      expect(all.undatedCount, 1);
      expect(all.sentMinor, 1000);
      expect(all.receivedMinor, 300);
      expect(all.months.single.sentMinor, 0);
      expect(all.startBalanceMinor, 1000);
      expect(all.balance, const [
        BalancePoint(date: '2026-11-20', balanceMinor: 700),
      ]);

      final november = await repo.getReport(
        accountId: kim,
        from: '2026-11-01',
        to: '2026-11-30',
      );
      expect(november.undatedCount, 1);
      expect(november.sentMinor, 0);
      expect(november.receivedMinor, 300);
      // The balance still starts from the undated entry.
      expect(november.startBalanceMinor, 1000);
    });

    test('removed people do not count; bad input is refused', () async {
      await repo.deleteAccount(accountId: 'acc-dad');
      final report = await repo.getReport();
      expect(report.sentMinor, 67500000);
      expect(
        report.people.map((p) => p.account.displayName),
        isNot(contains('Dad')),
      );
      await _expectCode(
        repo.getReport(accountId: 'acc-dad'),
        LedgerErrorCode.invalidInput,
      );
      await _expectCode(
        repo.getReport(from: '2026-11-01'),
        LedgerErrorCode.invalidInput,
      );
      await _expectCode(
        repo.getReport(from: '2026-11-31', to: '2026-12-01'),
        LedgerErrorCode.invalidInput,
      );
    });
  });

  group('storage', () {
    for (final mode in [FullMode.throws, FullMode.refuses]) {
      test('full (${mode.name}): the write fails clearly, '
          'nothing half-saved shows', () async {
        final full = FullStoragePrefs(prefs);
        final here = newRepo(LocalStore(full));
        final before = (await here.listAccounts()).accounts;

        full.mode = mode;
        await _expectCode(
          here.createTransaction(
            accountId: 'acc-sam',
            kind: EntryKind.sent,
            amountMinor: 500,
            requestId: 'full',
          ),
          LedgerErrorCode.storageFull,
        );
        await _expectCode(
          here.createAccount(displayName: 'Kim', requestId: 'kim'),
          LedgerErrorCode.storageFull,
        );
        // The failed values are not shown, also before the next reload.
        expect(LocalStore(full).loadAccounts(), hasLength(before.length));

        // Space again: the same request saves once.
        full.mode = FullMode.off;
        await here.createTransaction(
          accountId: 'acc-sam',
          kind: EntryKind.sent,
          amountMinor: 500,
          requestId: 'full',
        );
        await here.createTransaction(
          accountId: 'acc-sam',
          kind: EntryKind.sent,
          amountMinor: 500,
          requestId: 'full',
        );
        final sam = (await here.listAccounts()).accounts.singleWhere(
          (s) => s.account.id == 'acc-sam',
        );
        expect(sam.balanceMinor, 500);
      });
    }

    test('start empty: no people, entries, categories, or bin', () async {
      await repo.deleteTransaction(accountId: 'acc-mom', entryId: 'sample-1');
      await repo.deleteAccount(accountId: 'acc-dad');
      await store.clearData();
      expect((await repo.listAccounts()).accounts, isEmpty);
      expect(await repo.listCategories(), isEmpty);
      expect(await repo.listDeletedTransactions(), isEmpty);
      expect(await repo.listDeletedAccounts(), isEmpty);
      expect(store.loadEntries(), isEmpty);

      // Still empty after a restart (not the sample data), and usable.
      final saved = {for (final key in prefs.getKeys()) key: prefs.get(key)!};
      SharedPreferences.setMockInitialValues(saved);
      final reopened = newRepo(await LocalStore.open());
      expect((await reopened.listAccounts()).accounts, isEmpty);
      final kim = await reopened.createAccount(
        displayName: 'Kim',
        requestId: 'k',
      );
      expect((await reopened.listAccounts()).accounts.single.account, kim);

      // Reset brings the sample data back.
      await store.resetData();
      expect((await repo.listAccounts()).accounts, hasLength(4));
    });
  });

  group('saved data', () {
    test('data is still there after the app is reopened', () async {
      final kim = await addKim();
      await record(kim, EntryKind.sent, 300, requestId: 'keep');
      await repo.createCategory(name: 'Food');

      // A new SharedPreferences instance with the saved values, like a
      // restart.
      final saved = {for (final key in prefs.getKeys()) key: prefs.get(key)!};
      SharedPreferences.setMockInitialValues(saved);
      final reopened = newRepo(await LocalStore.open());

      final history = await reopened.listTransactions(accountId: kim);
      expect(history.summary.account.displayName, 'Kim');
      expect(history.summary.balanceMinor, 300);
      expect((await reopened.listCategories()).first.name, 'Food');
    });

    test(
      'another browser tab: its changes are seen, not written over',
      () async {
        final kim = await addKim();
        // A second tab: its own copy of the same saved data.
        final saved = {for (final key in prefs.getKeys()) key: prefs.get(key)!};
        SharedPreferences.setMockInitialValues(saved);
        final other = newRepo(await LocalStore.open());

        // The other tab removes Kim and adds Lee.
        await other.deleteAccount(accountId: kim);
        await other.createAccount(displayName: 'Lee', requestId: 'req-lee');

        // This tab sees it: Kim cannot get entries, Lee is listed.
        await _expectCode(
          record(kim, EntryKind.sent, 1, requestId: 'late'),
          LedgerErrorCode.invalidInput,
        );
        final names = [
          for (final s in (await repo.listAccounts()).accounts)
            s.account.displayName,
        ];
        expect(names, contains('Lee'));
        expect(names, isNot(contains('Kim')));

        // A write here keeps the other tab's changes.
        await record('acc-mom', EntryKind.sent, 5, requestId: 'here');
        final otherNames = [
          for (final s in (await other.listAccounts()).accounts)
            s.account.displayName,
        ];
        expect(otherNames, contains('Lee'));
        expect(
          (await other.listDeletedAccounts()).single.summary.account.id,
          kim,
        );
      },
    );

    test('reset puts the sample data back', () async {
      await addKim();
      await repo.createCategory(name: 'Food');
      await repo.deleteTransaction(accountId: 'acc-sam', entryId: 'sample-6');
      await repo.deleteAccount(accountId: 'acc-dad');
      await store.resetData();
      expect(await repo.listDeletedTransactions(), isEmpty);
      expect(await repo.listDeletedAccounts(), isEmpty);
      expect((await repo.listAccounts()).accounts, hasLength(4));
      expect(await categoryNames(), hasLength(4));
    });

    test('old test data is replaced by the sample data, once', () async {
      // As saved by the app before: other kinds and a Personal account.
      SharedPreferences.setMockInitialValues({
        'local.accounts': jsonEncode([
          {'id': 'personal', 'display_name': 'Personal', 'kind': 'personal'},
        ]),
        'local.transactions': jsonEncode([
          {'id': 'old', 'kind': 'personal_expense'},
        ]),
        'local.deleted': jsonEncode([
          {'entry_id': 'gone', 'rows': []},
        ]),
        'local.amount_unit': 'cent',
        'local.session_user_id': ownerUserId,
      });
      final opened = await LocalStore.open();
      expect(opened.loadSessionUserId(), ownerUserId);
      expect(opened.loadAccounts().map((a) => a.displayName), [
        'Mom',
        'Dad',
        'Rina',
        'Sam',
      ]);
      expect(opened.loadDeleted(), isEmpty);

      // New data is kept when the app opens again.
      final again = newRepo(opened);
      final kim = (await again.createAccount(
        displayName: 'Kim',
        requestId: 'k',
      )).id;
      final reopened = await LocalStore.open();
      expect(reopened.loadAccounts().map((a) => a.id), contains(kim));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('local.amount_unit'), isFalse);
    });

    test('data from a newer version is kept, not replaced', () async {
      // An old build (for example one the browser kept in its cache) opens
      // data saved by a newer one. It must not wipe the user's records.
      final kim = await addKim();
      final saved = {for (final key in prefs.getKeys()) key: prefs.get(key)!}
        ..['local.schema'] = '3';
      SharedPreferences.setMockInitialValues(saved);
      final opened = await LocalStore.open();
      expect(opened.loadAccounts().map((a) => a.id), contains(kim));
      final again = await SharedPreferences.getInstance();
      expect(again.getString('local.schema'), '3');
    });
  });
}

Future<void> _expectCode(Future<Object?> future, LedgerErrorCode code) =>
    expectLater(
      future,
      throwsA(isA<LedgerException>().having((e) => e.code, 'code', code)),
    );
