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

  test('the Google Sheet link is checked, saved, and removed', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = await open();
    expect(settings.sheetLink, isNull);

    const link = 'https://script.google.com/macros/s/AKfy123/exec';
    expect(
      await settings.saveSheetLink('https://example.com/exec', 'k'),
      isFalse,
    );
    expect(await settings.saveSheetLink(link, '  '), isFalse);
    expect(settings.sheetLink, isNull);

    expect(await settings.saveSheetLink(' $link ', ' secret '), isTrue);
    expect((await open()).sheetLink, (link: link, key: 'secret'));

    await settings.removeSheetLink();
    expect((await open()).sheetLink, isNull);
  });

  test('which links are Apps Script web app links', () {
    expect(isSheetLink('https://script.google.com/macros/s/AKfy/exec'), isTrue);
    expect(
      isSheetLink('https://script.google.com/a/macros/example.com/s/AKfy/exec'),
      isTrue,
    );
    expect(isSheetLink('http://script.google.com/macros/s/AKfy/exec'), isFalse);
    expect(isSheetLink('https://script.google.com/macros/s/AKfy/dev'), isFalse);
    expect(isSheetLink('https://evil.com/macros/s/AKfy/exec'), isFalse);
    expect(isSheetLink('not a link'), isFalse);
    // The ID must be there, in the right place, with no port or login.
    expect(isSheetLink('https://script.google.com/macros/s//exec'), isFalse);
    expect(isSheetLink('https://script.google.com/x/y/macros/exec'), isFalse);
    expect(
      isSheetLink('https://script.google.com:444/macros/s/A/exec'),
      isFalse,
    );
    expect(isSheetLink('https://u@script.google.com/macros/s/A/exec'), isFalse);
    expect(
      isSheetLink('https://script.google.com/a/macros//s/A/exec'),
      isFalse,
    );
    expect(
      isSheetLink('https://script.google.com/a/example.com/macros/s/A/exec'),
      isFalse,
    );
  });
}
