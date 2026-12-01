import 'package:flutter/foundation.dart';

import '../repositories/ledger_repository.dart';
import 'ledger_view_model.dart';

/// The periods the reports screen offers.
enum ReportPeriod {
  /// This month and the 5 before it. The default.
  lastSixMonths,

  /// This month and the 11 before it.
  lastTwelveMonths,
  thisYear,
  lastYear,
  allTime,
}

/// Loads the report for the reports screen: a period, and everyone or one
/// person. The repository calculates every number.
///
/// [LedgerViewModel] owns it: it reloads the report after a change and
/// clears it on sign-out.
class ReportViewModel extends ChangeNotifier {
  ReportViewModel(
    this._repository, {
    DateTime Function()? now,
    this.onSessionExpired,
  }) : _now = now ?? DateTime.now;

  final LedgerRepository _repository;
  final DateTime Function() _now;
  final VoidCallback? onSessionExpired;

  int _ticket = 0;
  bool _open = false;

  /// The period a report starts with.
  static const defaultPeriod = ReportPeriod.lastSixMonths;

  ReportPeriod _period = defaultPeriod;
  String? _accountId;
  Report? _report;
  bool _loading = false;
  LedgerProblem? _error;

  ReportPeriod get period => _period;

  /// The person, or null for everyone.
  String? get accountId => _accountId;

  /// Null until the first load finishes.
  Report? get report => _report;
  bool get loading => _loading;
  LedgerProblem? get error => _error;

  /// The dates of [period], from the 1st of its first month to the last day
  /// of its last month. Null for all time.
  ({String from, String to})? rangeOf(ReportPeriod period) {
    final today = _now();
    String iso(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
    // Day 0 of the next month is the last day of this one.
    final endOfMonth = DateTime(today.year, today.month + 1, 0);
    return switch (period) {
      ReportPeriod.lastSixMonths => (
        from: iso(DateTime(today.year, today.month - 5)),
        to: iso(endOfMonth),
      ),
      ReportPeriod.lastTwelveMonths => (
        from: iso(DateTime(today.year, today.month - 11)),
        to: iso(endOfMonth),
      ),
      ReportPeriod.thisYear => (
        from: iso(DateTime(today.year)),
        to: iso(DateTime(today.year, 12, 31)),
      ),
      ReportPeriod.lastYear => (
        from: iso(DateTime(today.year - 1)),
        to: iso(DateTime(today.year - 1, 12, 31)),
      ),
      ReportPeriod.allTime => null,
    };
  }

  /// The reports screen opened: load, and reload after changes until
  /// [close].
  Future<void> open() {
    _open = true;
    return load();
  }

  /// The reports screen closed: no more reloads.
  void close() => _open = false;

  Future<void> setPeriod(ReportPeriod period) {
    _period = period;
    return load();
  }

  /// [accountId] is a person, or null for everyone.
  Future<void> setPerson(String? accountId) {
    _accountId = accountId;
    return load();
  }

  Future<void> load() async {
    final ticket = ++_ticket;
    final range = rangeOf(_period);
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final report = await _repository.getReport(
        accountId: _accountId,
        from: range?.from,
        to: range?.to,
      );
      if (ticket != _ticket) return;
      _report = report;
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
    if (_open) await load();
  }

  /// A removed person can no longer be picked: show everyone instead.
  void forgetPerson(String accountId) {
    if (_accountId == accountId) _accountId = null;
  }

  /// Forgets everything. Used on sign-out.
  void clear() {
    _ticket++;
    _open = false;
    _period = defaultPeriod;
    _accountId = null;
    _report = null;
    _loading = false;
    _error = null;
    notifyListeners();
  }
}
