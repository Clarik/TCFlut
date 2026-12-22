import 'package:flutter/foundation.dart';

import '../repositories/ledger_repository.dart';
import 'ledger_view_model.dart';

/// Runs entry searches for the search screen. The repository does the
/// matching and the totals.
///
/// [LedgerViewModel] owns it: it searches again after a change and clears
/// it on sign-out.
class SearchViewModel extends ChangeNotifier {
  SearchViewModel(this._repository, {this.onSessionExpired});

  final LedgerRepository _repository;
  final VoidCallback? onSessionExpired;

  int _ticket = 0;
  bool _open = false;

  /// Counts the opened search screens, so one that is still closing cannot
  /// close the next one.
  int _screen = 0;

  /// The main screen's search, kept while a person's search is open.
  EntrySearch? _kept;
  EntrySearch _search = const EntrySearch();
  SearchResult? _result;
  bool _loading = false;
  LedgerProblem? _error;

  EntrySearch get search => _search;

  /// The result of the last search. Null until the first one finishes.
  SearchResult? get result => _result;
  bool get loading => _loading;
  LedgerProblem? get error => _error;

  /// A search screen starts, before its first frame. Without [accountId] it
  /// goes on with the last search. With it, it starts new with only that
  /// person, and [close] brings the last search back. Returns the number to
  /// give to [close].
  int start({String? accountId}) {
    _restore();
    if (accountId != null) {
      _kept = _search;
      _replace(EntrySearch(accountId: accountId));
    }
    return ++_screen;
  }

  void _restore() {
    final kept = _kept;
    if (kept == null) return;
    _kept = null;
    _replace(kept);
  }

  /// Another search, with nothing found yet. A running one is ignored.
  void _replace(EntrySearch search) {
    _ticket++;
    _search = search;
    _result = null;
    _loading = false;
    _error = null;
  }

  /// The search screen opened: search, and search again after changes
  /// until [close].
  Future<void> open() {
    _open = true;
    return _run();
  }

  /// The search screen closed: no more searches after changes.
  void close(int screen) {
    if (screen != _screen) return;
    _open = false;
    _restore();
  }

  /// Searches for [search]. The same search again does nothing.
  Future<void> setSearch(EntrySearch search) async {
    if (search == _search && _result != null) return;
    _search = search;
    await _run();
  }

  Future<void> _run() async {
    final ticket = ++_ticket;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _repository.searchTransactions(_search);
      if (ticket != _ticket) return;
      _result = result;
    } on LedgerException catch (e) {
      if (ticket != _ticket) return;
      if (e.code == LedgerErrorCode.notSignedIn) {
        onSessionExpired?.call();
        return;
      }
      _error = ledgerProblemFor(e.code);
    } catch (_) {
      if (ticket == _ticket) _error = LedgerProblem.unexpected;
    } finally {
      if (ticket == _ticket) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  /// Called after any change to the records.
  Future<void> dataChanged() async {
    if (_open) await _run();
  }

  /// A removed person can no longer be a filter.
  void forgetPerson(String accountId) {
    if (_search.accountId != accountId) return;
    _search = EntrySearch(
      text: _search.text,
      category: _search.category,
      kind: _search.kind,
      from: _search.from,
      to: _search.to,
    );
  }

  /// Forgets everything. Used on sign-out.
  void clear() {
    _open = false;
    _kept = null;
    _replace(const EntrySearch());
    notifyListeners();
  }
}
