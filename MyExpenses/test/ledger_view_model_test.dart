import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/models/account_summary.dart';
import 'package:my_expenses/models/category.dart';
import 'package:my_expenses/models/entry_kind.dart';
import 'package:my_expenses/models/ledger_entry.dart';
import 'package:my_expenses/models/tracked_account.dart';
import 'package:my_expenses/repositories/ledger_repository.dart';
import 'package:my_expenses/view_models/ledger_view_model.dart';

const _noReply = LedgerException(LedgerErrorCode.noReply, 'No reply.');
const _invalid = LedgerException(LedgerErrorCode.invalidInput, 'Bad amount.');
const _full = LedgerException(LedgerErrorCode.storageFull, 'Storage full.');

void main() {
  late _FakeLedgerRepository repo;
  late LedgerViewModel vm;
  late int idCounter;
  late int expiredCalls;

  const draft = EntryDraft(
    accountId: 'acc-1',
    kind: EntryKind.received,
    amountMinor: 400,
  );

  setUp(() async {
    repo = _FakeLedgerRepository();
    idCounter = 0;
    expiredCalls = 0;
    vm = LedgerViewModel(
      repo,
      newRequestId: () => 'req-${++idCounter}',
      now: () => DateTime(2026, 11, 27),
      onSessionExpired: () => expiredCalls++,
    );
    await vm.loadAccounts();
    await vm.openAccount('acc-1');
  });

  group('request IDs', () {
    test('a retry after a lost reply keeps the same request ID', () async {
      repo.writeErrors.add(_noReply);

      expect(await vm.saveEntry(draft), isFalse);
      expect(vm.canRetry, isTrue);
      expect(vm.saveError, LedgerProblem.noReply);

      expect(await vm.retry(), isTrue);
      expect(repo.requestIds, ['req-1', 'req-1']);
      expect(vm.canRetry, isFalse);
      expect(vm.saveStatus, SaveStatus.idle);
    });

    test('saving the same draft again also keeps the request ID', () async {
      repo.writeErrors.add(_noReply);
      await vm.saveEntry(draft);
      await vm.saveEntry(draft);
      expect(repo.requestIds, ['req-1', 'req-1']);
    });

    test(
      'a full storage keeps the request ID, offers Retry, and reloads',
      () async {
        repo.writeErrors.add(_full);
        final readsBefore = repo.accountReads;

        expect(await vm.saveEntry(draft), isFalse);
        expect(vm.saveError, LedgerProblem.storageFull);
        expect(vm.canRetry, isTrue);
        await Future<void>.delayed(Duration.zero);
        // Part of it may be stored: the lists show what is there now.
        expect(repo.accountReads, greaterThan(readsBefore));

        expect(await vm.retry(), isTrue);
        expect(repo.requestIds, ['req-1', 'req-1']);
      },
    );

    test('a new entry after a success gets a new request ID', () async {
      await vm.saveEntry(draft);
      await vm.saveEntry(draft);
      expect(repo.requestIds, ['req-1', 'req-2']);
    });

    test(
      'invalid input drops the request ID, so a fix is a new request',
      () async {
        repo.writeErrors.add(_invalid);
        expect(await vm.saveEntry(draft), isFalse);
        expect(vm.canRetry, isFalse);
        expect(vm.saveError, LedgerProblem.invalidInput);

        await vm.saveEntry(draft);
        expect(repo.requestIds, ['req-1', 'req-2']);
      },
    );

    test('discarding a lost write gives the next save a new ID', () async {
      repo.writeErrors.add(_noReply);
      await vm.saveEntry(draft);
      vm.discardPending();
      expect(vm.canRetry, isFalse);
      await vm.saveEntry(draft);
      expect(repo.requestIds, ['req-1', 'req-2']);
    });

    test('adding a person also retries with one ID', () async {
      repo.writeErrors.add(_noReply);
      await vm.addAccount('Kim');
      await vm.retry();
      expect(repo.requestIds, ['req-1', 'req-1']);
    });

    test('an edit sends the new values; a retry sends the same', () async {
      final changed = EntryDraft(
        accountId: 'acc-1',
        kind: EntryKind.received,
        amountMinor: 100,
        occurredOn: '2026-11-02',
        category: 'Food',
      );
      repo.writeErrors.add(_noReply);
      expect(await vm.editEntry(_entry('e-1'), changed), isFalse);
      expect(vm.canRetry, isTrue);
      expect(await vm.retry(), isTrue);
      expect(repo.calls, [
        'update e-1 received 100 2026-11-02 Food',
        'update e-1 received 100 2026-11-02 Food',
      ]);
    });

    test('the saved entry is handed back, also after a retry', () async {
      final saved = <String>[];
      void keep(LedgerEntry entry) => saved.add(entry.id);

      expect(await vm.saveEntry(draft, onSaved: keep), isTrue);
      expect(saved, ['saved-req-1']);

      repo.writeErrors.add(_noReply);
      expect(await vm.saveEntry(draft, onSaved: keep), isFalse);
      expect(saved, ['saved-req-1'], reason: 'no reply, nothing to hand');
      expect(await vm.retry(onSaved: keep), isTrue);
      expect(saved, ['saved-req-1', 'saved-req-2']);
    });

    test('shows Saving while it waits for the server', () async {
      repo.hold = Completer<void>();
      final saving = vm.saveEntry(draft);
      expect(vm.saving, isTrue);
      repo.hold!.complete();
      await saving;
      expect(vm.saving, isFalse);
    });
  });

  group('categories', () {
    test('loads the list as the repository sorts it', () async {
      expect(vm.categories, isNull);
      await vm.loadCategories();
      expect(vm.categories!.map((c) => c.name), ['Pay back', 'Food']);
    });

    test('adding returns the list spelling and reloads', () async {
      await vm.loadCategories();
      final reads = repo.historyReads;
      final added = await vm.addCategory(' food ');
      expect(added!.name, 'Food');
      expect(repo.calls, ['create category  food ']);
      expect(vm.categories, isNotNull);
      // Entries may show a re-added name again.
      expect(repo.historyReads, reads + 1);
      expect(vm.changingCategories, isFalse);
    });

    test('deleting reloads the list and the history', () async {
      await vm.loadCategories();
      final reads = repo.historyReads;
      expect(await vm.deleteCategory('Food'), isTrue);
      expect(vm.categories!.map((c) => c.name), ['Pay back']);
      expect(repo.historyReads, reads + 1);
    });

    test('renaming returns the new name and reloads what shows it', () async {
      await vm.loadCategories();
      await vm.loadDeleted();
      final reads = repo.historyReads;
      final renamed = await vm.renameCategory('Food', 'Meals');
      expect(renamed!.name, 'Meals');
      expect(repo.calls, ['rename category Food Meals']);
      expect(vm.categories!.map((c) => c.name), ['Pay back', 'Meals']);
      // Entries, also removed ones, show the new name.
      expect(repo.historyReads, reads + 1);
      expect(vm.deleted, isNotNull);
    });

    test('a failed rename returns null and keeps its error apart', () async {
      repo.categoryErrors.add(_invalid);
      expect(await vm.renameCategory('Food', 'Pay back'), isNull);
      expect(vm.categoryError, LedgerProblem.invalidInput);
      expect(vm.saveError, isNull);
    });

    test('a failed change keeps its error apart', () async {
      repo.categoryErrors.add(_invalid);
      expect(await vm.addCategory(''), isNull);
      expect(vm.categoryError, LedgerProblem.invalidInput);
      expect(vm.saveError, isNull);
      expect(await vm.addCategory('Food'), isNotNull);
      expect(vm.categoryError, isNull);
    });

    test('a saved entry reloads the list, because its order changes', () async {
      await vm.loadCategories();
      final reads = repo.categoryReads;
      await vm.saveEntry(draft);
      expect(repo.categoryReads, reads + 1);
    });

    test('sign-out clears the list', () async {
      await vm.loadCategories();
      vm.clear();
      expect(vm.categories, isNull);
      expect(vm.categoryError, isNull);
    });
  });

  group('order of a day', () {
    List<String> shown() => [
      for (final i in vm.history!.entries) '${i.entry.id}:${i.entry.position}',
    ];

    setUp(() async {
      repo.historyEntries = [
        HistoryItem(_entry('e-1', date: '2026-11-05')),
        HistoryItem(_entry('e-2', date: '2026-11-05')),
        HistoryItem(_entry('e-3', date: '2026-11-06')),
      ];
      await vm.refreshHistory();
    });

    test('shows the new order at once, then saves it', () async {
      repo.hold = Completer<void>();
      final saving = vm.reorderDay(
        accountId: 'acc-1',
        occurredOn: '2026-11-05',
        entryIds: ['e-2', 'e-1'],
      );
      expect(vm.saving, isTrue);
      // Only the entries of that day get a place.
      expect(shown(), ['e-1:1', 'e-2:0', 'e-3:null']);
      repo.hold!.complete();
      expect(await saving, isTrue);
      expect(repo.calls, ['reorder acc-1 2026-11-05 e-2,e-1']);
    });

    test('a failed save loads the saved order again', () async {
      repo.writeErrors.add(_noReply);
      final reads = repo.historyReads;
      final saved = await vm.reorderDay(
        accountId: 'acc-1',
        occurredOn: '2026-11-05',
        entryIds: ['e-2', 'e-1'],
      );
      expect(saved, isFalse);
      expect(vm.saveError, LedgerProblem.noReply);
      await pumpEventQueue();
      expect(repo.historyReads, greaterThan(reads));
      expect(shown(), ['e-1:null', 'e-2:null', 'e-3:null']);
      // Retry sends the same order.
      expect(vm.canRetry, isTrue);
      expect(await vm.retry(), isTrue);
      expect(repo.calls, [
        'reorder acc-1 2026-11-05 e-2,e-1',
        'reorder acc-1 2026-11-05 e-2,e-1',
      ]);
    });

    test('does nothing while another change saves', () async {
      repo.hold = Completer<void>();
      final first = vm.saveEntry(draft);
      expect(
        await vm.reorderDay(
          accountId: 'acc-1',
          occurredOn: '2026-11-05',
          entryIds: ['e-2', 'e-1'],
        ),
        isFalse,
      );
      expect(shown(), ['e-1:null', 'e-2:null', 'e-3:null']);
      repo.hold!.complete();
      await first;
      expect(repo.calls, isNot(contains(startsWith('reorder'))));
    });
  });

  group('period', () {
    test('a month, then a date range: only one is sent', () async {
      await vm.setMonth('2026-10');
      expect(vm.month, '2026-10');
      expect(vm.hasPeriod, isTrue);

      await vm.setRange((from: '2026-11-01', to: '2026-11-15'));
      expect(vm.month, isNull);
      expect(vm.range, (from: '2026-11-01', to: '2026-11-15'));

      await vm.setMonth('2026-09');
      expect(vm.range, isNull);

      await vm.setMonth(null);
      expect(vm.hasPeriod, isFalse);
      expect(repo.periods.skip(1), [
        '2026-10 null null',
        'null 2026-11-01 2026-11-15',
        '2026-09 null null',
        'null null null',
      ]);
    });

    test('another person and sign-out start with no period', () async {
      await vm.setRange((from: '2026-11-01', to: '2026-11-15'));
      await vm.openAccount('acc-2');
      expect(vm.range, isNull);
      expect(repo.periods.last, 'null null null');

      await vm.setMonth('2026-10');
      vm.clear();
      expect(vm.hasPeriod, isFalse);
    });

    test('the same person keeps the period', () async {
      await vm.setRange((from: '2026-11-01', to: '2026-11-15'));
      await vm.openAccount('acc-1');
      expect(vm.range, (from: '2026-11-01', to: '2026-11-15'));
    });
  });

  group('people', () {
    test('a rename is sent once, reloads, and retries the same', () async {
      repo.writeErrors.add(_noReply);
      expect(await vm.renameAccount('acc-1', ' Kimberly '), isFalse);
      expect(vm.canRetry, isTrue);
      expect(await vm.retry(), isTrue);
      expect(repo.calls, ['rename acc-1 Kimberly', 'rename acc-1 Kimberly']);
      expect(vm.accountFor('acc-1')!.displayName, 'Kimberly');
      expect(vm.history!.summary.account.displayName, 'Kimberly');
    });

    test(
      'removing the open person closes it and lists it as deleted',
      () async {
        await vm.setMonth('2026-10');
        await vm.loadDeleted();
        final reads = repo.historyReads;

        expect(await vm.deleteAccount('acc-1'), isTrue);
        expect(vm.accountList!.accounts, isEmpty);
        expect(vm.openAccountId, isNull);
        expect(vm.history, isNull);
        expect(vm.hasPeriod, isFalse);
        // The history of a removed person is not asked for.
        expect(repo.historyReads, reads);
        expect(vm.deletedPeople!.single.summary.account.id, 'acc-1');
        expect(vm.deletedPeople!.single.entryCount, 3);

        expect(await vm.restoreAccount('acc-1'), isTrue);
        expect(vm.summaryFor('acc-1'), isNotNull);
        expect(vm.deletedPeople, isEmpty);
        expect(repo.calls, ['remove person acc-1', 'restore person acc-1']);
      },
    );

    test('a lost reply on remove keeps the person open for Retry', () async {
      repo.writeErrors.add(_noReply);
      expect(await vm.deleteAccount('acc-1'), isFalse);
      expect(vm.canRetry, isTrue);
      expect(vm.openAccountId, 'acc-1');
      expect(await vm.retry(), isTrue);
      expect(vm.openAccountId, isNull);
      expect(repo.calls, ['remove person acc-1', 'remove person acc-1']);
    });

    test('removing another person keeps the open one', () async {
      expect(await vm.deleteAccount('acc-2'), isTrue);
      expect(vm.openAccountId, 'acc-1');
      expect(vm.history, isNotNull);
    });

    test('sign-out clears the removed people', () async {
      await vm.deleteAccount('acc-1');
      await vm.loadDeleted();
      expect(vm.deletedPeople, isNotEmpty);
      vm.clear();
      expect(vm.deletedPeople, isNull);
    });
  });

  group('balance', () {
    test('the shown balance is the one the repository returns', () async {
      // 400 paid back from 0 would be -400 if the ViewModel did the math.
      repo.replyBalance = -100;
      await vm.saveEntry(draft);
      expect(vm.history!.summary.balanceMinor, -100);
      expect(vm.summaryFor('acc-1')!.balanceMinor, -100);
    });

    test('the reply balance shows before the reload finishes', () async {
      repo.replyBalance = 50;
      repo.holdReads = Completer<void>();
      final saving = vm.saveEntry(draft);
      await Future<void>.delayed(Duration.zero);
      expect(vm.history!.summary.balanceMinor, 50);
      repo.holdReads!.complete();
      await saving;
    });
  });

  group('recently deleted', () {
    test(
      'remove and restore show the reply balance and reload the list',
      () async {
        await vm.loadDeleted();
        expect(vm.deleted, isEmpty);

        repo.replyBalance = 70;
        expect(await vm.deleteEntry(_entry('e-1')), isTrue);
        expect(vm.summaryFor('acc-1')!.balanceMinor, 70);
        expect(vm.deleted!.single.item.entry.id, 'e-1');

        repo.replyBalance = 220;
        expect(await vm.restoreEntry('e-1'), isTrue);
        expect(vm.history!.summary.balanceMinor, 220);
        expect(vm.deleted, isEmpty);
        expect(repo.calls, ['delete e-1', 'restore e-1']);
      },
    );

    test('a lost reply on remove offers Retry', () async {
      repo.writeErrors.add(_noReply);
      expect(await vm.deleteEntry(_entry('e-1')), isFalse);
      expect(vm.canRetry, isTrue);
      expect(vm.saveError, LedgerProblem.noReply);

      expect(await vm.retry(), isTrue);
      expect(repo.calls, ['delete e-1', 'delete e-1']);
    });

    test('a load error is kept apart, and sign-out clears the list', () async {
      repo.deletedError = const LedgerException(
        LedgerErrorCode.forbidden,
        'Owner only.',
      );
      await vm.loadDeleted();
      expect(vm.deletedError, LedgerProblem.forbidden);
      expect(vm.accountsError, isNull);

      repo.deletedError = null;
      await vm.loadDeleted();
      expect(vm.deleted, isEmpty);
      vm.clear();
      expect(vm.deleted, isNull);
      expect(vm.deletedError, isNull);
    });
  });

  group('dropped writes and missing people', () {
    test('dropping a write with no reply loads everything again', () async {
      // Nothing pending: nothing to load.
      final before = repo.accountReads;
      vm.discardPending();
      await pumpEventQueue();
      expect(repo.accountReads, before);

      // The reply was lost, so the payment may be saved. The screens must
      // show that, or a second Settle would pay twice.
      repo.writeErrors.add(_noReply);
      expect(await vm.saveEntry(draft), isFalse);
      final reads = repo.accountReads;
      vm.discardPending();
      expect(vm.canRetry, isFalse);
      await pumpEventQueue();
      expect(repo.accountReads, reads + 1);
    });

    test('a refused write loads everything again', () async {
      // For example: restore an entry of a person removed in another tab.
      repo.writeErrors.add(_invalid);
      final reads = repo.accountReads;
      expect(await vm.saveEntry(draft), isFalse);
      expect(vm.canRetry, isFalse);
      await pumpEventQueue();
      expect(repo.accountReads, reads + 1);
    });

    test(
      'a person who left the list is forgotten by reports and search',
      () async {
        await vm.reports.setPerson('acc-1');
        await vm.reports.open();
        await vm.search.setSearch(
          const EntrySearch(text: 'x', accountId: 'acc-1'),
        );
        await vm.search.open();

        // Removed without a reply here, for example; the list loads again.
        repo.accountRemoved = true;
        await vm.loadAccounts();
        await pumpEventQueue();
        expect(vm.reports.accountId, isNull);
        expect(repo.reportReads.last, startsWith('null '));
        expect(vm.search.search, const EntrySearch(text: 'x'));
        expect(repo.searches.last.accountId, isNull);
      },
    );
  });

  group('reports and search', () {
    test('the report periods, from the last 6 months by default', () async {
      final reports = vm.reports;
      await reports.open();
      expect(reports.report!.sentMinor, 700);
      await reports.setPeriod(ReportPeriod.lastTwelveMonths);
      await reports.setPeriod(ReportPeriod.thisYear);
      await reports.setPeriod(ReportPeriod.lastYear);
      await reports.setPeriod(ReportPeriod.allTime);
      await reports.setPerson('acc-1');
      expect(repo.reportReads, [
        'null 2026-06-01 2026-11-30',
        'null 2025-12-01 2026-11-30',
        'null 2026-01-01 2026-12-31',
        'null 2025-01-01 2025-12-31',
        'null null null',
        'acc-1 null null',
      ]);
      // In January, the 12 months start in February of last year.
      final january = ReportViewModel(repo, now: () => DateTime(2026, 1, 15));
      expect(january.rangeOf(ReportPeriod.lastTwelveMonths), (
        from: '2025-02-01',
        to: '2026-01-31',
      ));
    });

    test(
      'open screens load again after a change; closed ones do not',
      () async {
        await vm.reports.open();
        final screen = vm.search.start();
        await vm.search.open();
        await vm.saveEntry(draft);
        expect(repo.reportReads, hasLength(2));
        expect(repo.searches, hasLength(2));

        vm.reports.close();
        vm.search.close(screen);
        await vm.addCategory('Gifts');
        expect(repo.reportReads, hasLength(2));
        expect(repo.searches, hasLength(2));
      },
    );

    test('a search runs once per change of words or filters', () async {
      await vm.search.open();
      await vm.search.setSearch(const EntrySearch(text: 'rent'));
      await vm.search.setSearch(const EntrySearch(text: 'rent'));
      expect(repo.searches, const [EntrySearch(), EntrySearch(text: 'rent')]);
      expect(vm.search.result!.sentMinor, 150);
    });

    test('removing the chosen person shows everyone again', () async {
      await vm.reports.setPerson('acc-1');
      await vm.reports.open();
      await vm.search.setSearch(
        const EntrySearch(text: 'x', accountId: 'acc-1'),
      );
      await vm.search.open();

      expect(await vm.deleteAccount('acc-1'), isTrue);
      expect(vm.reports.accountId, isNull);
      expect(repo.reportReads.last, startsWith('null '));
      expect(vm.search.search, const EntrySearch(text: 'x'));
      expect(repo.searches.last.accountId, isNull);
    });

    test('errors show; 401 ends the session', () async {
      repo.readError = _invalid;
      await vm.reports.open();
      await vm.search.open();
      expect(vm.reports.error, LedgerProblem.invalidInput);
      expect(vm.search.error, LedgerProblem.invalidInput);

      repo.readError = const LedgerException(
        LedgerErrorCode.notSignedIn,
        'Sign in.',
      );
      await vm.reports.load();
      expect(expiredCalls, 1);
      expect(vm.accountList, isNull);
      expect(vm.reports.error, isNull);
    });

    test('sign-out clears the report and the search', () async {
      await vm.reports.setPeriod(ReportPeriod.allTime);
      await vm.search.setSearch(const EntrySearch(text: 'x'));
      vm.clear();
      expect(vm.reports.report, isNull);
      expect(vm.reports.period, ReportViewModel.defaultPeriod);
      expect(vm.search.result, isNull);
      expect(vm.search.search, const EntrySearch());
    });
  });

  group('access and session', () {
    test('403 on the account list means access denied', () async {
      repo.listError = const LedgerException(
        LedgerErrorCode.forbidden,
        'No access.',
      );
      vm.clear();
      await vm.loadAccounts();
      expect(vm.accessDenied, isTrue);
      expect(vm.accountList, isNull);
    });

    test('401 clears the records and reports the expired session', () async {
      repo.listError = const LedgerException(
        LedgerErrorCode.notSignedIn,
        'Sign in.',
      );
      await vm.loadAccounts();
      expect(expiredCalls, 1);
      expect(vm.accountList, isNull);
      expect(vm.history, isNull);
    });

    test('clear removes every record', () {
      vm.clear();
      expect(vm.accountList, isNull);
      expect(vm.history, isNull);
      expect(vm.openAccountId, isNull);
      expect(vm.saveStatus, SaveStatus.idle);
    });

    test(
      'an older reply that arrives last does not hide a newer one',
      () async {
        // Two loads; the first one's reply is slow and holds the old balance.
        final first = Completer<void>();
        final second = Completer<void>();
        repo.accountHolds.addAll([first, second]);
        repo.balance = 10;
        final oldLoad = vm.loadAccounts();
        repo.balance = 20;
        final newLoad = vm.loadAccounts();

        second.complete();
        await newLoad;
        expect(vm.summaryFor('acc-1')!.balanceMinor, 20);
        expect(vm.loadingAccounts, isFalse);

        first.complete();
        await oldLoad;
        expect(vm.summaryFor('acc-1')!.balanceMinor, 20);
      },
    );

    test('a reply that arrives after sign-out is dropped', () async {
      vm.clear();
      repo.holdReads = Completer<void>();
      final loading = vm.loadAccounts();
      vm.clear();
      repo.holdReads!.complete();
      await loading;
      expect(vm.accountList, isNull);
    });
  });
}

LedgerEntry _entry(String id, {String? category, String? date}) => LedgerEntry(
  id: id,
  accountId: 'acc-1',
  kind: EntryKind.sent,
  amountMinor: 150,
  balanceDeltaMinor: 150,
  recordedAt: DateTime.utc(2026, 11, 26),
  recordedBy: 'user-owner',
  category: category,
  occurredOn: date,
);

/// Returns fixed data. Its balances do not follow any rule, so a test can
/// tell whether the ViewModel shows them as they are.
class _FakeLedgerRepository implements LedgerRepository {
  static const account = TrackedAccount(id: 'acc-1', displayName: 'Kim');

  final requestIds = <String>[];

  /// The writes in order, such as `create req-1` or `delete e-1`.
  final calls = <String>[];

  /// How often the account list was read.
  int accountReads = 0;

  /// What [listDeletedTransactions] returns. Remove and restore change it.
  final deleted = <DeletedEntry>[];
  LedgerException? deletedError;

  /// Set by [deleteAccount], cleared by [restoreAccount].
  bool accountRemoved = false;
  String accountName = 'Kim';

  /// Thrown by the next writes, one per write. Null lets that write pass.
  final writeErrors = <LedgerException?>[];
  LedgerException? listError;

  /// The category list, already in the server's order.
  final categories = [
    Category(name: 'Pay back', lastUsedAt: DateTime.utc(2026, 11, 2)),
    Category(name: 'Food', lastUsedAt: DateTime.utc(2026, 11, 1)),
  ];

  /// Thrown by the next category changes, one per change.
  final categoryErrors = <LedgerException>[];
  int categoryReads = 0;
  int historyReads = 0;
  Completer<void>? hold;
  Completer<void>? holdReads;
  int balance = 0;
  int replyBalance = 0;

  AccountSummary get _summary => AccountSummary(
    account: TrackedAccount(id: account.id, displayName: accountName),
    balanceMinor: balance,
  );

  Future<void> _write([String? requestId]) async {
    if (requestId != null) requestIds.add(requestId);
    if (hold != null) await hold!.future;
    if (writeErrors.isNotEmpty) {
      final error = writeErrors.removeAt(0);
      if (error != null) throw error;
    }
    balance = replyBalance;
  }

  /// One per call of [listAccounts], first call first. The reply is the
  /// list as it was when the call came in, as a server would send it.
  final accountHolds = <Completer<void>>[];

  @override
  Future<AccountList> listAccounts() async {
    accountReads++;
    if (accountHolds.isNotEmpty) {
      final reply = AccountList(accounts: [if (!accountRemoved) _summary]);
      await accountHolds.removeAt(0).future;
      return reply;
    }
    if (holdReads != null) await holdReads!.future;
    if (listError != null) throw listError!;
    return AccountList(accounts: [if (!accountRemoved) _summary]);
  }

  /// The dated entries [listTransactions] returns.
  List<HistoryItem> historyEntries = const [];

  /// The period of each history read: `month from to`.
  final periods = <String>[];

  @override
  Future<AccountHistory> listTransactions({
    required String accountId,
    String? month,
    String? from,
    String? to,
  }) async {
    historyReads++;
    periods.add('$month $from $to');
    if (holdReads != null) await holdReads!.future;
    return AccountHistory(
      summary: _summary,
      entries: historyEntries,
      undatedEntries: const [],
      months: const [],
      categoryTotals: const [],
    );
  }

  @override
  Future<void> reorderDay({
    required String accountId,
    required String? occurredOn,
    required List<String> entryIds,
  }) async {
    calls.add('reorder $accountId $occurredOn ${entryIds.join(',')}');
    await _write();
  }

  @override
  Future<TrackedAccount> createAccount({
    required String displayName,
    required String requestId,
  }) async {
    await _write(requestId);
    return TrackedAccount(id: 'new', displayName: displayName);
  }

  @override
  Future<TrackedAccount> updateAccount({
    required String accountId,
    required String displayName,
  }) async {
    calls.add('rename $accountId $displayName');
    await _write();
    accountName = displayName;
    return _summary.account;
  }

  @override
  Future<TrackedAccount> deleteAccount({required String accountId}) async {
    calls.add('remove person $accountId');
    await _write();
    accountRemoved = true;
    return _summary.account;
  }

  @override
  Future<List<DeletedAccount>> listDeletedAccounts() async {
    if (deletedError != null) throw deletedError!;
    return [
      if (accountRemoved)
        DeletedAccount(
          summary: _summary,
          entryCount: 3,
          deletedAt: DateTime.utc(2026, 11, 26),
          expiresAt: DateTime.utc(2026, 11, 27),
        ),
    ];
  }

  @override
  Future<TrackedAccount> restoreAccount({required String accountId}) async {
    calls.add('restore person $accountId');
    await _write();
    accountRemoved = false;
    return _summary.account;
  }

  @override
  Future<SavedEntry> createTransaction({
    required String accountId,
    required EntryKind kind,
    required int amountMinor,
    required String requestId,
    String? occurredOn,
    String? category,
    String? detail,
    bool settlement = false,
  }) async {
    calls.add('create $requestId');
    await _write(requestId);
    return SavedEntry(
      entry: _entry('saved-$requestId'),
      balanceMinor: replyBalance,
    );
  }

  @override
  Future<SavedEntry> updateTransaction({
    required String accountId,
    required String entryId,
    required EntryKind kind,
    required int amountMinor,
    String? occurredOn,
    String? category,
    String? detail,
  }) async {
    calls.add(
      'update $entryId ${kind.wireName} $amountMinor $occurredOn $category',
    );
    await _write();
    return SavedEntry(entry: _entry(entryId), balanceMinor: replyBalance);
  }

  @override
  Future<SavedEntry> deleteTransaction({
    required String accountId,
    required String entryId,
  }) async {
    calls.add('delete $entryId');
    await _write();
    deleted.add(
      DeletedEntry(
        item: HistoryItem(_entry(entryId)),
        accountName: 'Kim',
        deletedAt: DateTime.utc(2026, 11, 26),
        expiresAt: DateTime.utc(2026, 11, 27),
      ),
    );
    return SavedEntry(entry: _entry(entryId), balanceMinor: replyBalance);
  }

  @override
  Future<List<DeletedEntry>> listDeletedTransactions() async {
    if (deletedError != null) throw deletedError!;
    return [...deleted];
  }

  @override
  Future<SavedEntry> restoreTransaction({required String entryId}) async {
    calls.add('restore $entryId');
    await _write();
    deleted.removeWhere((d) => d.item.entry.id == entryId);
    return SavedEntry(entry: _entry(entryId), balanceMinor: replyBalance);
  }

  @override
  Future<List<Category>> listCategories() async {
    categoryReads++;
    return [...categories];
  }

  @override
  Future<Category> createCategory({required String name}) async {
    calls.add('create category $name');
    if (categoryErrors.isNotEmpty) throw categoryErrors.removeAt(0);
    final existing = categories
        .where((c) => c.key == categoryKey(name))
        .firstOrNull;
    return existing ??
        Category(name: name.trim(), lastUsedAt: DateTime.utc(2026, 11, 26));
  }

  @override
  Future<Category> renameCategory({
    required String name,
    required String newName,
  }) async {
    calls.add('rename category $name $newName');
    if (categoryErrors.isNotEmpty) throw categoryErrors.removeAt(0);
    final i = categories.indexWhere((c) => c.key == categoryKey(name));
    final renamed = Category(
      name: newName.trim(),
      lastUsedAt: categories[i].lastUsedAt,
    );
    categories[i] = renamed;
    return renamed;
  }

  @override
  Future<void> deleteCategory({required String name}) async {
    calls.add('delete category $name');
    if (categoryErrors.isNotEmpty) throw categoryErrors.removeAt(0);
    categories.removeWhere((c) => c.key == categoryKey(name));
  }

  /// Each report read: `accountId from to`.
  final reportReads = <String>[];
  final searches = <EntrySearch>[];

  /// Thrown by every search and report read while set.
  LedgerException? readError;

  @override
  Future<SearchResult> searchTransactions(EntrySearch search) async {
    searches.add(search);
    if (readError != null) throw readError!;
    return SearchResult(
      hits: [SearchHit(item: HistoryItem(_entry('e-1')), accountName: 'Kim')],
      sentMinor: 150,
      receivedMinor: 0,
    );
  }

  @override
  Future<Report> getReport({
    String? accountId,
    String? from,
    String? to,
  }) async {
    reportReads.add('$accountId $from $to');
    if (readError != null) throw readError!;
    return Report(
      accountId: accountId,
      from: from,
      to: to,
      sentMinor: 700,
      receivedMinor: 300,
      undatedCount: 0,
      months: const [],
      categories: const [],
      people: const [],
      startBalanceMinor: 0,
      balance: const [],
    );
  }
}
