import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/models/category.dart';
import 'package:my_expenses/models/entry_kind.dart';
import 'package:my_expenses/models/ledger_entry.dart';
import 'package:my_expenses/models/tracked_account.dart';
import 'package:my_expenses/repositories/ledger_repository.dart';
import 'package:my_expenses/repositories/local/local_ledger_repository.dart';
import 'package:my_expenses/repositories/local/local_store.dart';
import 'package:my_expenses/repositories/local/sample_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  });
}

Future<void> _expectCode(Future<Object?> future, LedgerErrorCode code) =>
    expectLater(
      future,
      throwsA(isA<LedgerException>().having((e) => e.code, 'code', code)),
    );
