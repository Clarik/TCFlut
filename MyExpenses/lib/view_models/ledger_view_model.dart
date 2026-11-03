import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/account_summary.dart';
import '../models/entry_kind.dart';
import '../models/ledger_entry.dart';
import '../repositories/ledger_repository.dart';

enum SaveStatus { idle, saving, failed }

/// What the user filled in on the entry form.
@immutable
class EntryDraft {
  const EntryDraft({
    required this.accountId,
    required this.kind,
    required this.amountMinor,
    this.occurredOn,
    this.category,
    this.detail,
  });

  final String accountId;
  final EntryKind kind;
  final int amountMinor;
  final String? occurredOn;
  final String? category;
  final String? detail;

  @override
  bool operator ==(Object other) =>
      other is EntryDraft &&
      other.accountId == accountId &&
      other.kind == kind &&
      other.amountMinor == amountMinor &&
      other.occurredOn == occurredOn &&
      other.category == category &&
      other.detail == detail;

  @override
  int get hashCode =>
      Object.hash(accountId, kind, amountMinor, occurredOn, category, detail);
}

/// A change the user asked for.
@immutable
sealed class WriteRequest {
  const WriteRequest();
}

class AddAccountRequest extends WriteRequest {
  const AddAccountRequest(this.displayName);

  final String displayName;

  @override
  bool operator ==(Object other) =>
      other is AddAccountRequest && other.displayName == displayName;

  @override
  int get hashCode => displayName.hashCode;
}

class SaveEntryRequest extends WriteRequest {
  const SaveEntryRequest(this.draft);

  final EntryDraft draft;

  @override
  bool operator ==(Object other) =>
      other is SaveEntryRequest && other.draft == draft;

  @override
  int get hashCode => draft.hashCode;
}

class VoidEntryRequest extends WriteRequest {
  const VoidEntryRequest({required this.accountId, required this.entryId});

  final String accountId;
  final String entryId;

  @override
  bool operator ==(Object other) =>
      other is VoidEntryRequest &&
      other.accountId == accountId &&
      other.entryId == entryId;

  @override
  int get hashCode => Object.hash(accountId, entryId);
}

/// A write that is saving, or that got no reply. It keeps one request ID,
/// so a retry is counted once by the server.
@immutable
class PendingWrite {
  const PendingWrite(this.request, this.requestId);

  final WriteRequest request;
  final String requestId;
}

/// Loads accounts and history, and saves changes, through [LedgerRepository].
///
/// It never calculates balances. It shows what the repository returns.
class LedgerViewModel extends ChangeNotifier {
  LedgerViewModel(
    this._repository, {
    String Function()? newRequestId,
    this.onSessionExpired,
  }) : _newRequestId = newRequestId ?? (() => const Uuid().v4());

  static const _unexpected = 'Something went wrong. Try again.';

  final LedgerRepository _repository;
  final String Function() _newRequestId;

  /// Called when the server says the session is no longer valid.
  final VoidCallback? onSessionExpired;

  /// Changes on [clear], so replies that arrive after sign-out are dropped.
  int _generation = 0;
  int _historyTicket = 0;

  AccountList? _accountList;
  bool _loadingAccounts = false;
  bool _accessDenied = false;
  String? _accountsError;

  String? _accountId;
  String? _month;
  AccountHistory? _history;
  bool _loadingHistory = false;
  String? _historyError;

  PendingWrite? _pending;
  SaveStatus _saveStatus = SaveStatus.idle;
  String? _saveError;

  // --- Account list ---

  AccountList? get accountList => _accountList;
  bool get loadingAccounts => _loadingAccounts;

  /// The login is valid but has no access to any records.
  bool get accessDenied => _accessDenied;
  String? get accountsError => _accountsError;

  bool get isOwner => _accountList?.role == ViewerRole.owner;
  String get ownerName => _accountList?.ownerName ?? '';

  AccountSummary? summaryFor(String accountId) {
    for (final s in _accountList?.accounts ?? const <AccountSummary>[]) {
      if (s.account.id == accountId) return s;
    }
    return null;
  }

  String accountName(String accountId) =>
      summaryFor(accountId)?.account.displayName ?? '';

  // --- Open account ---

  String? get openAccountId => _accountId;
  String? get month => _month;
  AccountHistory? get history => _history;
  bool get loadingHistory => _loadingHistory;
  String? get historyError => _historyError;

  // --- Saving ---

  SaveStatus get saveStatus => _saveStatus;
  bool get saving => _saveStatus == SaveStatus.saving;
  String? get saveError => _saveError;
  PendingWrite? get pending => _pending;

  /// The last write got no reply. [retry] sends it again with the same
  /// request ID.
  bool get canRetry => _saveStatus == SaveStatus.failed && _pending != null;

  Future<void> loadAccounts() async {
    final generation = _generation;
    _loadingAccounts = true;
    _accountsError = null;
    notifyListeners();
    try {
      final list = await _repository.listAccounts();
      if (generation != _generation) return;
      _accountList = list;
      _accessDenied = false;
    } on LedgerException catch (e) {
      if (generation != _generation) return;
      switch (e.code) {
        case LedgerErrorCode.notSignedIn:
          _expireSession();
        case LedgerErrorCode.forbidden:
          _accountList = null;
          _accessDenied = true;
        case LedgerErrorCode.invalidInput:
        case LedgerErrorCode.noReply:
          _accountsError = e.message;
      }
    } catch (_) {
      if (generation == _generation) _accountsError = _unexpected;
    } finally {
      if (generation == _generation) {
        _loadingAccounts = false;
        notifyListeners();
      }
    }
  }

  Future<void> openAccount(String accountId) async {
    if (_accountId != accountId) {
      _history = null;
      _month = null;
    }
    _accountId = accountId;
    await refreshHistory();
  }

  /// [month] is `YYYY-MM`, or null for all months.
  Future<void> setMonth(String? month) async {
    _month = month;
    await refreshHistory();
  }

  Future<void> refreshHistory() async {
    final accountId = _accountId;
    if (accountId == null) return;
    final ticket = ++_historyTicket;
    _loadingHistory = true;
    _historyError = null;
    notifyListeners();
    try {
      final history = await _repository.listTransactions(
        accountId: accountId,
        month: _month,
      );
      if (ticket != _historyTicket) return;
      _history = history;
    } on LedgerException catch (e) {
      if (ticket != _historyTicket) return;
      if (e.code == LedgerErrorCode.notSignedIn) {
        _expireSession();
      } else {
        _historyError = e.message;
      }
    } catch (_) {
      if (ticket == _historyTicket) _historyError = _unexpected;
    } finally {
      if (ticket == _historyTicket) {
        _loadingHistory = false;
        notifyListeners();
      }
    }
  }

  Future<bool> addAccount(String displayName) =>
      _write(AddAccountRequest(displayName.trim()));

  Future<bool> saveEntry(EntryDraft draft) => _write(SaveEntryRequest(draft));

  Future<bool> voidEntry(LedgerEntry entry) =>
      _write(VoidEntryRequest(accountId: entry.accountId, entryId: entry.id));

  /// Sends the write that got no reply again, with the same request ID.
  Future<bool> retry() async {
    final pending = _pending;
    if (pending == null || saving) return false;
    return _send(pending);
  }

  /// Forgets a failed write. The next save gets a new request ID.
  void discardPending() {
    if (saving || (_pending == null && _saveStatus == SaveStatus.idle)) return;
    _pending = null;
    _saveStatus = SaveStatus.idle;
    _saveError = null;
    notifyListeners();
  }

  /// Clears every record. Used on sign-out.
  void clear() {
    _generation++;
    _historyTicket++;
    _accountList = null;
    _loadingAccounts = false;
    _accessDenied = false;
    _accountsError = null;
    _accountId = null;
    _month = null;
    _history = null;
    _loadingHistory = false;
    _historyError = null;
    _pending = null;
    _saveStatus = SaveStatus.idle;
    _saveError = null;
    notifyListeners();
  }

  Future<bool> _write(WriteRequest request) {
    if (saving) return Future.value(false);
    // The same write again keeps its request ID, so it is counted once.
    final pending = _pending?.request == request
        ? _pending!
        : PendingWrite(request, _newRequestId());
    return _send(pending);
  }

  Future<bool> _send(PendingWrite pending) async {
    final generation = _generation;
    _pending = pending;
    _saveStatus = SaveStatus.saving;
    _saveError = null;
    notifyListeners();
    try {
      switch (pending.request) {
        case AddAccountRequest(:final displayName):
          await _repository.createAccount(
            displayName: displayName,
            requestId: pending.requestId,
          );
        case SaveEntryRequest(:final draft):
          final saved = await _repository.createTransaction(
            accountId: draft.accountId,
            kind: draft.kind,
            amountMinor: draft.amountMinor,
            requestId: pending.requestId,
            occurredOn: draft.occurredOn,
            category: draft.category,
            detail: draft.detail,
          );
          _showBalance(draft.accountId, saved.balanceMinor);
        case VoidEntryRequest(:final accountId, :final entryId):
          final saved = await _repository.voidTransaction(
            accountId: accountId,
            entryId: entryId,
            requestId: pending.requestId,
          );
          _showBalance(accountId, saved.balanceMinor);
      }
    } on LedgerException catch (e) {
      if (generation != _generation) return false;
      if (e.code == LedgerErrorCode.notSignedIn) {
        _expireSession();
        return false;
      }
      _saveStatus = SaveStatus.failed;
      _saveError = e.message;
      // Only a lost reply may have saved the change. Other errors need new
      // input, so the next try gets a new request ID.
      if (e.code != LedgerErrorCode.noReply) _pending = null;
      notifyListeners();
      return false;
    } catch (_) {
      // Unknown outcome: keep the request ID for a retry.
      if (generation != _generation) return false;
      _saveStatus = SaveStatus.failed;
      _saveError = _unexpected;
      notifyListeners();
      return false;
    }
    if (generation != _generation) return false;
    _pending = null;
    _saveStatus = SaveStatus.idle;
    notifyListeners();
    await Future.wait([loadAccounts(), refreshHistory()]);
    return true;
  }

  /// Shows the balance from the server's reply right away.
  void _showBalance(String accountId, int balanceMinor) {
    _accountList = _accountList?.withBalance(accountId, balanceMinor);
    if (_history?.summary.account.id == accountId) {
      _history = _history!.withBalance(balanceMinor);
    }
  }

  void _expireSession() {
    clear();
    onSessionExpired?.call();
  }
}
