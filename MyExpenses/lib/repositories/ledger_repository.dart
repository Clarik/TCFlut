import '../models/account_summary.dart';
import '../models/category.dart';
import '../models/entry_kind.dart';
import '../models/ledger_entry.dart';
import '../models/tracked_account.dart';

/// The actions of the `ledger` API. Only the owner may use them.
///
/// Local mode: `LocalLedgerRepository` plays the server.
/// Remote mode (later): calls the Supabase `ledger` Edge Function.
///
/// Every action throws [LedgerException] on failure.
abstract interface class LedgerRepository {
  /// Every person, with the balance, sorted by name.
  Future<AccountList> listAccounts();

  /// Adds a person. Repeating [requestId] returns the same account.
  Future<TrackedAccount> createAccount({
    required String displayName,
    required String requestId,
  });

  /// Changes a person's name. Their entries stay as they are. Sending the
  /// same name again has the same effect, so it needs no request ID.
  Future<TrackedAccount> updateAccount({
    required String accountId,
    required String displayName,
  });

  /// Takes a person and all their entries out of the list, and keeps them
  /// in "recently deleted" for [deletedEntryLifetime]. After that they are
  /// deleted for good. Removing again has the same effect.
  Future<TrackedAccount> deleteAccount({required String accountId});

  /// People removed in the last [deletedEntryLifetime], newest first, with
  /// the balance and the number of entries they had.
  Future<List<DeletedAccount>> listDeletedAccounts();

  /// Puts a removed person back, with all their entries. Restoring again
  /// has the same effect. After [deletedEntryLifetime] it fails with
  /// [LedgerErrorCode.invalidInput].
  Future<TrackedAccount> restoreAccount({required String accountId});

  /// History and balance of one person. A period limits the dated entries
  /// and the category totals: [month] (`YYYY-MM`), or [from] and [to]
  /// (`YYYY-MM-DD`, both days included). Give one or the other, not both.
  /// Without a period, all entries count. Undated entries are always listed.
  Future<AccountHistory> listTransactions({
    required String accountId,
    String? month,
    String? from,
    String? to,
  });

  /// Repeating [requestId] returns the saved entry and counts it once.
  /// [category] must be a name in the category list, or null.
  Future<SavedEntry> createTransaction({
    required String accountId,
    required EntryKind kind,
    required int amountMinor,
    required String requestId,
    String? occurredOn,
    String? category,
    String? detail,
  });

  /// Changes an entry in place and keeps its ID. Every field is replaced,
  /// so sending the same edit again has the same effect. [category] must be
  /// in the list, or null, or the entry's own category when it is deleted.
  Future<SavedEntry> updateTransaction({
    required String accountId,
    required String entryId,
    required EntryKind kind,
    required int amountMinor,
    String? occurredOn,
    String? category,
    String? detail,
  });

  /// Takes an entry out of the account and keeps it in "recently deleted"
  /// for [deletedEntryLifetime]. The reply has the removed entry and the
  /// account's new balance.
  ///
  /// Removing it again has the same effect, so it needs no request ID.
  Future<SavedEntry> deleteTransaction({
    required String accountId,
    required String entryId,
  });

  /// Entries removed in the last [deletedEntryLifetime], newest first.
  /// Older ones are deleted for good.
  Future<List<DeletedEntry>> listDeletedTransactions();

  /// Puts a removed entry back in its account. The reply has the entry and
  /// the account's new balance.
  ///
  /// Restoring it again has the same effect. After [deletedEntryLifetime]
  /// it fails with [LedgerErrorCode.invalidInput].
  Future<SavedEntry> restoreTransaction({required String entryId});

  /// The one category list, most recently used first.
  Future<List<Category>> listCategories();

  /// Adds a category, or returns the one with the same name (any upper or
  /// lower case). Both count as a use, so it moves to the top.
  Future<Category> createCategory({required String name});

  /// Gives a category a new name, and gives every entry with it (also the
  /// removed ones) the new name. The new name must not belong to another
  /// category. The category keeps its place in the list. Sending the same
  /// rename again has the same effect.
  Future<Category> renameCategory({
    required String name,
    required String newName,
  });

  /// Takes the name out of the list. Entries keep the name and show
  /// "Deleted category" until the same name is added again. Deleting a
  /// name that is not in the list has the same effect as deleting it.
  Future<void> deleteCategory({required String name});
}

/// How long a removed entry can be restored.
const deletedEntryLifetime = Duration(hours: 24);

/// 999,999,999,999.99 in cents. Stays exact in JavaScript numbers on web.
const maxAmountMinor = 99999999999999;

/// The longest category name.
const maxCategoryLength = 50;

/// The longest name of a person.
const maxPersonNameLength = 100;

class AccountList {
  const AccountList({required this.accounts});

  final List<AccountSummary> accounts;

  /// A copy with the balance that the server returned after a save.
  AccountList withBalance(String accountId, int balanceMinor) => AccountList(
    accounts: [
      for (final s in accounts)
        s.account.id == accountId ? s.copyWith(balanceMinor: balanceMinor) : s,
    ],
  );
}

/// One entry as shown in history.
class HistoryItem {
  const HistoryItem(
    this.entry, {
    this.categoryName,
    this.categoryDeleted = false,
  });

  final LedgerEntry entry;

  /// The category as the list spells it now. Null when the entry has no
  /// category or its category was deleted.
  final String? categoryName;

  /// The entry's category is no longer in the list.
  final bool categoryDeleted;
}

class AccountHistory {
  const AccountHistory({
    required this.summary,
    required this.entries,
    required this.undatedEntries,
    required this.months,
    required this.categoryTotals,
  });

  final AccountSummary summary;

  /// Dated entries, newest date first. Only the chosen period when one was
  /// asked for.
  final List<HistoryItem> entries;

  /// Entries with no recorded date ("Date not recorded").
  final List<HistoryItem> undatedEntries;

  /// Every `YYYY-MM` that has a dated entry, newest first.
  final List<String> months;

  /// Sent and received per category: for the chosen period, or for every
  /// entry (dated and undated) when no period was asked for.
  final List<CategoryTotal> categoryTotals;

  /// A copy with the balance that the server returned after a save.
  AccountHistory withBalance(int balanceMinor) => AccountHistory(
    summary: summary.copyWith(balanceMinor: balanceMinor),
    entries: entries,
    undatedEntries: undatedEntries,
    months: months,
    categoryTotals: categoryTotals,
  );
}

/// An entry in "recently deleted".
class DeletedEntry {
  const DeletedEntry({
    required this.item,
    required this.accountName,
    required this.deletedAt,
    required this.expiresAt,
  });

  final HistoryItem item;

  /// The person's name, for labels such as "You sent Rina".
  final String accountName;
  final DateTime deletedAt;

  /// From this time on, it is deleted for good and cannot be restored.
  final DateTime expiresAt;
}

/// A person in "recently deleted".
class DeletedAccount {
  const DeletedAccount({
    required this.summary,
    required this.entryCount,
    required this.deletedAt,
    required this.expiresAt,
  });

  /// The person and the balance when they were removed.
  final AccountSummary summary;

  /// How many entries come back with a restore.
  final int entryCount;
  final DateTime deletedAt;

  /// From this time on, the person and the entries are deleted for good.
  final DateTime expiresAt;
}

/// Result of the actions that change entries.
class SavedEntry {
  const SavedEntry({required this.entry, required this.balanceMinor});

  final LedgerEntry entry;

  /// The account's new balance, calculated by the server.
  final int balanceMinor;
}

enum LedgerErrorCode {
  /// HTTP 401: no valid session.
  notSignedIn,

  /// HTTP 403: the user may not do this.
  forbidden,

  /// HTTP 400: the input is not valid.
  invalidInput,

  /// No reply (timeout or network). The change may or may not be saved,
  /// so a retry must use the same request ID.
  noReply,
}

class LedgerException implements Exception {
  const LedgerException(this.code, this.message);

  final LedgerErrorCode code;

  /// Safe to show to the user.
  final String message;

  @override
  String toString() => 'LedgerException(${code.name}): $message';
}
