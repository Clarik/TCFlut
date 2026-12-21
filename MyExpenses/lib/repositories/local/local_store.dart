import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/category.dart';
import '../../models/ledger_entry.dart';
import '../../models/tracked_account.dart';
import '../ledger_repository.dart';
import '../sync/sheet_snapshot.dart';
import '../sync/sync_state.dart';
import 'balance_rules.dart';
import 'sample_data.dart';

/// Saves the local "Sheet" (Accounts, Transactions, Categories), the removed
/// entries and people, and the test session as JSON with shared_preferences. Works on
/// web and Android.
///
/// Until something is saved, it returns the sample data.
class LocalStore {
  LocalStore(this._prefs);

  static Future<LocalStore> open() async {
    final store = LocalStore(await SharedPreferences.getInstance());
    await store.upgrade();
    return store;
  }

  static const _accountsKey = 'local.accounts';
  static const _transactionsKey = 'local.transactions';
  static const _categoriesKey = 'local.categories';
  static const _deletedKey = 'local.deleted';
  static const _deletedAccountsKey = 'local.deleted_accounts';
  static const _sessionKey = 'local.session_user_id';

  /// The shape of the saved data. Version 2 has only `sent` and `received`
  /// entries and one row per person.
  static const _schemaKey = 'local.schema';
  static const schema = 2;

  /// Only data from before version 2 has this key.
  static const _oldAmountUnitKey = 'local.amount_unit';

  static const _syncKey = 'sync.state';

  /// The data as it was before the last load from the Sheet.
  static const _backupKey = 'sync.backup';

  static const _dataKeys = [
    _accountsKey,
    _transactionsKey,
    _categoriesKey,
    _deletedKey,
    _deletedAccountsKey,
  ];

  final SharedPreferences _prefs;

  List<TrackedAccount> loadAccounts() => _readList(
    _accountsKey,
    sampleAccounts,
  ).map(TrackedAccount.fromJson).toList();

  Future<void> saveAccounts(List<TrackedAccount> accounts) =>
      _writeList(_accountsKey, accounts.map((a) => a.toJson()));

  List<LedgerEntry> loadEntries() => _readList(
    _transactionsKey,
    sampleTransactions,
  ).map(LedgerEntry.fromJson).toList();

  Future<void> saveEntries(List<LedgerEntry> entries) =>
      _writeList(_transactionsKey, entries.map((e) => e.toJson()));

  List<Category> loadCategories() => _readList(
    _categoriesKey,
    sampleCategories,
  ).map(Category.fromJson).toList();

  Future<void> saveCategories(List<Category> categories) =>
      _writeList(_categoriesKey, categories.map((c) => c.toJson()));

  List<DeletedRecord> loadDeleted() =>
      _readList(_deletedKey, const []).map(DeletedRecord.fromJson).toList();

  Future<void> saveDeleted(List<DeletedRecord> records) =>
      _writeList(_deletedKey, records.map((r) => r.toJson()));

  List<DeletedAccountRecord> loadDeletedAccounts() => _readList(
    _deletedAccountsKey,
    const [],
  ).map(DeletedAccountRecord.fromJson).toList();

  Future<void> saveDeletedAccounts(List<DeletedAccountRecord> records) =>
      _writeList(_deletedAccountsKey, records.map((r) => r.toJson()));

  /// Data from before version 2 used other entry kinds. It was only test
  /// data, so it is replaced by the sample data, once. The session stays.
  ///
  /// Data from a newer version is never replaced: an old copy of the app
  /// (for example a build the browser kept in its cache) must not wipe it.
  Future<void> upgrade() async {
    final saved = int.tryParse(_prefs.getString(_schemaKey) ?? '');
    if (saved != null && saved >= schema) return;
    await resetData();
    await _remove(_oldAmountUnitKey);
    await _alone(() => _prefs.setString(_schemaKey, '$schema'));
  }

  /// Reads the saved data again, for changes made in another browser tab.
  Future<void> reload() => _alone(_prefs.reload);

  Future<void> _last = Future.value();

  /// Runs [action] after the ones before it. A reload that overlaps a write
  /// would put the old value back into SharedPreferences' memory copy, and
  /// the sync reloads at any moment.
  Future<T> _alone<T>(Future<T> Function() action) {
    final result = _last.then((_) => action());
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> _remove(String key) => _alone(() => _prefs.remove(key));

  /// Where this device is with the Google Sheet.
  SyncState get syncState {
    final text = _prefs.getString(_syncKey);
    if (text == null) return const SyncState();
    return SyncState.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  /// Changes the sync state. Reads it again first: another browser tab may
  /// have changed it.
  /// It is one step, so two changes at the same time both count.
  Future<SyncState> updateSync(SyncState Function(SyncState now) change) =>
      _alone(() async {
        await _prefs.reload();
        final next = change(syncState);
        await _writeNow(_syncKey, jsonEncode(next.toJson()));
        return next;
      });

  /// Forgets the connection with the Sheet. Nothing is sent until the user
  /// connects again. The data stays.
  Future<void> clearSync() => _remove(_syncKey);

  /// Everything the Sheet keeps a copy of, as it is saved now. Call
  /// [reload] first.
  SheetSnapshot exportSnapshot() => SheetSnapshot(
    accounts: loadAccounts(),
    entries: uniqueById(loadEntries()),
    categories: loadCategories(),
    deleted: loadDeleted(),
    deletedAccounts: loadDeletedAccounts(),
  );

  /// Replaces all data with [snapshot], or changes nothing when it does not
  /// fit. Keeps a backup of the old data, and the session.
  Future<void> replaceAll(SheetSnapshot snapshot) async {
    await reload();
    final old = {for (final key in _dataKeys) key: _prefs.getString(key)};
    await _write(_backupKey, jsonEncode(old));
    try {
      await saveAccounts(snapshot.accounts);
      await saveDeletedAccounts(snapshot.deletedAccounts);
      await saveCategories(snapshot.categories);
      await saveEntries(snapshot.entries);
      await saveDeleted(snapshot.deleted);
    } catch (_) {
      // Remove first, so the old data has room again.
      await _remove(_backupKey);
      for (final key in _dataKeys) {
        await _remove(key);
      }
      for (final MapEntry(:key, :value) in old.entries) {
        if (value != null) await _write(key, value);
      }
      rethrow;
    }
  }

  String? loadSessionUserId() => _prefs.getString(_sessionKey);

  Future<void> saveSessionUserId(String? userId) async {
    if (userId == null) {
      await _remove(_sessionKey);
    } else {
      await _alone(() => _prefs.setString(_sessionKey, userId));
    }
  }

  /// Puts the sample people, entries, and categories back and empties
  /// "recently deleted" (entries and people). Keeps the session.
  ///
  /// Also ends the connection with the Google Sheet, so the sample data
  /// never replaces the real data there.
  Future<void> resetData() async {
    await clearSync();
    await _remove(_accountsKey);
    await _remove(_transactionsKey);
    await _remove(_categoriesKey);
    await _remove(_deletedKey);
    await _remove(_deletedAccountsKey);
  }

  /// Deletes every person, entry, and category, and empties "recently
  /// deleted". Nothing is put back: it saves empty lists, because a list
  /// that was never saved means the sample data. Keeps the session.
  ///
  /// Also ends the connection with the Google Sheet, so the copy there
  /// stays.
  Future<void> clearData() async {
    await clearSync();
    // The entries first: a person or a category without entries is harmless.
    await _writeList(_transactionsKey, const []);
    await _writeList(_deletedKey, const []);
    await _writeList(_deletedAccountsKey, const []);
    await _writeList(_accountsKey, const []);
    await _writeList(_categoriesKey, const []);
  }

  List<Map<String, dynamic>> _readList(
    String key,
    List<Map<String, dynamic>> fallback,
  ) {
    final text = _prefs.getString(key);
    if (text == null) return fallback;
    return (jsonDecode(text) as List).cast<Map<String, dynamic>>();
  }

  /// Saves [rows] under [key]. When the device does not store it (on the
  /// web: the browser's storage for this site is full), it throws
  /// [LedgerErrorCode.storageFull], as the server would answer.
  Future<void> _writeList(String key, Iterable<Map<String, dynamic>> rows) =>
      _write(key, jsonEncode(rows.toList()));

  Future<void> _write(String key, String text) =>
      _alone(() => _writeNow(key, text));

  Future<void> _writeNow(String key, String text) async {
    bool saved;
    try {
      saved = await _prefs.setString(key, text);
    } catch (_) {
      saved = false;
    }
    if (!saved) {
      // SharedPreferences keeps the new value in its memory copy even when
      // the write failed. Read the stored values again, so nothing shows
      // data that was not saved.
      await _prefs.reload();
      throw const LedgerException(
        LedgerErrorCode.storageFull,
        'The storage on this device is full.',
      );
    }
  }
}

/// One removed entry, as it was in the Transactions tab.
class DeletedRecord {
  const DeletedRecord({
    required this.entry,
    required this.deletedAt,
    required this.deletedBy,
  });

  factory DeletedRecord.fromJson(Map<String, dynamic> json) => DeletedRecord(
    entry: LedgerEntry.fromJson(json['entry'] as Map<String, dynamic>),
    deletedAt: DateTime.parse(json['deleted_at'] as String).toUtc(),
    deletedBy: json['deleted_by'] as String,
  );

  final LedgerEntry entry;

  /// When the server removed it, in UTC.
  final DateTime deletedAt;
  final String deletedBy;

  String get entryId => entry.id;
  String get accountId => entry.accountId;

  Map<String, dynamic> toJson() => {
    'entry': entry.toJson(),
    'deleted_at': deletedAt.toUtc().toIso8601String(),
    'deleted_by': deletedBy,
  };
}

/// One removed person, as the row was in the Accounts tab. Their entries
/// stay in the Transactions tab, hidden, until the person is restored or
/// deleted for good.
class DeletedAccountRecord {
  const DeletedAccountRecord({
    required this.account,
    required this.deletedAt,
    required this.deletedBy,
  });

  factory DeletedAccountRecord.fromJson(Map<String, dynamic> json) =>
      DeletedAccountRecord(
        account: TrackedAccount.fromJson(
          json['account'] as Map<String, dynamic>,
        ),
        deletedAt: DateTime.parse(json['deleted_at'] as String).toUtc(),
        deletedBy: json['deleted_by'] as String,
      );

  final TrackedAccount account;

  /// When the server removed the person, in UTC.
  final DateTime deletedAt;
  final String deletedBy;

  String get accountId => account.id;

  Map<String, dynamic> toJson() => {
    'account': account.toJson(),
    'deleted_at': deletedAt.toUtc().toIso8601String(),
    'deleted_by': deletedBy,
  };
}
