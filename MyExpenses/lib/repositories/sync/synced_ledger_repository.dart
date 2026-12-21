import '../../models/category.dart';
import '../../models/entry_kind.dart';
import '../../models/tracked_account.dart';
import '../ledger_repository.dart';

/// Passes every action on to another repository, and says so after each one
/// that may have changed the data. The rules stay in the other repository.
class SyncedLedgerRepository implements LedgerRepository {
  SyncedLedgerRepository(this._ledger, {required this._onChanged});

  final LedgerRepository _ledger;
  final void Function() _onChanged;

  Future<T> _change<T>(Future<T> Function() write) async {
    var refused = false;
    try {
      return await write();
    } on LedgerException catch (e) {
      // After a lost reply or a full storage, the change may be saved.
      refused = switch (e.code) {
        LedgerErrorCode.notSignedIn ||
        LedgerErrorCode.forbidden ||
        LedgerErrorCode.invalidInput => true,
        LedgerErrorCode.noReply || LedgerErrorCode.storageFull => false,
      };
      rethrow;
    } finally {
      if (!refused) _onChanged();
    }
  }

  // --- Changes ---

  @override
  Future<TrackedAccount> createAccount({
    required String displayName,
    required String requestId,
  }) => _change(
    () => _ledger.createAccount(displayName: displayName, requestId: requestId),
  );

  @override
  Future<TrackedAccount> updateAccount({
    required String accountId,
    required String displayName,
  }) => _change(
    () => _ledger.updateAccount(accountId: accountId, displayName: displayName),
  );

  @override
  Future<TrackedAccount> deleteAccount({required String accountId}) =>
      _change(() => _ledger.deleteAccount(accountId: accountId));

  @override
  Future<TrackedAccount> restoreAccount({required String accountId}) =>
      _change(() => _ledger.restoreAccount(accountId: accountId));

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
  }) => _change(
    () => _ledger.createTransaction(
      accountId: accountId,
      kind: kind,
      amountMinor: amountMinor,
      requestId: requestId,
      occurredOn: occurredOn,
      category: category,
      detail: detail,
      settlement: settlement,
    ),
  );

  @override
  Future<SavedEntry> updateTransaction({
    required String accountId,
    required String entryId,
    required EntryKind kind,
    required int amountMinor,
    String? occurredOn,
    String? category,
    String? detail,
  }) => _change(
    () => _ledger.updateTransaction(
      accountId: accountId,
      entryId: entryId,
      kind: kind,
      amountMinor: amountMinor,
      occurredOn: occurredOn,
      category: category,
      detail: detail,
    ),
  );

  @override
  Future<void> reorderDay({
    required String accountId,
    required String? occurredOn,
    required List<String> entryIds,
  }) => _change(
    () => _ledger.reorderDay(
      accountId: accountId,
      occurredOn: occurredOn,
      entryIds: entryIds,
    ),
  );

  @override
  Future<SavedEntry> deleteTransaction({
    required String accountId,
    required String entryId,
  }) => _change(
    () => _ledger.deleteTransaction(accountId: accountId, entryId: entryId),
  );

  @override
  Future<SavedEntry> restoreTransaction({required String entryId}) =>
      _change(() => _ledger.restoreTransaction(entryId: entryId));

  @override
  Future<Category> createCategory({required String name}) =>
      _change(() => _ledger.createCategory(name: name));

  @override
  Future<Category> renameCategory({
    required String name,
    required String newName,
  }) => _change(() => _ledger.renameCategory(name: name, newName: newName));

  @override
  Future<void> deleteCategory({required String name}) =>
      _change(() => _ledger.deleteCategory(name: name));

  // --- Reads ---

  @override
  Future<AccountList> listAccounts() => _ledger.listAccounts();

  @override
  Future<List<DeletedAccount>> listDeletedAccounts() =>
      _ledger.listDeletedAccounts();

  @override
  Future<AccountHistory> listTransactions({
    required String accountId,
    String? month,
    String? from,
    String? to,
  }) => _ledger.listTransactions(
    accountId: accountId,
    month: month,
    from: from,
    to: to,
  );

  @override
  Future<List<DeletedEntry>> listDeletedTransactions() =>
      _ledger.listDeletedTransactions();

  @override
  Future<List<Category>> listCategories() => _ledger.listCategories();

  @override
  Future<SearchResult> searchTransactions(EntrySearch search) =>
      _ledger.searchTransactions(search);

  @override
  Future<Report> getReport({String? accountId, String? from, String? to}) =>
      _ledger.getReport(accountId: accountId, from: from, to: to);
}
