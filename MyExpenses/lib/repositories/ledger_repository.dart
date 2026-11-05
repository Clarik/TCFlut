import '../models/account_summary.dart';
import '../models/entry_kind.dart';
import '../models/ledger_entry.dart';
import '../models/tracked_account.dart';

/// The actions of the `ledger` API.
///
/// Local mode: `LocalLedgerRepository` plays the server.
/// Remote mode (later): calls the Supabase `ledger` Edge Function.
///
/// Every action throws [LedgerException] on failure.
abstract interface class LedgerRepository {
  /// The accounts the signed-in user can see, with their summaries.
  Future<AccountList> listAccounts();

  /// Owner only. Repeating [requestId] returns the same account.
  Future<TrackedAccount> createAccount({
    required String displayName,
    required String requestId,
  });

  /// History, balance, and undated entries of one account.
  /// [month] is `YYYY-MM` and limits the dated entries.
  Future<AccountHistory> listTransactions({
    required String accountId,
    String? month,
  });

  /// Repeating [requestId] returns the saved entry and counts it once.
  Future<SavedEntry> createTransaction({
    required String accountId,
    required EntryKind kind,
    required int amountMinor,
    required String requestId,
    String? occurredOn,
    String? category,
    String? detail,
  });

  /// Owner only. Voiding an entry again has the same effect.
  Future<SavedEntry> voidTransaction({
    required String accountId,
    required String entryId,
    required String requestId,
  });

  /// Owner only. Takes an entry (and its void row) out of the account and
  /// keeps it in "recently deleted" for [deletedEntryLifetime]. The reply
  /// has the removed entry and the account's new balance.
  ///
  /// Removing it again has the same effect, so it needs no request ID.
  Future<SavedEntry> deleteTransaction({
    required String accountId,
    required String entryId,
  });

  /// Owner only. Entries removed in the last [deletedEntryLifetime],
  /// newest first. Older ones are deleted for good.
  Future<List<DeletedEntry>> listDeletedTransactions();

  /// Owner only. Puts a removed entry back in its account. The reply has
  /// the entry and the account's new balance.
  ///
  /// Restoring it again has the same effect. After [deletedEntryLifetime]
  /// it fails with [LedgerErrorCode.invalidInput].
  Future<SavedEntry> restoreTransaction({required String entryId});
}

/// How long a removed entry can be restored.
const deletedEntryLifetime = Duration(hours: 24);

enum ViewerRole { owner, member }

class AccountList {
  const AccountList({
    required this.role,
    required this.ownerName,
    required this.accounts,
    required this.recentEntries,
  });

  final ViewerRole role;

  /// Used for labels on a member's screen, such as "You owe Rik".
  final String ownerName;
  final List<AccountSummary> accounts;
  final List<HistoryItem> recentEntries;

  /// A copy with the balance that the server returned after a save.
  AccountList withBalance(String accountId, int balanceMinor) => AccountList(
    role: role,
    ownerName: ownerName,
    accounts: [
      for (final s in accounts)
        s.account.id == accountId ? s.copyWith(balanceMinor: balanceMinor) : s,
    ],
    recentEntries: recentEntries,
  );
}

/// One entry as shown in history.
class HistoryItem {
  const HistoryItem(this.entry, {this.voided = false});

  final LedgerEntry entry;

  /// The owner voided it. It is left out of balances and spending.
  final bool voided;
}

class AccountHistory {
  const AccountHistory({
    required this.summary,
    required this.entries,
    required this.undatedEntries,
    required this.months,
    required this.monthlySpendingMinor,
    required this.undatedSpendingMinor,
  });

  final AccountSummary summary;

  /// Dated entries, newest first. Only [month] when one was asked for.
  final List<HistoryItem> entries;

  /// Entries with no recorded date ("Date not recorded").
  final List<HistoryItem> undatedEntries;

  /// Every `YYYY-MM` that has a dated entry, newest first.
  final List<String> months;

  /// Spending per `YYYY-MM`, newest first. Undated spending is apart.
  final Map<String, int> monthlySpendingMinor;
  final int undatedSpendingMinor;

  /// A copy with the balance that the server returned after a save.
  AccountHistory withBalance(int balanceMinor) => AccountHistory(
    summary: summary.copyWith(balanceMinor: balanceMinor),
    entries: entries,
    undatedEntries: undatedEntries,
    months: months,
    monthlySpendingMinor: monthlySpendingMinor,
    undatedSpendingMinor: undatedSpendingMinor,
  );
}

/// An entry in "recently deleted".
class DeletedEntry {
  const DeletedEntry({
    required this.item,
    required this.deletedAt,
    required this.expiresAt,
  });

  /// The entry as it was in history, with its Voided mark.
  final HistoryItem item;
  final DateTime deletedAt;

  /// From this time on, it is deleted for good and cannot be restored.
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
