import 'package:flutter/foundation.dart';

import '../repositories/settings_store.dart';

/// The languages the app is translated into.
enum AppLanguage {
  english('en', 'English'),
  indonesian('id', 'Bahasa Indonesia');

  const AppLanguage(this.code, this.nativeName);

  final String code;

  /// The name in the language itself, so anyone can find their own.
  final String nativeName;

  static AppLanguage? fromCode(String? code) {
    for (final language in values) {
      if (language.code == code) return language;
    }
    return null;
  }
}

/// The app language and how amounts are shown. Until the user picks a
/// language, the app follows the device.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._store)
    : _language = AppLanguage.fromCode(_store.loadLanguage()),
      _showCents = _store.loadShowCents();

  final SettingsStore _store;
  AppLanguage? _language;
  bool _showCents;

  /// Null means "follow the device".
  AppLanguage? get language => _language;

  Future<void> setLanguage(AppLanguage language) async {
    if (language == _language) return;
    _language = language;
    notifyListeners();
    await _store.saveLanguage(language.code);
  }

  /// Off: amounts are rounded down to whole numbers on screen. The saved
  /// amounts keep their cents either way.
  bool get showCents => _showCents;

  Future<void> setShowCents(bool show) async {
    if (show == _showCents) return;
    _showCents = show;
    notifyListeners();
    await _store.saveShowCents(show);
  }
}
