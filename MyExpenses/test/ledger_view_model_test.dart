import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/models/account_summary.dart';
import 'package:my_expenses/models/entry_kind.dart';
import 'package:my_expenses/models/ledger_entry.dart';
import 'package:my_expenses/models/tracked_account.dart';
import 'package:my_expenses/repositories/ledger_repository.dart';
import 'package:my_expenses/view_models/ledger_view_model.dart';

const _noReply = LedgerException(LedgerErrorCode.noReply, 'No reply.');
const _invalid = LedgerException(LedgerErrorCode.invalidInput, 'Bad amount.');

void main() {
  late _FakeLedgerRepository repo;
  late LedgerViewModel vm;
  late int idCounter;
  late int expiredCalls;

  const draft = EntryDraft(
    accountId: 'acc-1',
    kind: EntryKind.repaymentReceived,
    amountMinor: 400,
  );

  setUp(() async {
    repo = _FakeLedgerRepository();
    idCounter = 0;
    expiredCalls = 0;
    vm = LedgerViewModel(
      repo,
      newRequestId: () => 'req-${++idCounter}',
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

    test('adding an account and voiding also retry with one ID', () async {
      repo.writeErrors.add(_noReply);
      await vm.addAccount('Travel group');
      await vm.retry();
      expect(repo.requestIds, ['req-1', 'req-1']);

      repo.writeErrors.add(_noReply);
      await vm.voidEntry(_entry('e-1'));
      await vm.retry();
      expect(repo.requestIds, ['req-1', 'req-1', 'req-2', 'req-2']);
    });

    test('a fix voids first, then saves, each with its own ID', () async {
      final fixed = EntryDraft.fromEntry(_entry('e-1'));
      await vm.fixEntry(_entry('e-1'), fixed);
      expect(repo.calls, ['void e-1 req-2', 'create req-1']);
    });

    test(
      'a fix with a lost reply retries both steps with the same IDs',
      () async {
        final draft = EntryDraft.fromEntry(_entry('e-1'));
        // The void is saved, the new entry's reply is lost.
        repo.writeErrors.addAll([null, _noReply]);
        expect(await vm.fixEntry(_entry('e-1'), draft), isFalse);
        expect(vm.canRetry, isTrue);

        expect(await vm.retry(), isTrue);
        expect(repo.calls, [
          'void e-1 req-2',
          'create req-1',
          'void e-1 req-2',
          'create req-1',
        ]);
      },
    );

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
    test(
      'remembers categories from loaded entries, one spelling each',
      () async {
        repo.recentEntries = [
          HistoryItem(_entry('e-1', category: 'Food')),
          HistoryItem(_entry('e-2', category: 'food ')),
          HistoryItem(_entry('e-3', category: 'Books')),
          HistoryItem(_entry('e-4', category: 'Wrong'), voided: true),
        ];
        await vm.loadAccounts();
        expect(vm.knownCategories, ['Books', 'Food']);
        expect(vm.knownSpelling(' FOOD '), 'Food');
        expect(vm.knownSpelling('Travel'), 'Travel');
        expect(vm.knownSpelling('  '), isNull);

        vm.clear();
        expect(vm.knownCategories, isEmpty);
      },
    );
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

LedgerEntry _entry(String id, {String? category}) => LedgerEntry(
  id: id,
  accountId: 'acc-1',
  kind: EntryKind.paidForParty,
  amountMinor: 150,
  balanceDeltaMinor: 150,
  recordedAt: DateTime.utc(2026, 11, 26),
  recordedBy: 'user-owner',
  category: category,
);

/// Returns fixed data. Its balances do not follow any rule, so a test can
/// tell whether the ViewModel shows them as they are.
class _FakeLedgerRepository implements LedgerRepository {
  static const account = TrackedAccount(
    id: 'acc-1',
    displayName: 'Travel group',
    kind: AccountKind.party,
  );

  final requestIds = <String>[];

  /// The writes in order, such as `void e-1 req-2` or `create req-1`.
  final calls = <String>[];

  /// What [listDeletedTransactions] returns. Remove and restore change it.
  final deleted = <DeletedEntry>[];
  LedgerException? deletedError;

  /// Thrown by the next writes, one per write. Null lets that write pass.
  final writeErrors = <LedgerException?>[];
  List<HistoryItem> recentEntries = const [];
  LedgerException? listError;
  Completer<void>? hold;
  Completer<void>? holdReads;
  int balance = 0;
  int replyBalance = 0;

  AccountSummary get _summary =>
      AccountSummary(account: account, balanceMinor: balance, spendingMinor: 0);

  Future<void> _write([String? requestId]) async {
    if (requestId != null) requestIds.add(requestId);
    if (hold != null) await hold!.future;
    if (writeErrors.isNotEmpty) {
      final error = writeErrors.removeAt(0);
      if (error != null) throw error;
    }
    balance = replyBalance;
  }

  @override
  Future<AccountList> listAccounts() async {
    if (holdReads != null) await holdReads!.future;
    if (listError != null) throw listError!;
    return AccountList(
      role: ViewerRole.owner,
      ownerName: 'Rik',
      accounts: [_summary],
      recentEntries: recentEntries,
    );
  }

  @override
  Future<AccountHistory> listTransactions({
    required String accountId,
    String? month,
  }) async {
    if (holdReads != null) await holdReads!.future;
    return AccountHistory(
      summary: _summary,
      entries: const [],
      undatedEntries: const [],
      months: const [],
      monthlySpendingMinor: const {},
      undatedSpendingMinor: 0,
    );
  }

  @override
  Future<TrackedAccount> createAccount({
    required String displayName,
    required String requestId,
  }) async {
    await _write(requestId);
    return TrackedAccount(
      id: 'new',
      displayName: displayName,
      kind: AccountKind.party,
    );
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
  }) async {
    calls.add('create $requestId');
    await _write(requestId);
    return SavedEntry(entry: _entry('saved'), balanceMinor: replyBalance);
  }

  @override
  Future<SavedEntry> voidTransaction({
    required String accountId,
    required String entryId,
    required String requestId,
  }) async {
    calls.add('void $entryId $requestId');
    await _write(requestId);
    return SavedEntry(entry: _entry('void'), balanceMinor: replyBalance);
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
}
