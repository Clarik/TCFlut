import 'package:uuid/uuid.dart';

import '../../models/account_summary.dart';
import '../../models/category.dart';
import '../../models/entry_kind.dart';
import '../../models/ledger_entry.dart';
import '../../models/tracked_account.dart';
import '../ledger_repository.dart';
import 'balance_rules.dart';
import 'local_store.dart';
import 'report_rules.dart';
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
  static const maxTextLength = maxNoteLength;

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
    await _authorize();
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
    final userId = await _authorize();
    final name = _checkPersonName(displayName);
    _checkRequestId(requestId);

    final id = _stableId('account', userId, requestId);
    final accounts = _store.loadAccounts();
    final existing = accounts.where((a) => a.id == id).firstOrNull;
    if (existing != null) return _reply(existing);
    if (_store.loadDeletedAccounts().any((r) => r.accountId == id)) {
      throw _invalid('This person was removed. Restore them instead.');
    }
    _checkNameFree(name, accounts);

    final account = TrackedAccount(id: id, displayName: name);
    await _store.saveAccounts([...accounts, account]);
    return _reply(account);
  }

  @override
  Future<TrackedAccount> updateAccount({
    required String accountId,
    required String displayName,
  }) async {
    await _authorize();
    final name = _checkPersonName(displayName);
    final account = _requireAccount(accountId);
    if (account.displayName == name) return _reply(account);
    _checkNameFree(name, _store.loadAccounts(), except: account.id);
    final renamed = TrackedAccount(id: account.id, displayName: name);
    await _store.saveAccounts([
      for (final a in _store.loadAccounts()) a.id == account.id ? renamed : a,
    ]);
    return _reply(renamed);
  }

  @override
  Future<TrackedAccount> deleteAccount({required String accountId}) async {
    final userId = await _authorize();
    final bin = await _openBin();
    final accounts = _store.loadAccounts();
    final account = accounts.where((a) => a.id == accountId).firstOrNull;

    if (account == null) {
      // Removing again has the same effect.
      final removed = bin.accounts
          .where((r) => r.accountId == accountId)
          .firstOrNull;
      if (removed == null) throw _invalid('This person is not in the list.');
      return _reply(removed.account);
    }

    // The entries stay in their tab, hidden while the person is removed.
    // Save the copy first, so a crash between the two saves loses nothing.
    await _store.saveDeletedAccounts([
      for (final r in bin.accounts)
        if (r.accountId != accountId) r,
      DeletedAccountRecord(
        account: account,
        deletedAt: _now().toUtc(),
        deletedBy: userId,
      ),
    ]);
    await _store.saveAccounts([
      for (final a in accounts)
        if (a.id != accountId) a,
    ]);
    return _reply(account);
  }

  @override
  Future<List<DeletedAccount>> listDeletedAccounts() async {
    await _authorize();
    final bin = await _openBin();
    final entries = _store.loadEntries();
    final counts = <String, int>{};
    for (final e in uniqueById(entries)) {
      counts[e.accountId] = (counts[e.accountId] ?? 0) + 1;
    }
    final records = [...bin.accounts]
      ..sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
    return [
      for (final r in records)
        DeletedAccount(
          summary: AccountSummary(
            account: r.account,
            balanceMinor: balanceOf(r.accountId, entries),
          ),
          entryCount: counts[r.accountId] ?? 0,
          deletedAt: r.deletedAt,
          expiresAt: r.deletedAt.add(deletedEntryLifetime),
        ),
    ];
  }

  @override
  Future<TrackedAccount> restoreAccount({required String accountId}) async {
    await _authorize();
    final bin = await _openBin();
    final accounts = _store.loadAccounts();
    final record = bin.accounts
        .where((r) => r.accountId == accountId)
        .firstOrNull;

    if (record == null) {
      // Restoring again has the same effect.
      final back = accounts.where((a) => a.id == accountId).firstOrNull;
      if (back == null) throw _invalid('This person was deleted for good.');
      return _reply(back);
    }

    // A person who is already back (after a crash) is not added twice.
    if (!accounts.any((a) => a.id == accountId)) {
      _checkNameFree(record.account.displayName, accounts);
      await _store.saveAccounts([...accounts, record.account]);
    }
    await _store.saveDeletedAccounts([
      for (final r in bin.accounts)
        if (r.accountId != accountId) r,
    ]);
    return _reply(record.account);
  }

  // --- Entries ---

  @override
  Future<AccountHistory> listTransactions({
    required String accountId,
    String? month,
    String? from,
    String? to,
  }) async {
    await _authorize();
    final account = _requireAccount(accountId);
    if (month != null && !isValidIsoMonth(month)) {
      throw _invalid('The month must look like 2026-11.');
    }
    _checkRange(from, to);
    if (from != null && month != null) {
      throw _invalid('Ask for a month or a date range, not both.');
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
    ]..sort((a, b) => compareInDay(a.entry, b.entry));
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
    bool settlement = false,
  }) async {
    final userId = await _authorize();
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
      settlement: settlement,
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
    final userId = await _authorize();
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
      settlement: old.settlement,
      // A new date puts the entry at the top of its new day.
      position: occurredOn == old.occurredOn ? old.position : null,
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
  Future<void> reorderDay({
    required String accountId,
    required String? occurredOn,
    required List<String> entryIds,
  }) async {
    await _authorize();
    final account = _requireAccount(accountId);
    _checkDate(occurredOn);

    final entries = _store.loadEntries();
    final dayIds = {
      for (final e in entries)
        if (e.accountId == account.id && e.occurredOn == occurredOn) e.id,
    };
    final place = {for (final (i, id) in entryIds.indexed) id: i};
    // The list on the screen is out of date, for example after a change in
    // another tab: refuse, so the screen loads what is there now.
    if (place.length != entryIds.length ||
        place.length != dayIds.length ||
        !dayIds.every(place.containsKey)) {
      throw _invalid('The entries of this day changed. Try again.');
    }
    // Copies of the same ID move too, so they stay the same.
    await _store.saveEntries([
      for (final e in entries)
        if (e.accountId == account.id && place[e.id] != null)
          e.withPosition(place[e.id])
        else
          e,
    ]);
    _checkReply();
  }

  @override
  Future<SavedEntry> deleteTransaction({
    required String accountId,
    required String entryId,
  }) async {
    final userId = await _authorize();
    final account = _requireAccount(accountId);

    final bin = (await _openBin()).entries;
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
    await _authorize();
    final bin = [...(await _openBin()).entries]
      ..sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
    final names = {for (final a in _store.loadAccounts()) a.id: a.displayName};
    final byKey = categoriesByKey(_store.loadCategories());
    return [
      // An entry of a removed person comes back with the person, so it is
      // not listed on its own.
      for (final r in bin)
        if (names[r.accountId] case final name?)
          DeletedEntry(
            item: _item(r.entry, byKey),
            accountName: name,
            deletedAt: r.deletedAt,
            expiresAt: r.deletedAt.add(deletedEntryLifetime),
          ),
    ];
  }

  @override
  Future<SavedEntry> restoreTransaction({required String entryId}) async {
    await _authorize();
    final bin = (await _openBin()).entries;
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
    // Back at the top of its day, as a new entry would be.
    final updated = entries.any((e) => e.id == entryId)
        ? entries
        : [...entries, record.entry.withPosition(null)];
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
    await _authorize();
    return _store.loadCategories()..sort(_recentFirst);
  }

  @override
  Future<Category> createCategory({required String name}) async {
    await _authorize();
    final cleaned = _checkCategoryName(name);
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
  Future<Category> renameCategory({
    required String name,
    required String newName,
  }) async {
    await _authorize();
    final cleaned = _checkCategoryName(newName);
    final categories = _store.loadCategories();
    final oldKey = categoryKey(name);
    final newKey = categoryKey(cleaned);
    final old = categories.where((c) => c.key == oldKey).firstOrNull;
    final taken = categories.where((c) => c.key == newKey).firstOrNull;

    if (old == null) {
      // Renaming again has the same effect.
      if (taken != null) return _reply(taken);
      throw _invalid('This category is not in the list.');
    }
    if (taken != null && taken.key != old.key) {
      throw _invalid('There is already a category with this name.');
    }
    if (old.name == cleaned) return _reply(old);

    // The entries first: if the list is not saved after them, a retry
    // still finds the old name in the list and finishes the job.
    LedgerEntry rename(LedgerEntry e) =>
        e.category != null && categoryKey(e.category!) == oldKey
        ? e.withCategory(cleaned)
        : e;
    final entries = _store.loadEntries();
    if (entries.any((e) => rename(e) != e)) {
      await _store.saveEntries(entries.map(rename).toList());
    }
    final bin = _store.loadDeleted();
    if (bin.any((r) => rename(r.entry) != r.entry)) {
      await _store.saveDeleted([
        for (final r in bin)
          DeletedRecord(
            entry: rename(r.entry),
            deletedAt: r.deletedAt,
            deletedBy: r.deletedBy,
          ),
      ]);
    }
    // It keeps its place in the list: a rename is not a use.
    final renamed = Category(name: cleaned, lastUsedAt: old.lastUsedAt);
    await _store.saveCategories([
      for (final c in categories) c.key == oldKey ? renamed : c,
    ]);
    return _reply(renamed);
  }

  @override
  Future<void> deleteCategory({required String name}) async {
    await _authorize();
    final key = categoryKey(name);
    final categories = _store.loadCategories();
    final kept = [
      for (final c in categories)
        if (c.key != key) c,
    ];
    if (kept.length != categories.length) await _store.saveCategories(kept);
    _checkReply();
  }

  // --- Search and reports ---

  @override
  Future<SearchResult> searchTransactions(EntrySearch search) async {
    await _authorize();
    _checkRange(search.from, search.to);
    if (search.text.length > maxTextLength) {
      throw _invalid('The search text is too long.');
    }
    final names = {for (final a in _store.loadAccounts()) a.id: a.displayName};
    final accountId = search.accountId;
    if (accountId != null && !names.containsKey(accountId)) {
      throw _invalid('This person is not in the list.');
    }
    final from = search.from;
    final to = search.to;
    final byKey = categoriesByKey(_store.loadCategories());

    final hits = <SearchHit>[];
    var sent = 0;
    var received = 0;
    for (final e in uniqueById(_store.loadEntries())) {
      // Entries of a removed person are hidden until they come back.
      final name = names[e.accountId];
      if (name == null) continue;
      if (accountId != null && e.accountId != accountId) continue;
      if (search.kind != null && e.kind != search.kind) continue;
      if (from != null && to != null) {
        final date = e.occurredOn;
        if (date == null) continue;
        if (date.compareTo(from) < 0 || date.compareTo(to) > 0) continue;
      }
      final item = _item(e, byKey);
      if (!_matchesCategory(search.category, item)) continue;
      if (!matchesText(
        search.text,
        e,
        personName: name,
        categoryName: item.categoryName,
      )) {
        continue;
      }
      hits.add(SearchHit(item: item, accountName: name));
      if (e.kind == EntryKind.sent) {
        sent += e.amountMinor;
      } else {
        received += e.amountMinor;
      }
    }
    hits.sort((a, b) {
      final dateA = a.item.entry.occurredOn;
      final dateB = b.item.entry.occurredOn;
      if (dateA != null && dateB != null) {
        return _newestDateFirst(a.item, b.item);
      }
      if (dateA != null) return -1;
      if (dateB != null) return 1;
      return compareInDay(a.item.entry, b.item.entry);
    });
    return SearchResult(hits: hits, sentMinor: sent, receivedMinor: received);
  }

  @override
  Future<Report> getReport({
    String? accountId,
    String? from,
    String? to,
  }) async {
    await _authorize();
    _checkRange(from, to);
    final accounts = _store.loadAccounts()..sort(_byName);
    if (accountId != null && !accounts.any((a) => a.id == accountId)) {
      throw _invalid('This person is not in the list.');
    }
    final active = {for (final a in accounts) a.id};
    final scope = [
      for (final e in uniqueById(_store.loadEntries()))
        if (active.contains(e.accountId) &&
            (accountId == null || e.accountId == accountId))
          e,
    ];
    final hasPeriod = from != null && to != null;
    bool inPeriod(LedgerEntry e) {
      final date = e.occurredOn;
      if (date == null) return false;
      return !hasPeriod ||
          (date.compareTo(from) >= 0 && date.compareTo(to) <= 0);
    }

    final dated = scope.where(inPeriod).toList();
    // With a period only its dated entries count. For all time, all do.
    final counted = hasPeriod ? dated : scope;
    final monthsWithEntries = [for (final e in dated) e.month!]..sort();
    final months = hasPeriod
        ? monthsBetween(from.substring(0, 7), to.substring(0, 7))
        : monthsWithEntries.isEmpty
        ? const <String>[]
        : monthsBetween(monthsWithEntries.first, monthsWithEntries.last);
    final series = balanceSeries(scope, from: from, to: to);

    var sent = 0;
    var received = 0;
    for (final e in counted) {
      if (e.kind == EntryKind.sent) {
        sent += e.amountMinor;
      } else {
        received += e.amountMinor;
      }
    }
    return Report(
      accountId: accountId,
      from: from,
      to: to,
      sentMinor: sent,
      receivedMinor: received,
      undatedCount: scope.where((e) => e.occurredOn == null).length,
      months: monthTotals(dated, months),
      categories: categoryTotals(counted, _store.loadCategories()),
      people: accountId == null ? personTotals(counted, accounts) : const [],
      startBalanceMinor: series.start,
      balance: series.points,
    );
  }

  static bool _matchesCategory(CategoryFilter? filter, HistoryItem item) =>
      switch (filter) {
        null => true,
        CategoryFilter(group: CategoryGroup.none) =>
          item.categoryName == null && !item.categoryDeleted,
        CategoryFilter(group: CategoryGroup.deleted) => item.categoryDeleted,
        CategoryFilter(group: CategoryGroup.named, :final name) =>
          item.categoryName != null &&
              categoryKey(item.categoryName!) == categoryKey(name ?? ''),
      };

  // --- Access ---

  /// Only the owner may use the records. Returns the owner's user ID.
  /// Every action starts here. It reads the saved data again first: on the
  /// web another tab may have changed it, and working on an old copy would
  /// write over that tab's changes.
  Future<String> _authorize() async {
    await _store.reload();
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

  /// The trimmed name of a person.
  String _checkPersonName(String displayName) {
    final name = displayName.trim();
    if (name.isEmpty) throw _invalid('Enter a name.');
    if (name.length > maxPersonNameLength) {
      throw _invalid('The name is too long.');
    }
    return name;
  }

  /// Two people may not have the same name. Upper and lower case do not
  /// count, so "mom" is taken when there is a "Mom". [except] is the person
  /// being renamed.
  void _checkNameFree(
    String name,
    List<TrackedAccount> accounts, {
    String? except,
  }) {
    if (personWithName(accounts, name, except: except) != null) {
      throw _invalid('There is already a person called $name.');
    }
  }

  /// The trimmed name of a category.
  String _checkCategoryName(String name) {
    final cleaned = name.trim();
    if (cleaned.isEmpty) throw _invalid('Enter a name for the category.');
    if (cleaned.length > maxCategoryLength) {
      throw _invalid('The name is too long.');
    }
    return cleaned;
  }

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

  /// A date range needs both ends, real dates, and the start first.
  void _checkRange(String? from, String? to) {
    if ((from == null) != (to == null)) {
      throw _invalid('A date range needs a start and an end.');
    }
    if (from == null || to == null) return;
    if (!isValidIsoDate(from) || !isValidIsoDate(to)) {
      throw _invalid('Dates must look like 2026-11-26.');
    }
    if (from.compareTo(to) > 0) {
      throw _invalid('The start date must not be after the end date.');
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

  /// The removed entries and people that can still be restored. Older
  /// ones are deleted for good here, as a clean-up job on the server would
  /// do. A person goes with all their entries, also the removed ones.
  Future<({List<DeletedRecord> entries, List<DeletedAccountRecord> accounts})>
  _openBin() async {
    final now = _now();
    bool alive(DateTime deletedAt) =>
        now.isBefore(deletedAt.add(deletedEntryLifetime));

    final allAccounts = _store.loadDeletedAccounts();
    final accounts = [
      for (final r in allAccounts)
        if (alive(r.deletedAt)) r,
    ];
    final gone = {
      for (final r in allAccounts)
        if (!alive(r.deletedAt)) r.accountId,
    };
    final allEntries = _store.loadDeleted();
    final entries = [
      for (final r in allEntries)
        if (alive(r.deletedAt) && !gone.contains(r.accountId)) r,
    ];

    // The entries first, then the people: after a crash in between, the
    // expired person is still there and the next call finishes the job.
    if (gone.isNotEmpty) {
      final rows = _store.loadEntries();
      final kept = [
        for (final e in rows)
          if (!gone.contains(e.accountId)) e,
      ];
      if (kept.length != rows.length) await _store.saveEntries(kept);
    }
    if (entries.length != allEntries.length) {
      await _store.saveDeleted(entries);
    }
    if (accounts.length != allAccounts.length) {
      await _store.saveDeletedAccounts(accounts);
    }
    return (entries: entries, accounts: accounts);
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
    return compareInDay(a.entry, b.entry);
  }
}
