import 'package:shared_preferences/shared_preferences.dart';

/// Choices that belong to this device, in local and remote mode alike.
/// "Reset sample data" does not touch them.
class SettingsStore {
  SettingsStore(this._prefs);

  static const _languageKey = 'settings.language';
  static const _showCentsKey = 'settings.show_cents';
  static const _themeKey = 'settings.theme';
  static const _entryOrderKey = 'settings.entry_order';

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
}
