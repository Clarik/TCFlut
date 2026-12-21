import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../ledger_repository.dart' show LedgerException;
import '../local/local_store.dart';
import 'sheet_client.dart';
import 'sheet_sync_exception.dart';
import 'sync_state.dart';

/// What [SheetSyncService.connect] found.
sealed class ConnectResult {
  const ConnectResult();
}

/// The Sheet and this device go on where they were.
class Connected extends ConnectResult {
  const Connected();
}

/// The user must choose: load the Sheet, or copy this device's data to it.
class NeedsChoice extends ConnectResult {
  const NeedsChoice(this.sheet);

  final SheetInfo sheet;
}

/// See [SheetSyncService.problem].
class ConnectFailed extends ConnectResult {
  const ConnectFailed();
}

/// Keeps the Google Sheet a copy of this device's data.
///
/// The app never waits for it: a change is saved on the device first, and a
/// full copy is sent a few seconds later. Nothing is merged. When another
/// device changed the Sheet, sending stops until the user chooses a side.
class SheetSyncService extends ChangeNotifier {
  SheetSyncService({
    required this._store,
    required this._client,
    DateTime Function()? now,
    String Function()? newId,
  }) : _now = now ?? DateTime.now,
       _newId = newId ?? (() => const Uuid().v4());

  /// Quick changes one after another are sent together.
  static const sendDelay = Duration(seconds: 3);

  /// The waits after a failure. The last one repeats.
  static const retryDelays = [
    Duration(seconds: 10),
    Duration(seconds: 30),
    Duration(minutes: 2),
    Duration(minutes: 5),
  ];

  final LocalStore _store;

  /// The client for the saved link, or null when there is none.
  final SheetClient? Function() _client;
  final DateTime Function() _now;
  final String Function() _newId;

  Timer? _timer;
  int _failures = 0;
  int _running = 0;
  bool _disposed = false;
  Future<void> _queue = Future.value();
  SheetSyncException? _problem;

  SyncState get state => _store.syncState;
  bool get running => _running > 0;

  /// Why the last sync failed, or null.
  SheetSyncException? get problem => _problem;

  /// The data that would be sent now, for the questions to the user.
  ({int people, int entries}) get deviceCounts => (
    people: _store.loadAccounts().length,
    entries: _store.loadEntries().length,
  );

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }

  /// The user changed something. Never throws: the change itself is saved.
  Future<void> changed() async {
    if (_client() == null) return;
    try {
      await _store.updateSync((s) => s.withChange());
    } on LedgerException {
      // The storage is full. The next change that fits is sent with this
      // one in it.
      _problem = const SheetSyncException(SheetSyncCode.storageFull);
    }
    _notify();
    _sendAfter(sendDelay);
  }

  /// Sends what is still waiting, at the start of the app and when it comes
  /// back to the front.
  Future<void> resume() async {
    if (_disposed || running) return;
    await _sendWaiting();
  }

  /// The button: sends what is waiting, or checks that the Sheet still has
  /// this device's data.
  Future<bool> syncNow() async {
    final done = await _run((client) async {
      final state = await _store.updateSync(
        (s) => s.withPause(
          // The user may have corrected the key in the script.
          s.pause == SyncPause.badKey ? SyncPause.none : s.pause,
        ),
      );
      if (state.waiting > 0 || state.sentId != null) {
        await _send(client);
        return true;
      }
      final sheet = await client.ping();
      if (sheet.revision != state.revision) {
        throw const SheetSyncException(SheetSyncCode.conflict);
      }
      await _confirm(state, sheet.revision, state.synced);
      return true;
    });
    return done ?? false;
  }

  /// Looks at the Sheet, after the link is saved or after a conflict.
  Future<ConnectResult> connect() async {
    final result = await _run<ConnectResult>((client) async {
      final sheet = await client.ping();
      await _store.reload();
      final state = _store.syncState;
      if (state.sentId != null && state.sentId == sheet.lastPushId) {
        // The last push did arrive; only its reply was lost.
        await _confirm(state, sheet.revision, state.sentChanges);
        return const Connected();
      }
      if (state.connected && state.revision == sheet.revision) {
        await _confirm(state, sheet.revision, state.synced);
        return const Connected();
      }
      // The key works, so an older "wrong key" is over.
      await _store.updateSync(
        (s) => s.withPause(s.connected ? SyncPause.conflict : SyncPause.none),
      );
      return NeedsChoice(sheet);
    });
    if (result is Connected) await _sendWaiting();
    return result ?? const ConnectFailed();
  }

  /// Copies this device's data over what the user saw in [sheet]. When the
  /// Sheet changed after that, it fails with a conflict and changes nothing.
  Future<bool> replaceSheet(SheetInfo sheet) async {
    final done = await _run((client) async {
      await _push(client, sheet.revision);
      return true;
    });
    return done ?? false;
  }

  /// Replaces this device's data with the Sheet's.
  Future<bool> loadSheet() async {
    final done = await _run((client) async {
      final before = state.connectionId;
      final pulled = await client.pull();
      await _store.reload();
      // The link was removed, or the test data was reset, in the meantime.
      if (_client() == null || state.connectionId != before) return false;
      await _store.replaceAll(pulled.snapshot);
      await _store.updateSync(
        (s) => SyncState(
          connectionId: _newId(),
          revision: pulled.revision,
          lastOkAt: _now(),
        ),
      );
      return true;
    });
    return done ?? false;
  }

  /// Forgets the connection: another link, no link, or other test data.
  Future<void> disconnect() async {
    _timer?.cancel();
    _problem = null;
    _failures = 0;
    await _store.clearSync();
    _notify();
  }

  /// Another part of the app cleared the connection.
  void refresh() {
    if (!state.connected) {
      _timer?.cancel();
      _problem = null;
    }
    _notify();
  }

  // ---

  Future<void> _sendWaiting() async {
    if (_client() == null) return;
    await _store.reload();
    if (_disposed || !_maySend(_store.syncState)) return;
    await _run((client) async {
      if (_maySend(_store.syncState)) await _send(client);
      return true;
    });
  }

  static bool _maySend(SyncState state) =>
      state.connected && state.pause == SyncPause.none && state.waiting > 0;

  /// Sends the waiting changes from the revision this device knows.
  Future<void> _send(SheetClient client) async {
    final mine = <String>{};
    for (var attempt = 1; ; attempt++) {
      await _store.reload();
      final state = _store.syncState;
      final sent = state.sentId;
      if (sent != null) {
        // No reply came for this one. If it did arrive, go on from there.
        // It must not simply be sent again: there may be newer changes.
        mine.add(sent);
        final sheet = await client.ping();
        if (sheet.lastPushId == sent) {
          await _confirm(state, sheet.revision, state.sentChanges);
        }
      }
      final now = _store.syncState;
      final base = now.revision;
      if (base == null || (sent != null && now.waiting == 0)) return;
      try {
        await _push(client, base);
        return;
      } on SheetSyncException catch (e) {
        if (e.code != SheetSyncCode.conflict || attempt == 3) rethrow;
        final sheet = await client.ping();
        await _store.reload();
        final after = _store.syncState;
        // Another tab of this browser was first: it has the same data.
        final byOtherTab =
            after.revision != base && after.revision == sheet.revision;
        // An older push of this device arrived late.
        final byThisDevice = mine.contains(sheet.lastPushId);
        if (byThisDevice) {
          await _confirm(after, sheet.revision, after.synced);
        } else if (!byOtherTab) {
          rethrow;
        }
      }
    }
  }

  Future<void> _push(SheetClient client, int base) async {
    final id = _newId();
    final state = await _store.updateSync(
      (s) => s.sending(id, s.connectionId ?? _newId()),
    );
    // No waiting between the two: the data has exactly these changes.
    final snapshot = _store.exportSnapshot();
    final revision = await client.push(
      snapshot: snapshot,
      baseRevision: base,
      pushId: id,
      deviceId: state.connectionId!,
    );
    await _confirm(state, revision, state.sentChanges);
  }

  /// Notes that the Sheet has the first [changes] changes, unless the
  /// connection was ended in the meantime.
  Future<void> _confirm(SyncState before, int revision, int changes) =>
      _store.updateSync(
        (s) => s.connectionId != before.connectionId
            ? s
            : s.confirmed(
                revision: revision,
                changes: changes,
                at: _now(),
                id: before.sentId,
              ),
      );

  /// Runs [action] after the ones before it. Null when it failed; then
  /// [problem] says why.
  Future<T?> _run<T extends Object>(
    Future<T> Function(SheetClient client) action,
  ) {
    final result = _queue.then((_) async {
      final client = _client();
      if (client == null || _disposed) return null;
      _timer?.cancel();
      _running++;
      _notify();
      SheetSyncException? problem;
      T? value;
      try {
        value = await action(client);
      } on SheetSyncException catch (e) {
        problem = e;
      } on LedgerException {
        problem = const SheetSyncException(SheetSyncCode.storageFull);
      } catch (_) {
        problem = const SheetSyncException(SheetSyncCode.unexpected);
      }
      _problem = problem;
      _running--;
      await _afterRun(problem);
      _notify();
      return value;
    });
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> _afterRun(SheetSyncException? problem) async {
    if (problem == null) {
      _failures = 0;
      // Changes made while it ran.
      if (_maySend(state)) _sendAfter(sendDelay);
      return;
    }
    final pause = switch (problem.code) {
      SheetSyncCode.conflict => SyncPause.conflict,
      SheetSyncCode.badKey => SyncPause.badKey,
      _ => null,
    };
    if (pause != null) {
      try {
        await _store.updateSync((s) => s.withPause(pause));
      } on LedgerException {
        // The next try finds the same problem.
      }
      return;
    }
    if (!_maySend(state)) return;
    _sendAfter(retryDelays[_failures.clamp(0, retryDelays.length - 1)]);
    _failures++;
  }

  void _sendAfter(Duration delay) {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(delay, () => unawaited(_sendWaiting()));
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }
}
