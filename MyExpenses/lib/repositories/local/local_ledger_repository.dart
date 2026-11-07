import 'package:uuid/uuid.dart';

import '../../models/account_summary.dart';
import '../../models/entry_kind.dart';
import '../../models/ledger_entry.dart';
import '../../models/tracked_account.dart';
import '../ledger_repository.dart';
import 'balance_rules.dart';
import 'local_store.dart';
import 'sample_data.dart';

/// Plays the `ledger` Edge Function on this device.
///
/// Like the server, it checks the session and the access list on every call,
/// checks the input, turns request IDs into stable record IDs, and calculates
/// balances. ViewModels and views never do these things themselves.
class LocalLedgerRepository implements LedgerRepository {
  LocalLedgerRepository({
    required this._store,
    required this._currentUserId,
    this._access = accountAccess,
    this._users = testUsers,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// Fixed namespace for record IDs made from (user ID, request ID).
  /// The server must use the same one.
  static const idNamespace = '2f6b1c9e-6a7d-4f0e-9b8a-3c5d7e1f4a62';

  /// 999,999,999,999.99 in cents. Stays exact in JavaScript numbers on web.
  static const maxAmountMinor = 99999999999999;
  static const maxTextLength = 500;

  final LocalStore _store;
  final String? Function() _currentUserId;
  final Map<String, Map<String, Object>> _access;
  final List<TestUser> _users;
  final DateTime Function() _now;

  /// Local test aid. When true, the next write is saved but its reply is
  /// lost, as after a timeout. Then it switches off again.
  bool loseNextReply = false;

  @override
  Future<AccountList> listAccounts() async {
    final viewer = _authorize();
    await _openBin();
    final entries = _store.loadEntries();
    final visible =
        _store.loadAccounts().where((a) => viewer.canUse(a)).toList()
          ..sort(_personalFirstThenByName);
    final visibleIds = {for (final a in visible) a.id};
    final recent = _historyItems(
      entries,
      (e) => visibleIds.contains(e.accountId),
    )..sort((a, b) => b.entry.recordedAt.compareTo(a.entry.recordedAt));
    return AccountList(
      role: viewer.role,
      ownerName: _ownerName(),
      accounts: [for (final a in visible) _summary(a, entries)],
      recentEntries: recent.take(8).toList(),
    );
  }

  @override
  Future<TrackedAccount> createAccount({
    required String displayName,
    required String requestId,
  }) async {
    final viewer = _authorize();
    _requireOwner(viewer, 'Only the owner can add accounts.');
    final name = displayName.trim();
    if (name.isEmpty) throw _invalid('Enter a name for the account.');
    if (name.length > 100) throw _invalid('The name is too long.');
    _checkRequestId(requestId);

    final id = _stableId('account', viewer.userId, requestId);
    final accounts = _store.loadAccounts();
    final existing = accounts.where((a) => a.id == id);
    if (existing.isNotEmpty) return _reply(existing.first);

    final account = TrackedAccount(
      id: id,
      displayName: name,
      kind: AccountKind.party,
    );
    await _store.saveAccounts([...accounts, account]);
    return _reply(account);
  }

  @override
  Future<AccountHistory> listTransactions({
    required String accountId,
    String? month,
  }) async {
    final viewer = _authorize();
    final account = _requireAccount(viewer, accountId);
    if (month != null && !isValidIsoMonth(month)) {
      throw _invalid('The month must look like 2026-11.');
    }
    final entries = _store.loadEntries();
    final totals = totalsFor(account, entries);
    final shown = _historyItems(entries, (e) => _belongsToHistory(account, e));

    final dated = shown.where((i) => i.entry.occurredOn != null).toList()
      ..sort(_newestDateFirst);
    final undated = shown.where((i) => i.entry.occurredOn == null).toList()
      ..sort((a, b) => b.entry.recordedAt.compareTo(a.entry.recordedAt));
    final months = {for (final i in dated) i.entry.month!}.toList()
      ..sort((a, b) => b.compareTo(a));

    return AccountHistory(
      summary: _summaryFromTotals(account, totals),
      entries: [
        for (final i in dated)
          if (month == null || i.entry.month == month) i,
      ],
      undatedEntries: undated,
      months: months,
      monthlySpendingMinor: totals.monthlySpendingMinor,
      undatedSpendingMinor: totals.undatedSpendingMinor,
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
    final viewer = _authorize();
    final account = _requireAccount(viewer, accountId);
    if (viewer.role == ViewerRole.member &&
        kind != EntryKind.spentFromAdvance) {
      throw const LedgerException(
        LedgerErrorCode.forbidden,
        'You can only add spending from an advance.',
      );
    }
    _checkKindFitsAccount(kind, account);
    if (amountMinor <= 0) throw _invalid('Enter an amount above zero.');
    if (amountMinor > maxAmountMinor) {
      throw _invalid('The amount is too large.');
    }
    if (occurredOn != null && !isValidIsoDate(occurredOn)) {
      throw _invalid('The date must be a real date like 2026-11-26.');
    }
    _checkRequestId(requestId);

    final id = _stableId('entry', viewer.userId, requestId);
    final entries = _store.loadEntries();
    final existing = entries.where((e) => e.id == id);
    if (existing.isNotEmpty) {
      return _reply(
        SavedEntry(
          entry: existing.first,
          balanceMinor: totalsFor(account, entries).balanceMinor,
        ),
      );
    }

    final entry = LedgerEntry(
      id: id,
      accountId: account.id,
      kind: kind,
      amountMinor: amountMinor,
      balanceDeltaMinor: balanceDelta(kind, amountMinor),
      occurredOn: occurredOn,
      recordedAt: _now().toUtc(),
      recordedBy: viewer.userId,
      category: _cleanText(category),
      detail: _cleanText(detail),
    );
    final updated = [...entries, entry];
    await _store.saveEntries(updated);
    return _reply(
      SavedEntry(
        entry: entry,
        balanceMinor: totalsFor(account, updated).balanceMinor,
      ),
    );
  }

  @override
  Future<SavedEntry> voidTransaction({
    required String accountId,
    required String entryId,
    required String requestId,
  }) async {
    final viewer = _authorize();
    final account = _requireAccount(viewer, accountId);
    _requireOwner(viewer, 'Only the owner can void entries.');
    _checkRequestId(requestId);

    final entries = _store.loadEntries();
    final original = entries
        .where((e) => e.id == entryId && e.accountId == account.id)
        .firstOrNull;
    if (original == null) throw _invalid('This entry is not in the account.');
    if (original.kind == EntryKind.voidEntry) {
      throw _invalid('A correction cannot be voided.');
    }

    // Repeating a void has the same effect: return the first void row.
    final id = _stableId('void', viewer.userId, requestId);
    final earlier = entries.where(
      (e) =>
          e.id == id ||
          (e.kind == EntryKind.voidEntry && e.linkedId == original.id),
    );
    if (earlier.isNotEmpty) {
      return _reply(
        SavedEntry(
          entry: earlier.first,
          balanceMinor: totalsFor(account, entries).balanceMinor,
        ),
      );
    }

    final voidRow = LedgerEntry(
      id: id,
      accountId: account.id,
      kind: EntryKind.voidEntry,
      amountMinor: 0,
      balanceDeltaMinor: 0,
      recordedAt: _now().toUtc(),
      recordedBy: viewer.userId,
      linkedId: original.id,
    );
    final updated = [...entries, voidRow];
    await _store.saveEntries(updated);
    return _reply(
      SavedEntry(
        entry: voidRow,
        balanceMinor: totalsFor(account, updated).balanceMinor,
      ),
    );
  }

  @override
  Future<SavedEntry> deleteTransaction({
    required String accountId,
    required String entryId,
  }) async {
    final viewer = _authorize();
    final account = _requireAccount(viewer, accountId);
    _requireOwner(viewer, 'Only the owner can remove entries.');

    final bin = await _openBin();
    final entries = _store.loadEntries();
    // The entry, any copies of it, and its void row leave together.
    bool leaves(LedgerEntry e) =>
        e.accountId == account.id &&
        (e.id == entryId ||
            (e.kind == EntryKind.voidEntry && e.linkedId == entryId));
    final rows = entries.where(leaves).toList();
    final entry = rows.where((e) => e.id == entryId).firstOrNull;

    if (entry == null) {
      // Removing it again has the same effect.
      final removed = bin
          .where((r) => r.entryId == entryId && r.accountId == account.id)
          .firstOrNull;
      if (removed == null) throw _invalid('This entry is not in the account.');
      return _reply(
        SavedEntry(
          entry: removed.entry,
          balanceMinor: totalsFor(account, entries).balanceMinor,
        ),
      );
    }
    if (entry.kind == EntryKind.voidEntry) {
      throw _invalid('A correction cannot be removed on its own.');
    }

    // Save the copy first, so a crash between the two saves loses nothing.
    await _store.saveDeleted([
      for (final r in bin)
        if (r.entryId != entryId) r,
      DeletedRecord(
        entryId: entryId,
        accountId: account.id,
        deletedAt: _now().toUtc(),
        deletedBy: viewer.userId,
        rows: rows,
      ),
    ]);
    final kept = [
      for (final e in entries)
        if (!leaves(e)) e,
    ];
    await _store.saveEntries(kept);
    return _reply(
      SavedEntry(
        entry: entry,
        balanceMinor: totalsFor(account, kept).balanceMinor,
      ),
    );
  }

  @override
  Future<List<DeletedEntry>> listDeletedTransactions() async {
    final viewer = _authorize();
    _requireOwner(viewer, 'Only the owner can see removed entries.');
    final bin = await _openBin()
      ..sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
    return [
      for (final r in bin)
        DeletedEntry(
          item: HistoryItem(
            r.entry,
            voided: voidedIds(r.rows).contains(r.entryId),
          ),
          deletedAt: r.deletedAt,
          expiresAt: r.deletedAt.add(deletedEntryLifetime),
        ),
    ];
  }

  @override
  Future<SavedEntry> restoreTransaction({required String entryId}) async {
    final viewer = _authorize();
    _requireOwner(viewer, 'Only the owner can restore entries.');

    final bin = await _openBin();
    final entries = _store.loadEntries();
    final record = bin.where((r) => r.entryId == entryId).firstOrNull;

    if (record == null) {
      // Restoring it again has the same effect.
      final back = entries
          .where((e) => e.id == entryId && e.kind != EntryKind.voidEntry)
          .firstOrNull;
      if (back == null) throw _invalid('This entry was deleted for good.');
      final account = _requireAccount(viewer, back.accountId);
      return _reply(
        SavedEntry(
          entry: back,
          balanceMinor: totalsFor(account, entries).balanceMinor,
        ),
      );
    }

    final account = _requireAccount(viewer, record.accountId);
    // Rows that are already back (after a crash) are not added twice.
    final present = {for (final e in entries) e.id};
    final updated = [
      ...entries,
      ...record.rows.where((r) => !present.contains(r.id)),
    ];
    await _store.saveEntries(updated);
    await _store.saveDeleted([
      for (final r in bin)
        if (r.entryId != entryId) r,
    ]);
    return _reply(
      SavedEntry(
        entry: record.entry,
        balanceMinor: totalsFor(account, updated).balanceMinor,
      ),
    );
  }

  // --- Access ---

  _Viewer _authorize() {
    final userId = _currentUserId();
    if (userId == null) {
      throw const LedgerException(
        LedgerErrorCode.notSignedIn,
        'Please sign in again.',
      );
    }
    final grant = _access[userId];
    final role = grant?['role'];
    if (role == 'owner') return _Viewer(userId, ViewerRole.owner, const {});
    if (role == 'member') {
      final accounts = (grant!['accounts'] as List? ?? const []).cast<String>();
      return _Viewer(userId, ViewerRole.member, accounts.toSet());
    }
    throw const LedgerException(
      LedgerErrorCode.forbidden,
      'This login has no access to expense records.',
    );
  }

  /// Checks access before existence, so a member learns nothing about
  /// accounts that are not theirs.
  TrackedAccount _requireAccount(_Viewer viewer, String accountId) {
    const denied = LedgerException(
      LedgerErrorCode.forbidden,
      'You do not have access to this account.',
    );
    if (viewer.role == ViewerRole.member &&
        !viewer.accountIds.contains(accountId)) {
      throw denied;
    }
    final account = _store
        .loadAccounts()
        .where((a) => a.id == accountId)
        .firstOrNull;
    if (account == null) {
      if (viewer.role == ViewerRole.member) throw denied;
      throw _invalid('This account does not exist.');
    }
    if (!viewer.canUse(account)) throw denied;
    return account;
  }

  void _requireOwner(_Viewer viewer, String message) {
    if (viewer.role != ViewerRole.owner) {
      throw LedgerException(LedgerErrorCode.forbidden, message);
    }
  }

  String _ownerName() {
    for (final user in _users) {
      if (_access[user.id]?['role'] == 'owner') return user.displayName;
    }
    return 'the owner';
  }

  // --- Input checks ---

  void _checkKindFitsAccount(EntryKind kind, TrackedAccount account) {
    final fits = switch (kind) {
      EntryKind.personalExpense => account.isPersonal,
      EntryKind.paidForParty ||
      EntryKind.advanceToParty ||
      EntryKind.repaymentReceived ||
      EntryKind.partyPaidForMe ||
      EntryKind.repaymentSent ||
      EntryKind.spentFromAdvance => !account.isPersonal,
      EntryKind.openingBalance ||
      EntryKind.legacyEntry ||
      EntryKind.voidEntry => false,
    };
    if (!fits) throw _invalid('This kind of entry does not fit this account.');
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

  LedgerException _invalid(String message) =>
      LedgerException(LedgerErrorCode.invalidInput, message);

  // --- Records ---

  /// The same user and request ID always give the same record ID.
  String _stableId(String scope, String userId, String requestId) =>
      const Uuid().v5(idNamespace, '$scope:$userId:$requestId');

  T _reply<T>(T value) {
    if (loseNextReply) {
      loseNextReply = false;
      throw const LedgerException(
        LedgerErrorCode.noReply,
        'No reply from the server. Check the connection and try again.',
      );
    }
    return value;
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

  /// Personal history also lists bills that someone else paid for you,
  /// because they count as your spending.
  bool _belongsToHistory(TrackedAccount account, LedgerEntry entry) =>
      entry.accountId == account.id ||
      (account.isPersonal && entry.kind == EntryKind.partyPaidForMe);

  /// Unique entries that pass [include], without void rows, with the
  /// voided ones marked.
  List<HistoryItem> _historyItems(
    List<LedgerEntry> entries,
    bool Function(LedgerEntry) include,
  ) {
    final voided = voidedIds(entries);
    return [
      for (final entry in uniqueById(entries))
        if (entry.kind != EntryKind.voidEntry && include(entry))
          HistoryItem(entry, voided: voided.contains(entry.id)),
    ];
  }

  AccountSummary _summary(TrackedAccount account, List<LedgerEntry> entries) =>
      _summaryFromTotals(account, totalsFor(account, entries));

  AccountSummary _summaryFromTotals(
    TrackedAccount account,
    LedgerTotals totals,
  ) => AccountSummary(
    account: account,
    balanceMinor: totals.balanceMinor,
    spendingMinor: totals.spendingMinor,
  );

  static int _personalFirstThenByName(TrackedAccount a, TrackedAccount b) {
    if (a.isPersonal != b.isPersonal) return a.isPersonal ? -1 : 1;
    return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
  }

  static int _newestDateFirst(HistoryItem a, HistoryItem b) {
    final byDate = b.entry.occurredOn!.compareTo(a.entry.occurredOn!);
    if (byDate != 0) return byDate;
    return b.entry.recordedAt.compareTo(a.entry.recordedAt);
  }
}

class _Viewer {
  const _Viewer(this.userId, this.role, this.accountIds);

  final String userId;
  final ViewerRole role;

  /// For a member: the accounts in the access list.
  final Set<String> accountIds;

  /// The owner can use every account. A member can use only listed
  /// accounts of kind `party`.
  bool canUse(TrackedAccount account) =>
      role == ViewerRole.owner ||
      (account.kind == AccountKind.party && accountIds.contains(account.id));
}
