import 'package:shared_preferences/shared_preferences.dart';

/// Choices that belong to this device, in local and remote mode alike.
/// "Reset sample data" does not touch them.
class SettingsStore {
  SettingsStore(this._prefs);

  static const _languageKey = 'settings.language';
  static const _showCentsKey = 'settings.show_cents';
  static const _themeKey = 'settings.theme';
  static const _entryOrderKey = 'settings.entry_order';
  static const _sheetLinkKey = 'settings.sheet_link';
  static const _sheetKeyKey = 'settings.sheet_key';

  final SharedPreferences _prefs;

  static Future<SettingsStore> open() async =>
      SettingsStore(await SharedPreferences.getInstance());

  /// A language code such as `en`, or null when the user never picked one.
  String? loadLanguage() => _prefs.getString(_languageKey);

  Future<void> saveLanguage(String code) =>
      _prefs.setString(_languageKey, code);

  /// Off until the user turns it on.
  bool loadShowCents() => _prefs.getBool(_showCentsKey) ?? false;

  Future<void> saveShowCents(bool show) => _prefs.setBool(_showCentsKey, show);

  /// The theme name, such as `ocean`, or null when the user never picked
  /// one.
  String? loadTheme() => _prefs.getString(_themeKey);

  Future<void> saveTheme(String name) => _prefs.setString(_themeKey, name);

  /// The entry order name, such as `oldestDate`, or null.
  String? loadEntryOrder() => _prefs.getString(_entryOrderKey);

  Future<void> saveEntryOrder(String name) =>
      _prefs.setString(_entryOrderKey, name);

  /// The Google Sheet's Apps Script link and secret key, or null.
  ({String link, String key})? loadSheetLink() {
    final link = _prefs.getString(_sheetLinkKey);
    final key = _prefs.getString(_sheetKeyKey);
    if (link == null || key == null) return null;
    return (link: link, key: key);
  }

  Future<void> saveSheetLink(String link, String key) async {
    await _prefs.setString(_sheetLinkKey, link);
    await _prefs.setString(_sheetKeyKey, key);
  }

  Future<void> removeSheetLink() async {
    await _prefs.remove(_sheetLinkKey);
    await _prefs.remove(_sheetKeyKey);
  }
}
