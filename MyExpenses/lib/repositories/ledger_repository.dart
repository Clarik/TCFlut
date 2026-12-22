import 'package:flutter/foundation.dart' show immutable;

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
  /// [settlement] marks the payment recorded by Settle.
  Future<SavedEntry> createTransaction({
    required String accountId,
    required EntryKind kind,
    required int amountMinor,
    required String requestId,
    String? occurredOn,
    String? category,
    String? detail,
    bool settlement = false,
  });

  /// Changes an entry in place and keeps its ID. Every field is replaced,
  /// so sending the same edit again has the same effect. A new date puts the
  /// entry at the top of its new day. [category] must be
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

  /// Saves the order of one day of a person's entries. [entryIds] must be
  /// exactly that day's entries, top first; [occurredOn] is null for the
  /// undated entries. Anything else fails with [LedgerErrorCode.invalidInput].
  /// Sending the same order again has the same effect.
  Future<void> reorderDay({
    required String accountId,
    required String? occurredOn,
    required List<String> entryIds,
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

  // --- Search and reports (read only) ---

  /// The entries of every person in the list that match every filter in
  /// [search], newest date first, then the undated ones (newest recorded
  /// first), with what was sent and received in them.
  Future<SearchResult> searchTransactions(EntrySearch search);

  /// Totals and chart data for everyone, or for one person ([accountId]).
  /// [from] and [to] (`YYYY-MM-DD`, both days included) limit it to a
  /// period; give both or neither. Without a period, every entry counts.
  Future<Report> getReport({String? accountId, String? from, String? to});
}

/// How long a removed entry can be restored.
const deletedEntryLifetime = Duration(hours: 24);

/// 999,999,999,999.99 in cents. Stays exact in JavaScript numbers on web.
const maxAmountMinor = 99999999999999;

/// The longest category name.
const maxCategoryLength = 50;

/// The longest name of a person.
const maxPersonNameLength = 100;

/// The longest note, and the longest search text.
const maxNoteLength = 500;

/// Two people may not share a name. Names match without spaces at the ends
/// and without upper or lower case: "Mom" and " mom" are the same name.
String personNameKey(String name) => name.trim().toLowerCase();

/// The person in [accounts] other than [except] who has [name], if any.
TrackedAccount? personWithName(
  Iterable<TrackedAccount> accounts,
  String name, {
  String? except,
}) {
  final key = personNameKey(name);
  for (final a in accounts) {
    if (a.id != except && personNameKey(a.displayName) == key) return a;
  }
  return null;
}

class AccountList {
  const AccountList({required this.accounts});

  final List<AccountSummary> accounts;

  /// What all people who owe you owe together. Zero or more.
  int get owedToYouMinor => accounts.fold(
    0,
    (sum, s) => s.balanceMinor > 0 ? sum + s.balanceMinor : sum,
  );

  /// What you owe all people together, as a positive number.
  int get youOweMinor => accounts.fold(
    0,
    (sum, s) => s.balanceMinor < 0 ? sum - s.balanceMinor : sum,
  );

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

/// Which category an entry search looks for.
@immutable
class CategoryFilter {
  const CategoryFilter.named(String this.name) : group = CategoryGroup.named;
  const CategoryFilter.none() : group = CategoryGroup.none, name = null;
  const CategoryFilter.deleted() : group = CategoryGroup.deleted, name = null;

  final CategoryGroup group;

  /// Set only for [CategoryGroup.named]. Matches without upper or lower
  /// case.
  final String? name;

  /// Whether [item] is in this category.
  bool matches(HistoryItem item) => switch (group) {
    CategoryGroup.none => item.categoryName == null && !item.categoryDeleted,
    CategoryGroup.deleted => item.categoryDeleted,
    CategoryGroup.named =>
      item.categoryName != null &&
          categoryKey(item.categoryName!) == categoryKey(name!),
  };

  @override
  bool operator ==(Object other) =>
      other is CategoryFilter &&
      other.group == group &&
      (name == null
          ? other.name == null
          : categoryKey(name!) == categoryKey(other.name ?? ''));

  @override
  int get hashCode =>
      Object.hash(group, name == null ? null : categoryKey(name!));
}

/// What [LedgerRepository.searchTransactions] looks for. Every filter that
/// is set must match. With no filter at all, every entry matches.
@immutable
class EntrySearch {
  const EntrySearch({
    this.text = '',
    this.accountId,
    this.category,
    this.kind,
    this.from,
    this.to,
  });

  /// Words to find. Each word must be in the note, the category, the
  /// person's name, or (digits only) the amount.
  final String text;
  final String? accountId;
  final CategoryFilter? category;

  /// Only "you sent" or only "they sent you".
  final EntryKind? kind;

  /// A date range, `YYYY-MM-DD`, both days included. Give both or neither.
  /// With a range, undated entries do not match.
  final String? from;
  final String? to;

  bool get hasFilters =>
      text.trim().isNotEmpty ||
      accountId != null ||
      category != null ||
      kind != null ||
      from != null;

  @override
  bool operator ==(Object other) =>
      other is EntrySearch &&
      other.text == text &&
      other.accountId == accountId &&
      other.category == category &&
      other.kind == kind &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(text, accountId, category, kind, from, to);
}

/// One entry found by a search.
class SearchHit {
  const SearchHit({required this.item, required this.accountName});

  final HistoryItem item;

  /// The person's name, for labels such as "You sent Rina".
  final String accountName;
}

class SearchResult {
  const SearchResult({
    required this.hits,
    required this.sentMinor,
    required this.receivedMinor,
  });

  final List<SearchHit> hits;

  /// What you sent and what you received in [hits].
  final int sentMinor;
  final int receivedMinor;
}

/// What was sent and received in one month.
class MonthTotal {
  const MonthTotal({
    required this.month,
    required this.sentMinor,
    required this.receivedMinor,
  });

  /// `YYYY-MM`.
  final String month;
  final int sentMinor;
  final int receivedMinor;

  @override
  bool operator ==(Object other) =>
      other is MonthTotal &&
      other.month == month &&
      other.sentMinor == sentMinor &&
      other.receivedMinor == receivedMinor;

  @override
  int get hashCode => Object.hash(month, sentMinor, receivedMinor);

  @override
  String toString() => 'MonthTotal($month, $sentMinor, $receivedMinor)';
}

/// What you sent to and received from one person.
class PersonTotal {
  const PersonTotal({
    required this.account,
    required this.sentMinor,
    required this.receivedMinor,
  });

  final TrackedAccount account;
  final int sentMinor;
  final int receivedMinor;
}

/// The balance at the end of a day with entries.
class BalancePoint {
  const BalancePoint({required this.date, required this.balanceMinor});

  /// `YYYY-MM-DD`.
  final String date;

  /// Positive: they owe you. Negative: you owe them. For everyone, it is
  /// what people owe you minus what you owe.
  final int balanceMinor;

  @override
  bool operator ==(Object other) =>
      other is BalancePoint &&
      other.date == date &&
      other.balanceMinor == balanceMinor;

  @override
  int get hashCode => Object.hash(date, balanceMinor);

  @override
  String toString() => 'BalancePoint($date, $balanceMinor)';
}

/// Totals and chart data for a period, from [LedgerRepository.getReport].
class Report {
  const Report({
    this.accountId,
    this.from,
    this.to,
    required this.sentMinor,
    required this.receivedMinor,
    required this.undatedCount,
    required this.months,
    required this.categories,
    required this.people,
    required this.startBalanceMinor,
    required this.balance,
  });

  /// The person, or null for everyone.
  final String? accountId;

  /// The period asked for, or null for all time.
  final String? from;
  final String? to;

  /// What you sent and received in the period. For all time, the undated
  /// entries count too.
  final int sentMinor;
  final int receivedMinor;

  /// Entries with no date. With a period they do not count at all. For
  /// all time they count in the totals, but not in [months] or [balance].
  final int undatedCount;

  /// Every month of the period, also empty ones, oldest first. For all
  /// time: from the first to the last month with a dated entry.
  final List<MonthTotal> months;

  /// Sent and received per category, as in the history.
  final List<CategoryTotal> categories;

  /// Sent and received per person, largest first. Empty for one person.
  final List<PersonTotal> people;

  /// The balance before the first point: from undated entries and from
  /// entries dated before the period.
  final int startBalanceMinor;

  /// One point per day with entries in the period, oldest first.
  final List<BalancePoint> balance;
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

  /// The change could not be stored: on this device, its storage for the
  /// app is full (local mode); the server would answer HTTP 507. A save
  /// of several lists may have stored part of it, so a retry must use the
  /// same request ID.
  storageFull,
}

class LedgerException implements Exception {
  const LedgerException(this.code, this.message);

  final LedgerErrorCode code;

  /// Safe to show to the user.
  final String message;

  @override
  String toString() => 'LedgerException(${code.name}): $message';
}
