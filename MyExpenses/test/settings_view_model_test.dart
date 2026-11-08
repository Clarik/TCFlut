import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/repositories/settings_store.dart';
import 'package:my_expenses/view_models/settings_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SettingsViewModel> open() async =>
      SettingsViewModel(await SettingsStore.open());

  test('a new device: follow the device, newest date first', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = await open();
    expect(settings.theme, AppTheme.system);
    expect(settings.entryOrder, EntryOrder.newestDate);
    expect(settings.language, isNull);
    expect(settings.showCents, isFalse);
  });

  test('the theme and the order are saved for the next start', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = await open();
    var changes = 0;
    settings.addListener(() => changes++);

    await settings.setTheme(AppTheme.ocean);
    await settings.setEntryOrder(EntryOrder.recentlyAdded);
    // The same choice again changes nothing.
    await settings.setTheme(AppTheme.ocean);
    expect(changes, 2);

    final reopened = await open();
    expect(reopened.theme, AppTheme.ocean);
    expect(reopened.entryOrder, EntryOrder.recentlyAdded);
  });

  test('unknown saved values fall back to the defaults', () async {
    SharedPreferences.setMockInitialValues({
      'settings.theme': 'neon',
      'settings.entry_order': 'random',
    });
    final settings = await open();
    expect(settings.theme, AppTheme.system);
    expect(settings.entryOrder, EntryOrder.newestDate);
  });
}
