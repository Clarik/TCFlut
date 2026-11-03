import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/ledger_entry.dart';
import '../../models/tracked_account.dart';
import 'sample_data.dart';

/// Saves the local "Sheet" (Accounts and Transactions) and the test session
/// as JSON with shared_preferences. Works on web and Android.
///
/// Until something is saved, it returns the sample data.
class LocalStore {
  LocalStore(this._prefs);

  static Future<LocalStore> open() async =>
      LocalStore(await SharedPreferences.getInstance());

  static const _accountsKey = 'local.accounts';
  static const _transactionsKey = 'local.transactions';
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

  String? loadSessionUserId() => _prefs.getString(_sessionKey);

  Future<void> saveSessionUserId(String? userId) async {
    if (userId == null) {
      await _prefs.remove(_sessionKey);
    } else {
      await _prefs.setString(_sessionKey, userId);
    }
  }

  /// Puts the sample accounts and entries back. Keeps the session.
  Future<void> resetData() async {
    await _prefs.remove(_accountsKey);
    await _prefs.remove(_transactionsKey);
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
