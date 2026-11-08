import 'package:uuid/uuid.dart';

import '../../models/account_summary.dart';
import '../../models/category.dart';
import '../../models/entry_kind.dart';
import '../../models/ledger_entry.dart';
import '../../models/tracked_account.dart';
import '../ledger_repository.dart';
import 'balance_rules.dart';
import 'local_store.dart';
import 'sample_data.dart';

/// Plays the `ledger` Edge Function on this device.
///
/// Like the server, it checks on every call that the owner is signed in,
/// checks the input, turns request IDs into stable record IDs, calculates
/// balances, and keeps the category list. ViewModels and views never do
/// these things themselves.
class LocalLedgerRepository implements LedgerRepository {
  LocalLedgerRepository({
    required this._store,
    required this._currentUserId,
    this._ownerUserId = ownerUserId,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// Fixed namespace for record IDs made from (user ID, request ID).
  /// The server must use the same one.
  static const idNamespace = '2f6b1c9e-6a7d-4f0e-9b8a-3c5d7e1f4a62';
  static const maxTextLength = 500;

  final LocalStore _store;
  final String? Function() _currentUserId;

  /// Plays the `OWNER_USER_ID` server secret.
  final String _ownerUserId;
  final DateTime Function() _now;

  /// Local test aid. When true, the next change is saved but its reply is
  /// lost, as after a timeout. Then it switches off again.
  bool loseNextReply = false;

  // --- People ---

  @override
  Future<AccountList> listAccounts() async {
    _authorize();
    final entries = _store.loadEntries();
    final accounts = _store.loadAccounts()..sort(_byName);
    return AccountList(
      accounts: [
        for (final a in accounts)
          AccountSummary(account: a, balanceMinor: balanceOf(a.id, entries)),
      ],
    );
  }

  @override
  Future<TrackedAccount> createAccount({
    required String displayName,
    required String requestId,
  }) async {
    final userId = _authorize();
    final name = displayName.trim();
    if (name.isEmpty) throw _invalid('Enter a name.');
    if (name.length > 100) throw _invalid('The name is too long.');
    _checkRequestId(requestId);

    final id = _stableId('account', userId, requestId);
    final accounts = _store.loadAccounts();
    final existing = accounts.where((a) => a.id == id).firstOrNull;
    if (existing != null) return _reply(existing);

    final account = TrackedAccount(id: id, displayName: name);
    await _store.saveAccounts([...accounts, account]);
    return _reply(account);
  }

  // --- Entries ---

  @override
  Future<AccountHistory> listTransactions({
    required String accountId,
    String? month,
    String? from,
    String? to,
  }) async {
    _authorize();
    final account = _requireAccount(accountId);
    if (month != null && !isValidIsoMonth(month)) {
      throw _invalid('The month must look like 2026-11.');
    }
    if ((from == null) != (to == null)) {
      throw _invalid('A date range needs a start and an end.');
    }
    if (from != null && to != null) {
      if (month != null) {
        throw _invalid('Ask for a month or a date range, not both.');
      }
      if (!isValidIsoDate(from) || !isValidIsoDate(to)) {
        throw _invalid('Dates must look like 2026-11-26.');
      }
      if (from.compareTo(to) > 0) {
        throw _invalid('The start date must not be after the end date.');
      }
    }
    final entries = _store.loadEntries();
    final categories = _store.loadCategories();
    final byKey = categoriesByKey(categories);
    final own = [
      for (final e in uniqueById(entries))
        if (e.accountId == account.id) e,
    ];

    final hasPeriod = month != null || from != null;
    // ISO dates sort like text, so a text compare is a date compare.
    bool inPeriod(LedgerEntry e) {
      final date = e.occurredOn;
      if (date == null) return false;
      if (month != null) return e.month == month;
      return date.compareTo(from!) >= 0 && date.compareTo(to!) <= 0;
    }

    final dated = [
      for (final e in own)
        if (e.occurredOn != null) _item(e, byKey),
    ]..sort(_newestDateFirst);
    final undated = [
      for (final e in own)
        if (e.occurredOn == null) _item(e, byKey),
    ]..sort((a, b) => b.entry.recordedAt.compareTo(a.entry.recordedAt));
    final months = {for (final i in dated) i.entry.month!}.toList()
      ..sort((a, b) => b.compareTo(a));
    final counted = hasPeriod ? own.where(inPeriod) : own;

    return AccountHistory(
      summary: AccountSummary(
        account: account,
        balanceMinor: balanceOf(account.id, entries),
      ),
      entries: [
        for (final i in dated)
          if (!hasPeriod || inPeriod(i.entry)) i,
      ],
      undatedEntries: undated,
      months: months,
      categoryTotals: categoryTotals(counted, categories),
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
    final userId = _authorize();
    final account = _requireAccount(accountId);
    _checkAmount(amountMinor);
    _checkDate(occurredOn);
    final note = _cleanText(detail);
    _checkRequestId(requestId);

    final id = _stableId('entry', userId, requestId);
    final entries = _store.loadEntries();
    final existing = entries.where((e) => e.id == id).firstOrNull;
    if (existing != null) {
      return _reply(
        SavedEntry(
          entry: existing,
          balanceMinor: balanceOf(account.id, entries),
        ),
      );
    }

    final categories = _store.loadCategories();
    final categoryName = _pickCategory(category, categories);
    final entry = LedgerEntry(
      id: id,
      accountId: account.id,
      kind: kind,
      amountMinor: amountMinor,
      balanceDeltaMinor: balanceDelta(kind, amountMinor),
      occurredOn: occurredOn,
      recordedAt: _now().toUtc(),
      recordedBy: userId,
      category: categoryName,
      detail: note,
    );
    final updated = [...entries, entry];
    await _store.saveEntries(updated);
    await _markUsed(categories, categoryName);
    return _reply(
      SavedEntry(entry: entry, balanceMinor: balanceOf(account.id, updated)),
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
    final userId = _authorize();
    final account = _requireAccount(accountId);
    _checkAmount(amountMinor);
    _checkDate(occurredOn);
    final note = _cleanText(detail);

    final entries = _store.loadEntries();
    final old = _findEntry(entries, account.id, entryId);
    if (old == null) throw _invalid('This entry is not in the account.');

    final categories = _store.loadCategories();
    final categoryName = _pickCategory(
      category,
      categories,
      unchanged: old.category,
    );
    final entry = LedgerEntry(
      id: old.id,
      accountId: old.accountId,
      kind: kind,
      amountMinor: amountMinor,
      balanceDeltaMinor: balanceDelta(kind, amountMinor),
      occurredOn: occurredOn,
      recordedAt: old.recordedAt,
      recordedBy: old.recordedBy,
      updatedAt: _now().toUtc(),
      updatedBy: userId,
      category: categoryName,
      detail: note,
      sourceRef: old.sourceRef,
    );
    // Copies of the same ID change too, so the entry still counts once.
    final updated = [for (final e in entries) e.id == old.id ? entry : e];
    await _store.saveEntries(updated);
    await _markUsed(categories, categoryName);
    return _reply(
      SavedEntry(entry: entry, balanceMinor: balanceOf(account.id, updated)),
    );
  }

  @override
  Future<SavedEntry> deleteTransaction({
    required String accountId,
    required String entryId,
  }) async {
    final userId = _authorize();
    final account = _requireAccount(accountId);

    final bin = await _openBin();
    final entries = _store.loadEntries();
    final entry = _findEntry(entries, account.id, entryId);

    if (entry == null) {
      // Removing it again has the same effect.
      final removed = bin
          .where((r) => r.entryId == entryId && r.accountId == account.id)
          .firstOrNull;
      if (removed == null) throw _invalid('This entry is not in the account.');
      return _reply(
        SavedEntry(
          entry: removed.entry,
          balanceMinor: balanceOf(account.id, entries),
        ),
      );
    }

    // Save the copy first, so a crash between the two saves loses nothing.
    await _store.saveDeleted([
      for (final r in bin)
        if (r.entryId != entryId) r,
      DeletedRecord(entry: entry, deletedAt: _now().toUtc(), deletedBy: userId),
    ]);
    final kept = [
      for (final e in entries)
        if (e.id != entryId) e,
    ];
    await _store.saveEntries(kept);
    return _reply(
      SavedEntry(entry: entry, balanceMinor: balanceOf(account.id, kept)),
    );
  }

  @override
  Future<List<DeletedEntry>> listDeletedTransactions() async {
    _authorize();
    final bin = await _openBin()
      ..sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
    final names = {for (final a in _store.loadAccounts()) a.id: a.displayName};
    final byKey = categoriesByKey(_store.loadCategories());
    return [
      for (final r in bin)
        DeletedEntry(
          item: _item(r.entry, byKey),
          accountName: names[r.accountId] ?? '',
          deletedAt: r.deletedAt,
          expiresAt: r.deletedAt.add(deletedEntryLifetime),
        ),
    ];
  }

  @override
  Future<SavedEntry> restoreTransaction({required String entryId}) async {
    _authorize();
    final bin = await _openBin();
    final entries = _store.loadEntries();
    final record = bin.where((r) => r.entryId == entryId).firstOrNull;

    if (record == null) {
      // Restoring it again has the same effect.
      final back = entries.where((e) => e.id == entryId).firstOrNull;
      if (back == null) throw _invalid('This entry was deleted for good.');
      final account = _requireAccount(back.accountId);
      return _reply(
        SavedEntry(entry: back, balanceMinor: balanceOf(account.id, entries)),
      );
    }

    final account = _requireAccount(record.accountId);
    // An entry that is already back (after a crash) is not added twice.
    final updated = entries.any((e) => e.id == entryId)
        ? entries
        : [...entries, record.entry];
    await _store.saveEntries(updated);
    await _store.saveDeleted([
      for (final r in bin)
        if (r.entryId != entryId) r,
    ]);
    return _reply(
      SavedEntry(
        entry: record.entry,
        balanceMinor: balanceOf(account.id, updated),
      ),
    );
  }

  // --- Categories ---

  @override
  Future<List<Category>> listCategories() async {
    _authorize();
    return _store.loadCategories()..sort(_recentFirst);
  }

  @override
  Future<Category> createCategory({required String name}) async {
    _authorize();
    final cleaned = name.trim();
    if (cleaned.isEmpty) throw _invalid('Enter a name for the category.');
    if (cleaned.length > maxCategoryLength) {
      throw _invalid('The name is too long.');
    }
    final categories = _store.loadCategories();
    final existing = categories
        .where((c) => c.key == categoryKey(cleaned))
        .firstOrNull;
    // The existing spelling stays, so "food" does not rename "Food".
    final category = Category(
      name: existing?.name ?? cleaned,
      lastUsedAt: _now().toUtc(),
    );
    await _store.saveCategories([
      for (final c in categories)
        if (c.key != category.key) c,
      category,
    ]);
    return _reply(category);
  }

  @override
  Future<void> deleteCategory({required String name}) async {
    _authorize();
    final key = categoryKey(name);
    final categories = _store.loadCategories();
    final kept = [
      for (final c in categories)
        if (c.key != key) c,
    ];
    if (kept.length != categories.length) await _store.saveCategories(kept);
    _checkReply();
  }

  // --- Access ---

  /// Only the owner may use the records. Returns the owner's user ID.
  String _authorize() {
    final userId = _currentUserId();
    if (userId == null) {
      throw const LedgerException(
        LedgerErrorCode.notSignedIn,
        'Please sign in again.',
      );
    }
    if (userId != _ownerUserId) {
      throw const LedgerException(
        LedgerErrorCode.forbidden,
        'This login has no access to these records.',
      );
    }
    return userId;
  }

  TrackedAccount _requireAccount(String accountId) {
    final account = _store
        .loadAccounts()
        .where((a) => a.id == accountId)
        .firstOrNull;
    if (account == null) throw _invalid('This person is not in the list.');
    return account;
  }

  // --- Input checks ---

  void _checkAmount(int amountMinor) {
    if (amountMinor <= 0) throw _invalid('Enter an amount above zero.');
    if (amountMinor > maxAmountMinor) {
      throw _invalid('The amount is too large.');
    }
  }

  void _checkDate(String? occurredOn) {
    if (occurredOn != null && !isValidIsoDate(occurredOn)) {
      throw _invalid('The date must be a real date like 2026-11-26.');
    }
  }

  void _checkRequestId(String requestId) {
    if (requestId.trim().isEmpty || requestId.length > 100) {
      throw _invalid('The request ID is missing.');
    }
  }

  String? _cleanText(String? text) {
    final cleaned = text?.trim();
    if (cleaned == null || cleaned.isEmpty) return null;
    if (cleaned.length > maxTextLength) throw _invalid('The text is too long.');
    return cleaned;
  }

  /// The category name to store: the list's spelling, or null for none.
  /// An edit may keep the entry's [unchanged] category, even when it was
  /// deleted from the list.
  String? _pickCategory(
    String? wanted,
    List<Category> categories, {
    String? unchanged,
  }) {
    final cleaned = wanted?.trim();
    if (cleaned == null || cleaned.isEmpty) return null;
    final key = categoryKey(cleaned);
    final match = categories.where((c) => c.key == key).firstOrNull;
    if (match != null) return match.name;
    if (unchanged != null && categoryKey(unchanged) == key) return unchanged;
    throw _invalid('Pick a category from the list.');
  }

  LedgerException _invalid(String message) =>
      LedgerException(LedgerErrorCode.invalidInput, message);

  // --- Records ---

  /// The same user and request ID always give the same record ID.
  String _stableId(String scope, String userId, String requestId) =>
      const Uuid().v5(idNamespace, '$scope:$userId:$requestId');

  void _checkReply() {
    if (loseNextReply) {
      loseNextReply = false;
      throw const LedgerException(
        LedgerErrorCode.noReply,
        'No reply from the server. Check the connection and try again.',
      );
    }
  }

  T _reply<T>(T value) {
    _checkReply();
    return value;
  }

  LedgerEntry? _findEntry(
    List<LedgerEntry> entries,
    String accountId,
    String entryId,
  ) => entries
      .where((e) => e.id == entryId && e.accountId == accountId)
      .firstOrNull;

  /// Moves a category to the top of the list. Does nothing for no category
  /// or for a deleted one.
  Future<void> _markUsed(List<Category> categories, String? name) async {
    if (name == null) return;
    final key = categoryKey(name);
    if (!categories.any((c) => c.key == key)) return;
    await _store.saveCategories([
      for (final c in categories)
        c.key == key ? Category(name: c.name, lastUsedAt: _now().toUtc()) : c,
    ]);
  }

  /// The removed entries that can still be restored. Older ones are
  /// deleted for good here, as a clean-up job on the server would do.
  Future<List<DeletedRecord>> _openBin() async {
    final now = _now();
    final all = _store.loadDeleted();
    final kept = [
      for (final r in all)
        if (now.isBefore(r.deletedAt.add(deletedEntryLifetime))) r,
    ];
    if (kept.length != all.length) await _store.saveDeleted(kept);
    return kept;
  }

  static HistoryItem _item(LedgerEntry entry, Map<String, Category> byKey) {
    final shown = resolveCategory(entry.category, byKey);
    return HistoryItem(
      entry,
      categoryName: shown?.name,
      categoryDeleted: shown?.deleted ?? false,
    );
  }

  static int _byName(TrackedAccount a, TrackedAccount b) =>
      a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());

  static int _recentFirst(Category a, Category b) {
    final byTime = b.lastUsedAt.compareTo(a.lastUsedAt);
    return byTime != 0 ? byTime : a.key.compareTo(b.key);
  }

  static int _newestDateFirst(HistoryItem a, HistoryItem b) {
    final byDate = b.entry.occurredOn!.compareTo(a.entry.occurredOn!);
    if (byDate != 0) return byDate;
    return b.entry.recordedAt.compareTo(a.entry.recordedAt);
  }
}
