import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/account_summary.dart';
import '../models/entry_kind.dart';
import '../models/ledger_entry.dart';
import '../models/tracked_account.dart';
import '../repositories/ledger_repository.dart';

enum SaveStatus { idle, saving, failed }

/// Why loading or saving failed. The view shows it in the user's language.
enum LedgerProblem { forbidden, invalidInput, noReply, unexpected }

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

  /// The values of a saved entry, to start a fix from.
  factory EntryDraft.fromEntry(LedgerEntry entry) => EntryDraft(
    accountId: entry.accountId,
    kind: entry.kind,
    amountMinor: entry.amountMinor,
    occurredOn: entry.occurredOn,
    category: entry.category,
    detail: entry.detail,
  );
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

/// Voids [entryId] and saves [draft] in its place, in the same account.
class FixEntryRequest extends WriteRequest {
  const FixEntryRequest({required this.entryId, required this.draft});

  final String entryId;
  final EntryDraft draft;

  @override
  bool operator ==(Object other) =>
      other is FixEntryRequest &&
      other.entryId == entryId &&
      other.draft == draft;

  @override
  int get hashCode => Object.hash(entryId, draft);
}

/// Moves an entry to "recently deleted". Removing again has the same
/// effect, so the server needs no request ID for it.
class DeleteEntryRequest extends WriteRequest {
  const DeleteEntryRequest({required this.accountId, required this.entryId});

  final String accountId;
  final String entryId;

  @override
  bool operator ==(Object other) =>
      other is DeleteEntryRequest &&
      other.accountId == accountId &&
      other.entryId == entryId;

  @override
  int get hashCode => Object.hash(accountId, entryId);
}

/// Puts a removed entry back. Restoring again has the same effect.
class RestoreEntryRequest extends WriteRequest {
  const RestoreEntryRequest(this.entryId);

  final String entryId;

  @override
  bool operator ==(Object other) =>
      other is RestoreEntryRequest && other.entryId == entryId;

  @override
  int get hashCode => entryId.hashCode;
}

/// A write that is saving, or that got no reply. It keeps its request IDs,
/// so a retry is counted once by the server.
@immutable
class PendingWrite {
  const PendingWrite(this.request, this.requestId, {this.voidRequestId});

  final WriteRequest request;
  final String requestId;

  /// Only for a [FixEntryRequest]: the ID of its void step. [requestId] is
  /// the ID of the new entry.
  final String? voidRequestId;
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
  LedgerProblem? _accountsError;

  String? _accountId;
  String? _month;
  AccountHistory? _history;
  bool _loadingHistory = false;
  LedgerProblem? _historyError;

  List<DeletedEntry>? _deleted;
  bool _loadingDeleted = false;
  LedgerProblem? _deletedError;

  PendingWrite? _pending;
  SaveStatus _saveStatus = SaveStatus.idle;
  LedgerProblem? _saveError;

  /// Categories seen in loaded entries: lower case -> first spelling seen.
  final _categories = <String, String>{};

  // --- Account list ---

  AccountList? get accountList => _accountList;
  bool get loadingAccounts => _loadingAccounts;

  /// The login is valid but has no access to any records.
  bool get accessDenied => _accessDenied;
  LedgerProblem? get accountsError => _accountsError;

  bool get isOwner => _accountList?.role == ViewerRole.owner;
  String get ownerName => _accountList?.ownerName ?? '';

  AccountSummary? summaryFor(String accountId) {
    for (final s in _accountList?.accounts ?? const <AccountSummary>[]) {
      if (s.account.id == accountId) return s;
    }
    return null;
  }

  TrackedAccount? accountFor(String accountId) =>
      summaryFor(accountId)?.account;

  /// Categories used before, for suggestions on the entry form. Sorted,
  /// one spelling each.
  List<String> get knownCategories =>
      _categories.values.toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

  /// The spelling used before for [category], ignoring case, so "food" is
  /// saved as "Food" when "Food" exists.
  String? knownSpelling(String? category) {
    final trimmed = category?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return _categories[trimmed.toLowerCase()] ?? trimmed;
  }

  // --- Open account ---

  String? get openAccountId => _accountId;
  String? get month => _month;
  AccountHistory? get history => _history;
  bool get loadingHistory => _loadingHistory;
  LedgerProblem? get historyError => _historyError;

  // --- Recently deleted (owner only) ---

  /// Null until [loadDeleted] is called.
  List<DeletedEntry>? get deleted => _deleted;
  bool get loadingDeleted => _loadingDeleted;
  LedgerProblem? get deletedError => _deletedError;

  // --- Saving ---

  SaveStatus get saveStatus => _saveStatus;
  bool get saving => _saveStatus == SaveStatus.saving;
  LedgerProblem? get saveError => _saveError;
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
      _learnCategories(list.recentEntries);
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
          _accountsError = _problemFor(e.code);
      }
    } catch (_) {
      if (generation == _generation) {
        _accountsError = LedgerProblem.unexpected;
      }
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
      _learnCategories([...history.entries, ...history.undatedEntries]);
    } on LedgerException catch (e) {
      if (ticket != _historyTicket) return;
      if (e.code == LedgerErrorCode.notSignedIn) {
        _expireSession();
      } else {
        _historyError = _problemFor(e.code);
      }
    } catch (_) {
      if (ticket == _historyTicket) _historyError = LedgerProblem.unexpected;
    } finally {
      if (ticket == _historyTicket) {
        _loadingHistory = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadDeleted() async {
    final generation = _generation;
    _loadingDeleted = true;
    _deletedError = null;
    notifyListeners();
    try {
      final deleted = await _repository.listDeletedTransactions();
      if (generation != _generation) return;
      _deleted = deleted;
    } on LedgerException catch (e) {
      if (generation != _generation) return;
      if (e.code == LedgerErrorCode.notSignedIn) {
        _expireSession();
      } else {
        _deletedError = _problemFor(e.code);
      }
    } catch (_) {
      if (generation == _generation) _deletedError = LedgerProblem.unexpected;
    } finally {
      if (generation == _generation) {
        _loadingDeleted = false;
        notifyListeners();
      }
    }
  }

  Future<bool> addAccount(String displayName) =>
      _write(AddAccountRequest(displayName.trim()));

  Future<bool> saveEntry(EntryDraft draft) => _write(SaveEntryRequest(draft));

  Future<bool> voidEntry(LedgerEntry entry) =>
      _write(VoidEntryRequest(accountId: entry.accountId, entryId: entry.id));

  /// Voids [original] and saves [draft] in its place.
  Future<bool> fixEntry(LedgerEntry original, EntryDraft draft) =>
      _write(FixEntryRequest(entryId: original.id, draft: draft));

  /// Moves [entry] to "recently deleted" for [deletedEntryLifetime].
  Future<bool> deleteEntry(LedgerEntry entry) =>
      _write(DeleteEntryRequest(accountId: entry.accountId, entryId: entry.id));

  /// Puts a removed entry back in its account.
  Future<bool> restoreEntry(String entryId) =>
      _write(RestoreEntryRequest(entryId));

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
    _deleted = null;
    _loadingDeleted = false;
    _deletedError = null;
    _pending = null;
    _saveStatus = SaveStatus.idle;
    _saveError = null;
    _categories.clear();
    notifyListeners();
  }

  Future<bool> _write(WriteRequest request) {
    if (saving) return Future.value(false);
    // The same write again keeps its request ID, so it is counted once.
    final pending = _pending?.request == request
        ? _pending!
        : PendingWrite(
            request,
            _newRequestId(),
            voidRequestId: request is FixEntryRequest ? _newRequestId() : null,
          );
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
          final saved = await _create(draft, pending.requestId);
          _showBalance(draft.accountId, saved.balanceMinor);
        case VoidEntryRequest(:final accountId, :final entryId):
          final saved = await _repository.voidTransaction(
            accountId: accountId,
            entryId: entryId,
            requestId: pending.requestId,
          );
          _showBalance(accountId, saved.balanceMinor);
        case FixEntryRequest(:final entryId, :final draft):
          // Void first. If the new entry then fails, the old one is marked
          // voided and the form keeps the values for Retry. The other order
          // could leave both entries counted.
          await _repository.voidTransaction(
            accountId: draft.accountId,
            entryId: entryId,
            requestId: pending.voidRequestId!,
          );
          final saved = await _create(draft, pending.requestId);
          _showBalance(draft.accountId, saved.balanceMinor);
        case DeleteEntryRequest(:final accountId, :final entryId):
          final saved = await _repository.deleteTransaction(
            accountId: accountId,
            entryId: entryId,
          );
          _showBalance(accountId, saved.balanceMinor);
        case RestoreEntryRequest(:final entryId):
          final saved = await _repository.restoreTransaction(entryId: entryId);
          _showBalance(saved.entry.accountId, saved.balanceMinor);
      }
    } on LedgerException catch (e) {
      if (generation != _generation) return false;
      if (e.code == LedgerErrorCode.notSignedIn) {
        _expireSession();
        return false;
      }
      _saveStatus = SaveStatus.failed;
      _saveError = _problemFor(e.code);
      // Only a lost reply may have saved the change. Other errors need new
      // input, so the next try gets a new request ID.
      if (e.code != LedgerErrorCode.noReply) _pending = null;
      notifyListeners();
      return false;
    } catch (_) {
      // Unknown outcome: keep the request ID for a retry.
      if (generation != _generation) return false;
      _saveStatus = SaveStatus.failed;
      _saveError = LedgerProblem.unexpected;
      notifyListeners();
      return false;
    }
    if (generation != _generation) return false;
    _pending = null;
    _saveStatus = SaveStatus.idle;
    notifyListeners();
    await Future.wait([
      loadAccounts(),
      refreshHistory(),
      if (_deleted != null) loadDeleted(),
    ]);
    return true;
  }

  Future<SavedEntry> _create(EntryDraft draft, String requestId) =>
      _repository.createTransaction(
        accountId: draft.accountId,
        kind: draft.kind,
        amountMinor: draft.amountMinor,
        requestId: requestId,
        occurredOn: draft.occurredOn,
        category: draft.category,
        detail: draft.detail,
      );

  void _learnCategories(Iterable<HistoryItem> items) {
    for (final item in items) {
      final category = item.entry.category?.trim();
      if (item.voided || category == null || category.isEmpty) continue;
      _categories.putIfAbsent(category.toLowerCase(), () => category);
    }
  }

  static LedgerProblem _problemFor(LedgerErrorCode code) => switch (code) {
    LedgerErrorCode.forbidden => LedgerProblem.forbidden,
    LedgerErrorCode.invalidInput => LedgerProblem.invalidInput,
    LedgerErrorCode.noReply => LedgerProblem.noReply,
    // Handled before: the session ends.
    LedgerErrorCode.notSignedIn => LedgerProblem.unexpected,
  };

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
