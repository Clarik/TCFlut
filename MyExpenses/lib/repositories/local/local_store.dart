import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/category.dart';
import '../../models/ledger_entry.dart';
import '../../models/tracked_account.dart';
import '../ledger_repository.dart';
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
  static const _schema = 2;

  /// Only data from before version 2 has this key.
  static const _oldAmountUnitKey = 'local.amount_unit';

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
    if (saved != null && saved >= _schema) return;
    await resetData();
    await _prefs.remove(_oldAmountUnitKey);
    await _prefs.setString(_schemaKey, '$_schema');
  }

  /// Reads the saved data again, for changes made in another browser tab.
  Future<void> reload() => _prefs.reload();

  String? loadSessionUserId() => _prefs.getString(_sessionKey);

  Future<void> saveSessionUserId(String? userId) async {
    if (userId == null) {
      await _prefs.remove(_sessionKey);
    } else {
      await _prefs.setString(_sessionKey, userId);
    }
  }

  /// Puts the sample people, entries, and categories back and empties
  /// "recently deleted" (entries and people). Keeps the session.
  Future<void> resetData() async {
    await _prefs.remove(_accountsKey);
    await _prefs.remove(_transactionsKey);
    await _prefs.remove(_categoriesKey);
    await _prefs.remove(_deletedKey);
    await _prefs.remove(_deletedAccountsKey);
  }

  /// Deletes every person, entry, and category, and empties "recently
  /// deleted". Nothing is put back: it saves empty lists, because a list
  /// that was never saved means the sample data. Keeps the session.
  Future<void> clearData() async {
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
  Future<void> _writeList(
    String key,
    Iterable<Map<String, dynamic>> rows,
  ) async {
    final text = jsonEncode(rows.toList());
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
      await reload();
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
