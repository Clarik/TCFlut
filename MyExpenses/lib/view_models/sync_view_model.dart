import 'package:flutter/foundation.dart';

import '../repositories/sync/sheet_client.dart' show SheetInfo;
import '../repositories/sync/sheet_sync_exception.dart';
import '../repositories/sync/sheet_sync_service.dart';
import '../repositories/sync/sync_state.dart';
import 'settings_view_model.dart';

export '../repositories/sync/sheet_client.dart' show SheetInfo;
export '../repositories/sync/sheet_sync_exception.dart';
export '../repositories/sync/sheet_sync_service.dart'
    show ConnectResult, Connected, NeedsChoice, ConnectFailed;

enum SyncStatus {
  /// No link is saved.
  off,

  /// A link is saved, but the user has not chosen which data to keep.
  needsConnect,

  running,

  /// The Sheet was changed by another device.
  conflict,

  /// See [SyncViewModel.problem].
  failed,

  /// Changes are saved here and will be sent soon.
  waiting,

  done,
}

/// The Google Sheet link, and how the copy in the Sheet is doing.
class SyncViewModel extends ChangeNotifier {
  SyncViewModel({
    required this._service,
    required this._settings,
    required this._onDataLoaded,
  }) {
    _service.addListener(notifyListeners);
    _settings.addListener(notifyListeners);
  }

  final SheetSyncService _service;
  final SettingsViewModel _settings;

  /// Shows the data again after it came from the Sheet.
  final Future<void> Function() _onDataLoaded;

  @override
  void dispose() {
    _service.removeListener(notifyListeners);
    _settings.removeListener(notifyListeners);
    super.dispose();
  }

  SyncStatus get status {
    if (_settings.sheetLink == null) return SyncStatus.off;
    if (_service.running) return SyncStatus.running;
    final state = _service.state;
    if (state.connected && state.pause == SyncPause.conflict) {
      return SyncStatus.conflict;
    }
    if (problem != null) return SyncStatus.failed;
    if (!state.connected) return SyncStatus.needsConnect;
    return state.waiting > 0 ? SyncStatus.waiting : SyncStatus.done;
  }

  SheetSyncException? get problem =>
      _service.problem ??
      // Also after a restart of the app.
      (_service.state.pause == SyncPause.badKey
          ? const SheetSyncException(SheetSyncCode.badKey)
          : null);

  /// The Sheet and this device have been the same at least once.
  bool get connected => _service.state.connected;

  /// How many changes are not in the Sheet yet.
  int get waiting => _service.state.waiting;

  /// When the Sheet and this device were last the same.
  DateTime? get lastOkAt => _service.state.lastOkAt;

  ({int people, int entries}) get deviceCounts => _service.deviceCounts;

  /// Saves the link and the key. Another link means another Sheet, so the
  /// old connection ends first. Returns false when they are not valid.
  Future<bool> saveLink(String link, String key) async {
    final clean = link.trim();
    if (!isSheetLink(clean) || key.trim().isEmpty) return false;
    final old = _settings.sheetLink;
    if (old != null && old.link != clean) await _service.disconnect();
    return _settings.saveSheetLink(clean, key);
  }

  Future<void> removeLink() async {
    await _settings.removeSheetLink();
    await _service.disconnect();
  }

  Future<ConnectResult> connect() => _service.connect();

  /// "Sync now", when the device is connected.
  Future<bool> syncNow() => _service.syncNow();

  /// Copies this device's data over what the user saw in [sheet].
  Future<bool> replaceSheet(SheetInfo sheet) => _service.replaceSheet(sheet);

  /// Replaces this device's data with the Sheet's.
  Future<bool> loadSheet() async {
    final done = await _service.loadSheet();
    if (done) await _onDataLoaded();
    return done;
  }

  /// The app started, or came back to the front.
  Future<void> resume() => _service.resume();
}
