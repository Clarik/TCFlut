import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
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
    prefs = await SharedPreferences.getInstance();
    store = LocalStore(prefs);
    repo = newRepo(store);
    userId = ownerUserId;
  });

  Future<String> addTravelGroup([String requestId = 'req-travel']) async =>
      (await repo.createAccount(
        displayName: 'Travel group',
        requestId: requestId,
      )).id;

  Future<SavedEntry> record(
    String accountId,
    EntryKind kind,
    int amount, {
    required String requestId,
    String? occurredOn = '2026-11-20',
  }) => repo.createTransaction(
    accountId: accountId,
    kind: kind,
    amountMinor: amount,
    requestId: requestId,
    occurredOn: occurredOn,
  );

  group('access', () {
    test('no session: every action says not signed in', () async {
      userId = null;
      await _expectCode(repo.listAccounts(), LedgerErrorCode.notSignedIn);
      await _expectCode(
        repo.createAccount(displayName: 'X', requestId: 'r'),
        LedgerErrorCode.notSignedIn,
      );
      await _expectCode(
        repo.listTransactions(accountId: 'acc-sam'),
        LedgerErrorCode.notSignedIn,
      );
      await _expectCode(
        record('acc-sam', EntryKind.paidForParty, 10, requestId: 'r'),
        LedgerErrorCode.notSignedIn,
      );
      await _expectCode(
        repo.voidTransaction(
          accountId: 'acc-sam',
          entryId: 'sample-1',
          requestId: 'r',
        ),
        LedgerErrorCode.notSignedIn,
      );
      await _expectCode(
        repo.deleteTransaction(accountId: 'acc-sam', entryId: 'sample-1'),
        LedgerErrorCode.notSignedIn,
      );
      await _expectCode(
        repo.listDeletedTransactions(),
        LedgerErrorCode.notSignedIn,
      );
      await _expectCode(
        repo.restoreTransaction(entryId: 'sample-1'),
        LedgerErrorCode.notSignedIn,
      );
    });

    test('a login with no access entry is denied', () async {
      userId = noAccessUserId;
      await _expectCode(repo.listAccounts(), LedgerErrorCode.forbidden);
      await _expectCode(
        repo.listTransactions(accountId: 'acc-sam'),
        LedgerErrorCode.forbidden,
      );
    });

    test('the owner sees Personal first and every tracked account', () async {
      final list = await repo.listAccounts();
      expect(list.role, ViewerRole.owner);
      expect(list.accounts.map((s) => s.account.id), [
        'personal',
        'acc-book-club',
        'acc-sam',
      ]);
      expect(list.recentEntries, isNotEmpty);
    });

    test('a member sees only their account and the owner name', () async {
      userId = memberUserId;
      final list = await repo.listAccounts();
      expect(list.role, ViewerRole.member);
      expect(list.ownerName, 'Rik');
      expect(list.accounts.map((s) => s.account.id), ['acc-sam']);
      expect(list.accounts.single.balanceMinor, 50000);
      expect(list.recentEntries.map((i) => i.entry.accountId).toSet(), {
        'acc-sam',
      });
    });

    test('a member gets 403 and no records for other accounts', () async {
      userId = memberUserId;
      for (final id in ['acc-book-club', 'personal', 'no-such-account']) {
        await _expectCode(
          repo.listTransactions(accountId: id),
          LedgerErrorCode.forbidden,
        );
        await _expectCode(
          record(id, EntryKind.spentFromAdvance, 10, requestId: 'r-$id'),
          LedgerErrorCode.forbidden,
        );
      }
    });

    test('a member can add spending from an advance, nothing else', () async {
      userId = memberUserId;
      final saved = await record(
        'acc-sam',
        EntryKind.spentFromAdvance,
        7000,
        requestId: 'member-spend',
      );
      expect(saved.entry.recordedBy, memberUserId);
      expect(saved.balanceMinor, 50000);

      await _expectCode(
        record(
          'acc-sam',
          EntryKind.repaymentReceived,
          100,
          requestId: 'member-repay',
        ),
        LedgerErrorCode.forbidden,
      );
      await _expectCode(
        repo.createAccount(displayName: 'Mine', requestId: 'member-acc'),
        LedgerErrorCode.forbidden,
      );
      await _expectCode(
        repo.voidTransaction(
          accountId: 'acc-sam',
          entryId: 'sample-2',
          requestId: 'mv',
        ),
        LedgerErrorCode.forbidden,
      );

      final history = await repo.listTransactions(accountId: 'acc-sam');
      expect(history.summary.spendingMinor, 12000 + 7000);
    });
  });

  group('accounts', () {
    test('the owner adds Travel group with its own empty history', () async {
      final id = await addTravelGroup();
      final list = await repo.listAccounts();
      final travel = list.accounts.singleWhere((s) => s.account.id == id);
      expect(travel.account.displayName, 'Travel group');
      expect(travel.account.kind, AccountKind.party);
      expect(travel.balanceMinor, 0);
      final history = await repo.listTransactions(accountId: id);
      expect(history.entries, isEmpty);
      expect(history.undatedEntries, isEmpty);
    });

    test('the same request ID adds the account once', () async {
      final first = await addTravelGroup('same');
      final second = await addTravelGroup('same');
      expect(second, first);
      final names = (await repo.listAccounts()).accounts.where(
        (s) => s.account.displayName == 'Travel group',
      );
      expect(names, hasLength(1));
    });

    test('a name is required', () async {
      await _expectCode(
        repo.createAccount(displayName: '  ', requestId: 'r'),
        LedgerErrorCode.invalidInput,
      );
      await _expectCode(
        repo.createAccount(displayName: 'Travel group', requestId: ' '),
        LedgerErrorCode.invalidInput,
      );
    });
  });

  group('transactions', () {
    test('the plan example: 300, paid back 400, 150, void twice', () async {
      final travel = await addTravelGroup();

      var saved = await record(
        travel,
        EntryKind.paidForParty,
        300,
        requestId: 'e-300',
      );
      expect(saved.balanceMinor, 300);

      saved = await record(
        travel,
        EntryKind.repaymentReceived,
        400,
        requestId: 'e-400',
        occurredOn: null,
      );
      expect(saved.balanceMinor, -100);
      var history = await repo.listTransactions(accountId: travel);
      expect(
        history.undatedEntries.single.entry.kind,
        EntryKind.repaymentReceived,
      );
      expect(history.undatedEntries.single.entry.occurredOn, isNull);

      final expense = await record(
        travel,
        EntryKind.paidForParty,
        150,
        requestId: 'e-150',
      );
      expect(expense.balanceMinor, 50);

      final firstVoid = await repo.voidTransaction(
        accountId: travel,
        entryId: expense.entry.id,
        requestId: 'v-1',
      );
      expect(firstVoid.balanceMinor, -100);
      final secondVoid = await repo.voidTransaction(
        accountId: travel,
        entryId: expense.entry.id,
        requestId: 'v-2',
      );
      expect(secondVoid.balanceMinor, -100);
      expect(secondVoid.entry.id, firstVoid.entry.id);

      history = await repo.listTransactions(accountId: travel);
      expect(history.summary.balanceMinor, -100);
      expect(history.summary.spendingMinor, 300);
      final voided = history.entries.singleWhere(
        (i) => i.entry.id == expense.entry.id,
      );
      expect(voided.voided, isTrue);
      expect(
        history.entries.where((i) => i.entry.kind == EntryKind.voidEntry),
        isEmpty,
      );
      expect(
        store.loadEntries().where((e) => e.kind == EntryKind.voidEntry),
        hasLength(1),
      );
    });

    test('the same request ID saves the entry once', () async {
      final first = await record(
        'acc-sam',
        EntryKind.paidForParty,
        4000,
        requestId: 'retry-me',
      );
      final again = await record(
        'acc-sam',
        EntryKind.paidForParty,
        4000,
        requestId: 'retry-me',
      );
      expect(again.entry.id, first.entry.id);
      expect(again.balanceMinor, 54000);
      expect(
        store.loadEntries().where((e) => e.id == first.entry.id),
        hasLength(1),
      );
    });

    test('a lost reply still saves, and the retry counts it once', () async {
      repo.loseNextReply = true;
      await _expectCode(
        record('acc-sam', EntryKind.paidForParty, 4000, requestId: 'lost'),
        LedgerErrorCode.noReply,
      );
      expect(repo.loseNextReply, isFalse);

      final retried = await record(
        'acc-sam',
        EntryKind.paidForParty,
        4000,
        requestId: 'lost',
      );
      expect(retried.balanceMinor, 54000);
    });

    test('the server sets recorded_by, recorded_at, and the change', () async {
      final saved = await record(
        'acc-sam',
        EntryKind.partyPaidForMe,
        30,
        requestId: 'r',
      );
      expect(saved.entry.recordedBy, ownerUserId);
      expect(saved.entry.recordedAt, DateTime.utc(2026, 11, 26, 9));
      expect(saved.entry.balanceDeltaMinor, -30);
    });

    test('bad input is refused with 400', () async {
      Future<void> bad(Future<Object?> f) =>
          _expectCode(f, LedgerErrorCode.invalidInput);

      await bad(record('acc-sam', EntryKind.paidForParty, 0, requestId: 'a'));
      await bad(record('acc-sam', EntryKind.paidForParty, -5, requestId: 'b'));
      await bad(
        record(
          'acc-sam',
          EntryKind.paidForParty,
          10,
          requestId: 'c',
          occurredOn: '2026-02-30',
        ),
      );
      await bad(
        record(
          'acc-sam',
          EntryKind.paidForParty,
          10,
          requestId: 'd',
          occurredOn: '26/11/2026',
        ),
      );
      await bad(
        record('acc-sam', EntryKind.personalExpense, 10, requestId: 'e'),
      );
      await bad(record('personal', EntryKind.paidForParty, 10, requestId: 'f'));
      await bad(
        record('acc-sam', EntryKind.openingBalance, 10, requestId: 'g'),
      );
      await bad(record('acc-sam', EntryKind.voidEntry, 10, requestId: 'h'));
      await bad(record('no-such', EntryKind.paidForParty, 10, requestId: 'i'));
      await bad(repo.listTransactions(accountId: 'acc-sam', month: '2026-13'));
      await bad(
        repo.voidTransaction(
          accountId: 'acc-sam',
          entryId: 'no-such-entry',
          requestId: 'j',
        ),
      );
      // An entry of another account cannot be voided through this one.
      await bad(
        repo.voidTransaction(
          accountId: 'acc-sam',
          entryId: 'sample-3',
          requestId: 'k',
        ),
      );
    });

    test('a month filter limits dated entries, not undated ones', () async {
      await record(
        'acc-sam',
        EntryKind.paidForParty,
        1000,
        requestId: 'oct',
        occurredOn: '2026-10-15',
      );
      await record(
        'acc-sam',
        EntryKind.repaymentReceived,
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
      expect(october.monthlySpendingMinor, {'2026-11': 12000, '2026-10': 1000});

      final all = await repo.listTransactions(accountId: 'acc-sam');
      expect(all.entries.map((i) => i.entry.occurredOn), [
        '2026-11-05',
        '2026-11-02',
        '2026-10-15',
      ]);
    });

    test('Personal shows own spending, including bills others paid', () async {
      await record(
        'personal',
        EntryKind.personalExpense,
        1500,
        requestId: 'p',
        occurredOn: null,
      );
      await record(
        'acc-book-club',
        EntryKind.partyPaidForMe,
        2500,
        requestId: 'bc',
      );

      final personal = await repo.listTransactions(accountId: 'personal');
      expect(personal.summary.balanceMinor, 0);
      expect(personal.summary.spendingMinor, 4500 + 1500 + 2500);
      expect(personal.undatedSpendingMinor, 1500);
      expect(personal.entries.map((i) => i.entry.accountId).toSet(), {
        'personal',
        'acc-book-club',
      });

      final club = await repo.listTransactions(accountId: 'acc-book-club');
      expect(club.summary.balanceMinor, 8000 - 2500);
    });
  });

  group('recently deleted', () {
    late String travel;
    late LedgerEntry expense;

    setUp(() async {
      travel = await addTravelGroup();
      await record(travel, EntryKind.paidForParty, 300, requestId: 'a');
      expense = (await record(
        travel,
        EntryKind.paidForParty,
        150,
        requestId: 'b',
      )).entry;
    });

    Future<SavedEntry> remove() =>
        repo.deleteTransaction(accountId: travel, entryId: expense.id);

    test('removing takes the entry out of history and the balance', () async {
      final removed = await remove();
      expect(removed.entry, expense);
      expect(removed.balanceMinor, 300);

      final history = await repo.listTransactions(accountId: travel);
      expect(history.summary.balanceMinor, 300);
      expect(history.summary.spendingMinor, 300);
      expect(
        history.entries.map((i) => i.entry.id),
        isNot(contains(expense.id)),
      );

      final deleted = await repo.listDeletedTransactions();
      expect(deleted.single.item.entry, expense);
      expect(deleted.single.item.voided, isFalse);
      expect(deleted.single.deletedAt, clock);
      expect(deleted.single.expiresAt, clock.add(const Duration(hours: 24)));

      // Removing it again (a retry) has the same effect.
      clock = clock.add(const Duration(minutes: 5));
      expect((await remove()).balanceMinor, 300);
      final again = await repo.listDeletedTransactions();
      expect(
        again.single.deletedAt,
        clock.subtract(const Duration(minutes: 5)),
      );
    });

    test('restore within 24 hours puts it back once', () async {
      await remove();
      clock = clock.add(const Duration(hours: 23, minutes: 59));

      final restored = await repo.restoreTransaction(entryId: expense.id);
      expect(restored.entry, expense);
      expect(restored.balanceMinor, 450);
      // Restoring it again (a retry) has the same effect.
      expect(
        (await repo.restoreTransaction(entryId: expense.id)).balanceMinor,
        450,
      );

      final history = await repo.listTransactions(accountId: travel);
      expect(history.summary.balanceMinor, 450);
      expect(
        history.entries.where((i) => i.entry.id == expense.id),
        hasLength(1),
      );
      expect(await repo.listDeletedTransactions(), isEmpty);
    });

    test('after 24 hours it is deleted for good', () async {
      await remove();
      clock = clock.add(const Duration(hours: 24));

      // Any call cleans up, even one that does not show removed entries.
      await repo.listAccounts();
      expect(store.loadDeleted(), isEmpty);
      expect(await repo.listDeletedTransactions(), isEmpty);
      await _expectCode(
        repo.restoreTransaction(entryId: expense.id),
        LedgerErrorCode.invalidInput,
      );
      final history = await repo.listTransactions(accountId: travel);
      expect(history.summary.balanceMinor, 300);
    });

    test(
      'a voided entry leaves with its void row, and comes back voided',
      () async {
        final voidRow = (await repo.voidTransaction(
          accountId: travel,
          entryId: expense.id,
          requestId: 'v',
        )).entry;
        await _expectCode(
          repo.deleteTransaction(accountId: travel, entryId: voidRow.id),
          LedgerErrorCode.invalidInput,
        );

        expect((await remove()).balanceMinor, 300);
        expect(store.loadEntries().where((e) => e.id == voidRow.id), isEmpty);
        expect(
          (await repo.listDeletedTransactions()).single.item.voided,
          isTrue,
        );

        expect(
          (await repo.restoreTransaction(entryId: expense.id)).balanceMinor,
          300,
        );
        final history = await repo.listTransactions(accountId: travel);
        final item = history.entries.singleWhere(
          (i) => i.entry.id == expense.id,
        );
        expect(item.voided, isTrue);
        expect(history.summary.spendingMinor, 300);
      },
    );

    test('only the owner can remove, list, or restore', () async {
      await _expectCode(
        repo.deleteTransaction(accountId: travel, entryId: 'no-such-entry'),
        LedgerErrorCode.invalidInput,
      );
      await remove();

      userId = memberUserId;
      await _expectCode(
        repo.deleteTransaction(accountId: 'acc-sam', entryId: 'sample-2'),
        LedgerErrorCode.forbidden,
      );
      await _expectCode(
        repo.listDeletedTransactions(),
        LedgerErrorCode.forbidden,
      );
      await _expectCode(
        repo.restoreTransaction(entryId: expense.id),
        LedgerErrorCode.forbidden,
      );
      userId = ownerUserId;
      expect(await repo.listDeletedTransactions(), hasLength(1));
    });

    test('a lost reply still removes, and the retry is the same', () async {
      repo.loseNextReply = true;
      await _expectCode(remove(), LedgerErrorCode.noReply);
      expect((await remove()).balanceMinor, 300);
      expect(await repo.listDeletedTransactions(), hasLength(1));
    });
  });

  group('cents', () {
    test('amounts are cents, up to 999,999,999,999.99', () async {
      final saved = await record(
        'acc-sam',
        EntryKind.paidForParty,
        LocalLedgerRepository.maxAmountMinor,
        requestId: 'max',
      );
      expect(saved.entry.amountMinor, 99999999999999);
      await _expectCode(
        record(
          'acc-sam',
          EntryKind.paidForParty,
          LocalLedgerRepository.maxAmountMinor + 1,
          requestId: 'too-much',
        ),
        LedgerErrorCode.invalidInput,
      );
    });

    test('data saved in whole units becomes cents, once', () async {
      // As saved by the app before cents were added: 80 means 80.00.
      SharedPreferences.setMockInitialValues({
        'local.transactions': jsonEncode([
          {
            ...sampleTransactions[2],
            'amount_minor': 80,
            'balance_delta_minor': 80,
          },
        ]),
        'local.deleted': jsonEncode([
          {
            'entry_id': 'gone',
            'account_id': 'acc-sam',
            'deleted_at': '2026-11-26T08:00:00.000Z',
            'deleted_by': ownerUserId,
            'rows': [
              {
                ...sampleTransactions[0],
                'id': 'gone',
                'amount_minor': 500,
                'balance_delta_minor': 500,
              },
            ],
          },
        ]),
      });
      final opened = await LocalStore.open();
      final entry = opened.loadEntries().single;
      expect(entry.amountMinor, 8000);
      expect(entry.balanceDeltaMinor, 8000);
      expect(entry.category, 'Books');
      expect(opened.loadDeleted().single.rows.single.amountMinor, 50000);

      // Opening again changes nothing.
      final again = await LocalStore.open();
      expect(again.loadEntries().single.amountMinor, 8000);
      expect(again.loadDeleted().single.rows.single.amountMinor, 50000);
    });

    test(
      'a new install is marked as cents, so entries keep their amount',
      () async {
        SharedPreferences.setMockInitialValues({});
        final fresh = await LocalStore.open();
        final repo = newRepo(fresh);
        final saved = await repo.createTransaction(
          accountId: 'acc-sam',
          kind: EntryKind.paidForParty,
          amountMinor: 1250,
          requestId: 'new',
        );
        expect(saved.entry.amountMinor, 1250);
        final reopened = await LocalStore.open();
        expect(
          reopened
              .loadEntries()
              .singleWhere((e) => e.id == saved.entry.id)
              .amountMinor,
          1250,
        );
      },
    );
  });

  test('data is still there after the app is reopened', () async {
    final travel = await addTravelGroup();
    await record(travel, EntryKind.paidForParty, 300, requestId: 'keep');

    // A new SharedPreferences instance with the saved values, like a restart.
    final saved = {for (final key in prefs.getKeys()) key: prefs.get(key)!};
    SharedPreferences.setMockInitialValues(saved);
    final reopened = newRepo(LocalStore(await SharedPreferences.getInstance()));

    final history = await reopened.listTransactions(accountId: travel);
    expect(history.summary.account.displayName, 'Travel group');
    expect(history.summary.balanceMinor, 300);
  });

  test('reset puts the sample data back', () async {
    await addTravelGroup();
    await repo.deleteTransaction(accountId: 'acc-sam', entryId: 'sample-1');
    await store.resetData();
    expect(await repo.listDeletedTransactions(), isEmpty);
    final list = await repo.listAccounts();
    expect(list.accounts.map((s) => s.account.id), [
      'personal',
      'acc-book-club',
      'acc-sam',
    ]);
  });
}

Future<void> _expectCode(Future<Object?> future, LedgerErrorCode code) =>
    expectLater(
      future,
      throwsA(isA<LedgerException>().having((e) => e.code, 'code', code)),
    );
