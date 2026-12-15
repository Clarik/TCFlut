import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How a full storage answers a write.
enum FullMode {
  /// Writes work.
  off,

  /// The write throws, as the browser's localStorage does when it is full
  /// (QuotaExceededError).
  throws,

  /// The write returns false, as Android does when it cannot store it.
  refuses,
}

/// SharedPreferences whose writes can fail like a full storage. Reads go
/// to the real (mock) values. Like the real class, a failed write still
/// changes the memory copy until [reload], so tests see that problem too.
class FullStoragePrefs extends Fake implements SharedPreferences {
  FullStoragePrefs(this._prefs);

  final SharedPreferences _prefs;
  FullMode mode = FullMode.off;

  /// Values written but not stored, as SharedPreferences keeps them.
  final _unsaved = <String, String>{};

  @override
  String? getString(String key) => _unsaved[key] ?? _prefs.getString(key);

  @override
  Future<bool> setString(String key, String value) async {
    switch (mode) {
      case FullMode.off:
        _unsaved.remove(key);
        return _prefs.setString(key, value);
      case FullMode.throws:
        _unsaved[key] = value;
        throw Exception('QuotaExceededError: the quota has been exceeded.');
      case FullMode.refuses:
        _unsaved[key] = value;
        return false;
    }
  }

  @override
  Future<bool> remove(String key) {
    _unsaved.remove(key);
    return _prefs.remove(key);
  }

  @override
  Future<void> reload() {
    _unsaved.clear();
    return _prefs.reload();
  }

  @override
  Set<String> getKeys() => _prefs.getKeys();
}
