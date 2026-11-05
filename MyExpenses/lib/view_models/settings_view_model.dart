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

/// The app language. Until the user picks one, the app follows the device.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._store)
    : _language = AppLanguage.fromCode(_store.loadLanguage());

  final SettingsStore _store;
  AppLanguage? _language;

  /// Null means "follow the device".
  AppLanguage? get language => _language;

  Future<void> setLanguage(AppLanguage language) async {
    if (language == _language) return;
    _language = language;
    notifyListeners();
    await _store.saveLanguage(language.code);
  }
}
