import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/ledger_entry.dart';
import '../../models/tracked_account.dart';
import 'sample_data.dart';

/// Saves the local "Sheet" (Accounts and Transactions), the removed entries,
/// and the test session as JSON with shared_preferences. Works on web and
/// Android.
///
/// Until something is saved, it returns the sample data.
class LocalStore {
  LocalStore(this._prefs);

  static Future<LocalStore> open() async =>
      LocalStore(await SharedPreferences.getInstance());

  static const _accountsKey = 'local.accounts';
  static const _transactionsKey = 'local.transactions';
  static const _deletedKey = 'local.deleted';
  static const _sessionKey = 'local.session_user_id';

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

  List<DeletedRecord> loadDeleted() =>
      _readList(_deletedKey, const []).map(DeletedRecord.fromJson).toList();

  Future<void> saveDeleted(List<DeletedRecord> records) =>
      _writeList(_deletedKey, records.map((r) => r.toJson()));

  String? loadSessionUserId() => _prefs.getString(_sessionKey);

  Future<void> saveSessionUserId(String? userId) async {
    if (userId == null) {
      await _prefs.remove(_sessionKey);
    } else {
      await _prefs.setString(_sessionKey, userId);
    }
  }

  /// Puts the sample accounts and entries back and empties "recently
  /// deleted". Keeps the session.
  Future<void> resetData() async {
    await _prefs.remove(_accountsKey);
    await _prefs.remove(_transactionsKey);
    await _prefs.remove(_deletedKey);
  }

  List<Map<String, dynamic>> _readList(
    String key,
    List<Map<String, dynamic>> fallback,
  ) {
    final text = _prefs.getString(key);
    if (text == null) return fallback;
    return (jsonDecode(text) as List).cast<Map<String, dynamic>>();
  }

  Future<void> _writeList(String key, Iterable<Map<String, dynamic>> rows) =>
      _prefs.setString(key, jsonEncode(rows.toList()));
}

/// One removed entry: every Transactions row that left the account with it
/// (its copies and its void row), so a restore puts back exactly those rows.
class DeletedRecord {
  const DeletedRecord({
    required this.entryId,
    required this.accountId,
    required this.deletedAt,
    required this.deletedBy,
    required this.rows,
  });

  factory DeletedRecord.fromJson(Map<String, dynamic> json) => DeletedRecord(
    entryId: json['entry_id'] as String,
    accountId: json['account_id'] as String,
    deletedAt: DateTime.parse(json['deleted_at'] as String).toUtc(),
    deletedBy: json['deleted_by'] as String,
    rows: (json['rows'] as List)
        .cast<Map<String, dynamic>>()
        .map(LedgerEntry.fromJson)
        .toList(),
  );

  final String entryId;
  final String accountId;

  /// When the server removed it, in UTC.
  final DateTime deletedAt;
  final String deletedBy;
  final List<LedgerEntry> rows;

  /// The removed entry itself.
  LedgerEntry get entry => rows.firstWhere((r) => r.id == entryId);

  Map<String, dynamic> toJson() => {
    'entry_id': entryId,
    'account_id': accountId,
    'deleted_at': deletedAt.toUtc().toIso8601String(),
    'deleted_by': deletedBy,
    'rows': [for (final row in rows) row.toJson()],
  };
}
