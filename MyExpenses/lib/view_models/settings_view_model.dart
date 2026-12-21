import 'package:flutter/foundation.dart';

import '../repositories/settings_store.dart';
import 'entry_order.dart';

export 'entry_order.dart' show EntryOrder;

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

/// The look of the app.
enum AppTheme {
  /// Light or dark, as the device is set.
  system,
  light,
  dark,

  /// Light, with soft blue colors.
  ocean;

  /// The theme saved as [name], or [system] for an unknown name.
  static AppTheme fromName(String? name) => values.asNameMap()[name] ?? system;
}

/// The app language, theme, entry order, and how amounts are shown. Until
/// the user picks a language or a theme, the app follows the device.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._store)
    : _language = AppLanguage.fromCode(_store.loadLanguage()),
      _showCents = _store.loadShowCents(),
      _theme = AppTheme.fromName(_store.loadTheme()),
      _entryOrder = EntryOrder.fromName(_store.loadEntryOrder()),
      _sheetLink = _store.loadSheetLink();

  final SettingsStore _store;
  AppLanguage? _language;
  bool _showCents;
  AppTheme _theme;
  EntryOrder _entryOrder;
  ({String link, String key})? _sheetLink;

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

  AppTheme get theme => _theme;

  Future<void> setTheme(AppTheme theme) async {
    if (theme == _theme) return;
    _theme = theme;
    notifyListeners();
    await _store.saveTheme(theme.name);
  }

  /// How entry lists are sorted. Newest date first until the user picks.
  EntryOrder get entryOrder => _entryOrder;

  Future<void> setEntryOrder(EntryOrder order) async {
    if (order == _entryOrder) return;
    _entryOrder = order;
    notifyListeners();
    await _store.saveEntryOrder(order.name);
  }

  /// The Google Sheet's Apps Script link and secret key, or null. Saved on
  /// this device only. Save and remove it through SyncViewModel, which
  /// also ends the connection with the old Sheet.
  ({String link, String key})? get sheetLink => _sheetLink;

  /// Saves the trimmed [link] and [key]. Returns false, and saves nothing,
  /// when the link is not an Apps Script web app link or the key is empty.
  Future<bool> saveSheetLink(String link, String key) async {
    final cleanLink = link.trim();
    final cleanKey = key.trim();
    if (!isSheetLink(cleanLink) || cleanKey.isEmpty) return false;
    _sheetLink = (link: cleanLink, key: cleanKey);
    notifyListeners();
    await _store.saveSheetLink(cleanLink, cleanKey);
    return true;
  }

  Future<void> removeSheetLink() async {
    if (_sheetLink == null) return;
    _sheetLink = null;
    notifyListeners();
    await _store.removeSheetLink();
  }
}

/// True for an Apps Script web app link:
/// `https://script.google.com/macros/s/<id>/exec`, or for a Google
/// Workspace account `https://script.google.com/a/macros/<domain>/s/<id>/exec`.
bool isSheetLink(String link) {
  final uri = Uri.tryParse(link.trim());
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host != 'script.google.com' ||
      uri.hasPort ||
      uri.userInfo.isNotEmpty) {
    return false;
  }
  final path = uri.pathSegments;
  bool app(int at) =>
      path.length == at + 3 &&
      path[at] == 's' &&
      path[at + 1].isNotEmpty &&
      path[at + 2] == 'exec';
  return (path.length == 4 && path[0] == 'macros' && app(1)) ||
      (path.length == 6 &&
          path[0] == 'a' &&
          path[1] == 'macros' &&
          path[2].isNotEmpty &&
          app(3));
}
