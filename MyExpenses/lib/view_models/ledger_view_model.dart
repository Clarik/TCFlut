import 'dart:async';

import 'package:flutter/foundation.dart' hide Category;
import 'package:uuid/uuid.dart';

import '../models/account_summary.dart';
import '../models/category.dart';
import '../models/entry_kind.dart';
import '../models/ledger_entry.dart';
import '../models/tracked_account.dart';
import '../repositories/ledger_repository.dart';
import 'report_view_model.dart';
import 'search_view_model.dart';

export 'report_view_model.dart';
export 'search_view_model.dart';

enum SaveStatus { idle, saving, failed }

/// Why loading or saving failed. The view shows it in the user's language.
enum LedgerProblem { forbidden, invalidInput, noReply, storageFull, unexpected }

/// The problem to show for an error code. [LedgerErrorCode.notSignedIn]
/// ends the session before anything is shown.
LedgerProblem ledgerProblemFor(LedgerErrorCode code) => switch (code) {
  LedgerErrorCode.forbidden => LedgerProblem.forbidden,
  LedgerErrorCode.invalidInput => LedgerProblem.invalidInput,
  LedgerErrorCode.noReply => LedgerProblem.noReply,
  LedgerErrorCode.storageFull => LedgerProblem.storageFull,
  LedgerErrorCode.notSignedIn => LedgerProblem.unexpected,
};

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
    this.settlement = false,
  });

  /// The values of a saved entry, to start an edit from. [settlement] is
  /// left out: an edit keeps it, so the form does not carry it.
  factory EntryDraft.fromEntry(LedgerEntry entry) => EntryDraft(
    accountId: entry.accountId,
    kind: entry.kind,
    amountMinor: entry.amountMinor,
    occurredOn: entry.occurredOn,
    category: entry.category,
    detail: entry.detail,
  );

  final String accountId;
  final EntryKind kind;
  final int amountMinor;
  final String? occurredOn;
  final String? category;
  final String? detail;

  /// Recorded by Settle. Only a new entry uses it.
  final bool settlement;

  @override
  bool operator ==(Object other) =>
      other is EntryDraft &&
      other.accountId == accountId &&
      other.kind == kind &&
      other.amountMinor == amountMinor &&
      other.occurredOn == occurredOn &&
      other.category == category &&
      other.detail == detail &&
      other.settlement == settlement;

  @override
  int get hashCode => Object.hash(
    accountId,
    kind,
    amountMinor,
    occurredOn,
    category,
    detail,
    settlement,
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

/// Changes a person's name. Sending it again has the same effect.
class RenameAccountRequest extends WriteRequest {
  const RenameAccountRequest({
    required this.accountId,
    required this.displayName,
  });

  final String accountId;
  final String displayName;

  @override
  bool operator ==(Object other) =>
      other is RenameAccountRequest &&
      other.accountId == accountId &&
      other.displayName == displayName;

  @override
  int get hashCode => Object.hash(accountId, displayName);
}

/// Moves a person and their entries to "recently deleted". Removing again
/// has the same effect.
class DeleteAccountRequest extends WriteRequest {
  const DeleteAccountRequest(this.accountId);

  final String accountId;

  @override
  bool operator ==(Object other) =>
      other is DeleteAccountRequest && other.accountId == accountId;

  @override
  int get hashCode => accountId.hashCode;
}

/// Puts a removed person back. Restoring again has the same effect.
class RestoreAccountRequest extends WriteRequest {
  const RestoreAccountRequest(this.accountId);

  final String accountId;

  @override
  bool operator ==(Object other) =>
      other is RestoreAccountRequest && other.accountId == accountId;

  @override
  int get hashCode => accountId.hashCode;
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

/// Changes a saved entry in place. Sending the same edit again has the
/// same effect, so the server needs no request ID for it.
class EditEntryRequest extends WriteRequest {
  const EditEntryRequest({required this.entryId, required this.draft});

  final String entryId;
  final EntryDraft draft;

  @override
  bool operator ==(Object other) =>
      other is EditEntryRequest &&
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

/// Saves the order of one day of a person's entries, top first. Sending
/// the same order again has the same effect.
class ReorderDayRequest extends WriteRequest {
  const ReorderDayRequest({
    required this.accountId,
    required this.occurredOn,
    required this.entryIds,
  });

  final String accountId;

  /// The day, or null for the undated entries.
  final String? occurredOn;
  final List<String> entryIds;

  @override
  bool operator ==(Object other) =>
      other is ReorderDayRequest &&
      other.accountId == accountId &&
      other.occurredOn == occurredOn &&
      listEquals(other.entryIds, entryIds);

  @override
  int get hashCode =>
      Object.hash(accountId, occurredOn, Object.hashAll(entryIds));
}

/// A history period from [from] to [to], both `YYYY-MM-DD`, both days
/// included.
typedef DateRange = ({String from, String to});

/// A write that is saving, or that got no reply. It keeps its request ID,
/// so a retry is counted once by the server.
@immutable
class PendingWrite {
  const PendingWrite(this.request, this.requestId);

  final WriteRequest request;
  final String requestId;
}

/// Loads people, history, and categories, and saves changes, through
/// [LedgerRepository].
///
/// It never calculates balances or totals. It shows what the repository
/// returns.
class LedgerViewModel extends ChangeNotifier {
  LedgerViewModel(
    this._repository, {
    String Function()? newRequestId,
    DateTime Function()? now,
    this.onSessionExpired,
  }) : _newRequestId = newRequestId ?? (() => const Uuid().v4()),
       _now = now ?? DateTime.now;

  final LedgerRepository _repository;
  final String Function() _newRequestId;
  final DateTime Function() _now;

  /// The reports screen. Reloaded after every change.
  late final reports = ReportViewModel(
    _repository,
    now: _now,
    onSessionExpired: _expireSession,
  );

  /// The search screen. Searches again after every change.
  late final search = SearchViewModel(
    _repository,
    onSessionExpired: _expireSession,
  );

  /// Called when the server says the session is no longer valid.
  final VoidCallback? onSessionExpired;

  /// Changes on [clear], so replies that arrive after sign-out are dropped.
  int _generation = 0;
  int _historyTicket = 0;

  /// One per kind of list. Only the newest load of a list may show its
  /// reply: an older reply that arrives late holds older data.
  int _accountsTicket = 0;
  int _deletedTicket = 0;
  int _categoriesTicket = 0;

  AccountList? _accountList;
  bool _loadingAccounts = false;
  bool _accessDenied = false;
  LedgerProblem? _accountsError;

  String? _accountId;
  String? _month;
  DateRange? _range;
  AccountHistory? _history;
  bool _loadingHistory = false;
  LedgerProblem? _historyError;

  List<DeletedEntry>? _deleted;
  List<DeletedAccount>? _deletedPeople;
  bool _loadingDeleted = false;
  LedgerProblem? _deletedError;

  List<Category>? _categories;
  bool _loadingCategories = false;
  bool _changingCategories = false;
  LedgerProblem? _categoryError;

  PendingWrite? _pending;
  SaveStatus _saveStatus = SaveStatus.idle;
  LedgerProblem? _saveError;

  // --- People ---

  AccountList? get accountList => _accountList;
  bool get loadingAccounts => _loadingAccounts;

  /// The login is valid but is not the owner.
  bool get accessDenied => _accessDenied;
  LedgerProblem? get accountsError => _accountsError;

  AccountSummary? summaryFor(String accountId) {
    for (final s in _accountList?.accounts ?? const <AccountSummary>[]) {
      if (s.account.id == accountId) return s;
    }
    return null;
  }

  TrackedAccount? accountFor(String accountId) =>
      summaryFor(accountId)?.account;

  // --- Open person ---

  String? get openAccountId => _accountId;

  /// The month the history shows, or null.
  String? get month => _month;

  /// The date range the history shows, or null. Only one of [month] and
  /// [range] is set at a time.
  DateRange? get range => _range;

  /// True when the history shows one month or one date range.
  bool get hasPeriod => _month != null || _range != null;
  AccountHistory? get history => _history;
  bool get loadingHistory => _loadingHistory;
  LedgerProblem? get historyError => _historyError;

  // --- Recently deleted ---

  /// Null until [loadDeleted] is called.
  List<DeletedEntry>? get deleted => _deleted;

  /// Removed people. Null until [loadDeleted] is called.
  List<DeletedAccount>? get deletedPeople => _deletedPeople;
  bool get loadingDeleted => _loadingDeleted;
  LedgerProblem? get deletedError => _deletedError;

  // --- Categories ---

  /// Most recently used first. Null until [loadCategories] is called.
  List<Category>? get categories => _categories;
  bool get loadingCategories => _loadingCategories;

  /// An add, rename, or delete is on its way.
  bool get changingCategories => _changingCategories;
  LedgerProblem? get categoryError => _categoryError;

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
    final ticket = ++_accountsTicket;
    bool stale() => generation != _generation || ticket != _accountsTicket;
    _loadingAccounts = true;
    _accountsError = null;
    notifyListeners();
    try {
      final list = await _repository.listAccounts();
      if (stale()) return;
      _accountList = list;
      _accessDenied = false;
      _forgetMissingPeople(list);
    } on LedgerException catch (e) {
      if (stale()) return;
      switch (e.code) {
        case LedgerErrorCode.notSignedIn:
          _expireSession();
        case LedgerErrorCode.forbidden:
          _accountList = null;
          _accessDenied = true;
        case LedgerErrorCode.invalidInput:
        case LedgerErrorCode.noReply:
        case LedgerErrorCode.storageFull:
          _accountsError = _problemFor(e.code);
      }
    } catch (_) {
      if (!stale()) _accountsError = LedgerProblem.unexpected;
    } finally {
      if (!stale()) {
        _loadingAccounts = false;
        notifyListeners();
      }
    }
  }

  Future<void> openAccount(String accountId) async {
    if (_accountId != accountId) {
      _history = null;
      _month = null;
      _range = null;
    }
    _accountId = accountId;
    await refreshHistory();
  }

  /// [month] is `YYYY-MM`, or null for all months. Clears the date range.
  Future<void> setMonth(String? month) async {
    _month = month;
    _range = null;
    await refreshHistory();
  }

  /// Shows the dated entries from `from` to `to`. Clears the month.
  Future<void> setRange(DateRange range) async {
    _range = range;
    _month = null;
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
        from: _range?.from,
        to: _range?.to,
      );
      if (ticket != _historyTicket) return;
      _history = history;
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
    final ticket = ++_deletedTicket;
    bool stale() => generation != _generation || ticket != _deletedTicket;
    _loadingDeleted = true;
    _deletedError = null;
    notifyListeners();
    try {
      // Both at once. Future.wait throws the first error as it is.
      final entriesCall = _repository.listDeletedTransactions();
      final peopleCall = _repository.listDeletedAccounts();
      await Future.wait([entriesCall, peopleCall]);
      final deleted = await entriesCall;
      final people = await peopleCall;
      if (stale()) return;
      _deleted = deleted;
      _deletedPeople = people;
    } on LedgerException catch (e) {
      if (stale()) return;
      if (e.code == LedgerErrorCode.notSignedIn) {
        _expireSession();
      } else {
        _deletedError = _problemFor(e.code);
      }
    } catch (_) {
      if (!stale()) _deletedError = LedgerProblem.unexpected;
    } finally {
      if (!stale()) {
        _loadingDeleted = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadCategories() async {
    final generation = _generation;
    final ticket = ++_categoriesTicket;
    bool stale() => generation != _generation || ticket != _categoriesTicket;
    _loadingCategories = true;
    notifyListeners();
    try {
      final categories = await _repository.listCategories();
      if (stale()) return;
      _categories = categories;
      _categoryError = null;
    } on LedgerException catch (e) {
      if (stale()) return;
      if (e.code == LedgerErrorCode.notSignedIn) {
        _expireSession();
      } else {
        _categoryError = _problemFor(e.code);
      }
    } catch (_) {
      if (!stale()) _categoryError = LedgerProblem.unexpected;
    } finally {
      if (!stale()) {
        _loadingCategories = false;
        notifyListeners();
      }
    }
  }

  /// Adds [name] to the list, or finds it there. Returns the category with
  /// the list's spelling, or null when it failed ([categoryError] says why).
  Future<Category?> addCategory(String name) async {
    Category? added;
    final ok = await _changeCategories(() async {
      added = await _repository.createCategory(name: name);
    });
    return ok ? added : null;
  }

  /// Gives the category [name] the name [newName], also on its entries.
  /// Returns the renamed category, or null when it failed ([categoryError]
  /// says why).
  Future<Category?> renameCategory(String name, String newName) async {
    Category? renamed;
    final ok = await _changeCategories(() async {
      renamed = await _repository.renameCategory(name: name, newName: newName);
    });
    return ok ? renamed : null;
  }

  /// Takes [name] out of the list. Its entries then show "Deleted category".
  Future<bool> deleteCategory(String name) =>
      _changeCategories(() => _repository.deleteCategory(name: name));

  Future<bool> addAccount(String displayName) =>
      _write(AddAccountRequest(displayName.trim()));

  /// Gives a person a new name.
  Future<bool> renameAccount(String accountId, String displayName) => _write(
    RenameAccountRequest(accountId: accountId, displayName: displayName.trim()),
  );

  /// Moves a person and all their entries to "recently deleted" for
  /// [deletedEntryLifetime].
  Future<bool> deleteAccount(String accountId) =>
      _write(DeleteAccountRequest(accountId));

  /// Puts a removed person back, with their entries.
  Future<bool> restoreAccount(String accountId) =>
      _write(RestoreAccountRequest(accountId));

  /// [onSaved] gets the saved entry, also when a retry finds it saved.
  Future<bool> saveEntry(
    EntryDraft draft, {
    void Function(LedgerEntry entry)? onSaved,
  }) => _write(SaveEntryRequest(draft), onSaved: onSaved);

  /// Changes [original] to the values in [draft].
  Future<bool> editEntry(LedgerEntry original, EntryDraft draft) =>
      _write(EditEntryRequest(entryId: original.id, draft: draft));

  /// Moves [entry] to "recently deleted" for [deletedEntryLifetime].
  Future<bool> deleteEntry(LedgerEntry entry) =>
      _write(DeleteEntryRequest(accountId: entry.accountId, entryId: entry.id));

  /// Puts a removed entry back in its account.
  Future<bool> restoreEntry(String entryId) =>
      _write(RestoreEntryRequest(entryId));

  /// Puts the entries of one day of the open person in the order of
  /// [entryIds], top first. [occurredOn] is null for the undated entries.
  ///
  /// The history shows the new order at once, so the moved entry does not
  /// jump back while it saves. If the save fails, the history is loaded
  /// again and shows the order that is saved.
  Future<bool> reorderDay({
    required String accountId,
    required String? occurredOn,
    required List<String> entryIds,
  }) async {
    if (saving) return false;
    _showOrder(accountId, occurredOn, entryIds);
    final saved = await _write(
      ReorderDayRequest(
        accountId: accountId,
        occurredOn: occurredOn,
        entryIds: List.unmodifiable(entryIds),
      ),
    );
    if (!saved && accountId == _accountId) unawaited(refreshHistory());
    return saved;
  }

  /// Sends the write that got no reply again, with the same request ID.
  /// [onSaved] works as in [saveEntry].
  Future<bool> retry({void Function(LedgerEntry entry)? onSaved}) async {
    final pending = _pending;
    if (pending == null || saving) return false;
    return _send(pending, onSaved: onSaved);
  }

  /// Forgets a failed write. The next save gets a new request ID.
  ///
  /// A write that got no reply may have been saved after all, so
  /// everything shown is loaded again. Otherwise the screen could show the
  /// old balance, and a second Settle would pay it twice.
  void discardPending() {
    if (saving || (_pending == null && _saveStatus == SaveStatus.idle)) return;
    final unknown = _pending != null;
    _pending = null;
    _saveStatus = SaveStatus.idle;
    _saveError = null;
    notifyListeners();
    if (unknown && _accountList != null) unawaited(_reloadAll());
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
    _range = null;
    _history = null;
    _loadingHistory = false;
    _historyError = null;
    _deleted = null;
    _deletedPeople = null;
    _loadingDeleted = false;
    _deletedError = null;
    _categories = null;
    _loadingCategories = false;
    _changingCategories = false;
    _categoryError = null;
    _pending = null;
    _saveStatus = SaveStatus.idle;
    _saveError = null;
    reports.clear();
    search.clear();
    notifyListeners();
  }

  Future<bool> _changeCategories(Future<void> Function() change) async {
    if (_changingCategories) return false;
    final generation = _generation;
    _changingCategories = true;
    _categoryError = null;
    notifyListeners();
    try {
      await change();
    } on LedgerException catch (e) {
      if (generation != _generation) return false;
      if (e.code == LedgerErrorCode.notSignedIn) {
        _expireSession();
        return false;
      }
      _categoryError = _problemFor(e.code);
      return false;
    } catch (_) {
      if (generation == _generation) _categoryError = LedgerProblem.unexpected;
      return false;
    } finally {
      if (generation == _generation) {
        _changingCategories = false;
        notifyListeners();
      }
    }
    if (generation != _generation) return false;
    // A deleted, renamed, or re-added name changes how entries show.
    await Future.wait([
      loadCategories(),
      refreshHistory(),
      if (_deleted != null) loadDeleted(),
      reports.dataChanged(),
      search.dataChanged(),
    ]);
    return true;
  }

  Future<bool> _write(
    WriteRequest request, {
    void Function(LedgerEntry entry)? onSaved,
  }) {
    if (saving) return Future.value(false);
    // The same write again keeps its request ID, so it is counted once.
    final pending = _pending?.request == request
        ? _pending!
        : PendingWrite(request, _newRequestId());
    return _send(pending, onSaved: onSaved);
  }

  Future<bool> _send(
    PendingWrite pending, {
    void Function(LedgerEntry entry)? onSaved,
  }) async {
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
        case RenameAccountRequest(:final accountId, :final displayName):
          await _repository.updateAccount(
            accountId: accountId,
            displayName: displayName,
          );
        case DeleteAccountRequest(:final accountId):
          await _repository.deleteAccount(accountId: accountId);
          if (generation == _generation) _closeAccount(accountId);
        case RestoreAccountRequest(:final accountId):
          await _repository.restoreAccount(accountId: accountId);
        case SaveEntryRequest(:final draft):
          final saved = await _repository.createTransaction(
            accountId: draft.accountId,
            kind: draft.kind,
            amountMinor: draft.amountMinor,
            requestId: pending.requestId,
            occurredOn: draft.occurredOn,
            category: draft.category,
            detail: draft.detail,
            settlement: draft.settlement,
          );
          if (generation == _generation) onSaved?.call(saved.entry);
          _showBalance(draft.accountId, saved.balanceMinor);
        case EditEntryRequest(:final entryId, :final draft):
          final saved = await _repository.updateTransaction(
            accountId: draft.accountId,
            entryId: entryId,
            kind: draft.kind,
            amountMinor: draft.amountMinor,
            occurredOn: draft.occurredOn,
            category: draft.category,
            detail: draft.detail,
          );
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
        case ReorderDayRequest(
          :final accountId,
          :final occurredOn,
          :final entryIds,
        ):
          await _repository.reorderDay(
            accountId: accountId,
            occurredOn: occurredOn,
            entryIds: entryIds,
          );
      }
    } on LedgerException catch (e) {
      if (generation != _generation) return false;
      if (e.code == LedgerErrorCode.notSignedIn) {
        _expireSession();
        return false;
      }
      _saveStatus = SaveStatus.failed;
      _saveError = _problemFor(e.code);
      // A lost reply, or a save that ran out of storage half way, may have
      // saved part of the change: keep the request ID so a retry counts it
      // once. Other errors need new input, so the next try gets a new ID.
      final unknown =
          e.code == LedgerErrorCode.noReply ||
          e.code == LedgerErrorCode.storageFull;
      if (!unknown) _pending = null;
      notifyListeners();
      // A refused write often means the screen is out of date, for example
      // an entry of a person removed in another tab. After a full storage,
      // show what was really stored. Either way, show what is there now.
      if ((e.code == LedgerErrorCode.invalidInput ||
              e.code == LedgerErrorCode.storageFull) &&
          _accountList != null) {
        unawaited(_reloadAll());
      }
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
    await _reloadAll();
    return true;
  }

  /// Gives the open history's entries of one day the places in [entryIds].
  void _showOrder(String accountId, String? occurredOn, List<String> entryIds) {
    final history = _history;
    if (history == null || accountId != _accountId) return;
    final place = {for (final (i, id) in entryIds.indexed) id: i};
    List<HistoryItem> placed(List<HistoryItem> items) => [
      for (final item in items)
        if (item.entry.occurredOn == occurredOn && place[item.entry.id] != null)
          HistoryItem(
            item.entry.withPosition(place[item.entry.id]),
            categoryName: item.categoryName,
            categoryDeleted: item.categoryDeleted,
          )
        else
          item,
    ];
    _history = AccountHistory(
      summary: history.summary,
      entries: placed(history.entries),
      undatedEntries: placed(history.undatedEntries),
      months: history.months,
      categoryTotals: history.categoryTotals,
    );
    notifyListeners();
  }

  /// Shows the data again after all of it was replaced, for example by the
  /// data from the Google Sheet.
  Future<void> reloadAll() async {
    if (_accountList == null) return;
    discardPending();
    await _reloadAll();
  }

  /// Loads again everything a write can change.
  Future<void> _reloadAll() async {
    await Future.wait([
      loadAccounts(),
      refreshHistory(),
      if (_deleted != null) loadDeleted(),
      // Saving an entry moves its category to the top.
      if (_categories != null) loadCategories(),
      reports.dataChanged(),
      search.dataChanged(),
    ]);
  }

  /// The reports and the search forget a chosen person who is not in the
  /// list any more, for example after a removal whose reply was lost.
  void _forgetMissingPeople(AccountList list) {
    bool missing(String? id) =>
        id != null && !list.accounts.any((s) => s.account.id == id);
    final reportPerson = reports.accountId;
    if (missing(reportPerson)) {
      reports.forgetPerson(reportPerson!);
      unawaited(reports.dataChanged());
    }
    final searchPerson = search.search.accountId;
    if (missing(searchPerson)) {
      search.forgetPerson(searchPerson!);
      unawaited(search.dataChanged());
    }
  }

  static LedgerProblem _problemFor(LedgerErrorCode code) =>
      ledgerProblemFor(code);

  /// Forgets a removed person: their line goes away at once, and the
  /// history is no longer loaded for them.
  void _closeAccount(String accountId) {
    reports.forgetPerson(accountId);
    search.forgetPerson(accountId);
    final list = _accountList;
    if (list != null) {
      _accountList = AccountList(
        accounts: [
          for (final s in list.accounts)
            if (s.account.id != accountId) s,
        ],
      );
    }
    if (_accountId != accountId) return;
    _historyTicket++;
    _accountId = null;
    _month = null;
    _range = null;
    _history = null;
    _loadingHistory = false;
    _historyError = null;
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
