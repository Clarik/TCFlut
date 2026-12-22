// The layout checker: opens every screen and popup on the screens the app
// is used on, in English and Indonesian, with the longest names and the
// largest amounts, and fails when anything overflows or sticks out of the
// screen.
//
// Run only this check: flutter test test/layout_check_test.dart
//
// The test font draws every letter as a wide square, so text is wider here
// than on a real screen: what fits here fits on the device.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show FontLoader, LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_expenses/app.dart';
import 'package:my_expenses/repositories/ledger_repository.dart'
    show maxAmountMinor;
import 'package:my_expenses/repositories/local/local_auth_repository.dart';
import 'package:my_expenses/repositories/local/local_ledger_repository.dart';
import 'package:my_expenses/repositories/local/local_store.dart';
import 'package:my_expenses/repositories/local/local_test_tools.dart';
import 'package:my_expenses/repositories/local/sample_data.dart';
import 'package:my_expenses/repositories/settings_store.dart';
import 'package:my_expenses/repositories/sync/sheet_client.dart';
import 'package:my_expenses/repositories/sync/sheet_sync_service.dart';
import 'package:my_expenses/repositories/sync/synced_ledger_repository.dart';
import 'package:my_expenses/view_models/auth_view_model.dart';
import 'package:my_expenses/view_models/ledger_view_model.dart';
import 'package:my_expenses/view_models/settings_view_model.dart';
import 'package:my_expenses/view_models/sync_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_sheet_script.dart';

/// A screen the app must work on. Sizes are logical pixels (dp / CSS px):
/// the part of the screen the app gets, without the browser's bars.
class Profile {
  const Profile(this.name, this.size, this.pixelRatio, {this.phone = false});

  final String name;
  final Size size;
  final double pixelRatio;

  /// A phone: also checked with the on-screen keyboard open.
  final bool phone;
}

/// The browser on a QHD monitor (2560 x 1440), full and half width, at the
/// Windows scale 100% and 125%. Phones: a 1080 x 2340 / 2400 screen (Galaxy
/// A56, vivo V19, vivo V20) is 360 to 412 dp wide, by the phone's display
/// size or screen zoom setting; in Chrome the address bar takes height.
const profiles = [
  Profile('QHD browser, 100%', Size(2560, 1290), 1),
  Profile('QHD browser, 125%', Size(2048, 1030), 1.25),
  Profile('half QHD browser, 100%', Size(1280, 1290), 1),
  Profile('half QHD browser, 125%', Size(1024, 1030), 1.25),
  Profile('Galaxy A56 app, 412 dp', Size(412, 868), 2.625, phone: true),
  Profile('Galaxy A56 Chrome, 412 dp', Size(412, 780), 2.625, phone: true),
  Profile('vivo V19 / V20 Chrome, 393 dp', Size(393, 760), 2.75, phone: true),
  Profile('zoomed phone Chrome, 360 dp', Size(360, 680), 3, phone: true),
];

/// About the height an Android keyboard takes, in dp.
const keyboardHeight = 300.0;

const longName =
    'Ni Komang Ayu Kartika Sari Dewi Puspitasari Wulandari Maharani '
    'Kusumawardhani Prameswari Anindya';
const longCategory = 'Biaya sekolah, les, buku, dan seragam anak tahun ini';

void main() {
  // A tap that misses (the button is off screen or covered) is a failure.
  setUpAll(() async {
    WidgetController.hitTestWarningShouldBeFatal = true;
    // The app's real font, so texts are measured at their real width (tests
    // otherwise draw every letter as a square of the test font).
    final plex = FontLoader('IBMPlexSans');
    for (final file in ['Regular', 'Medium']) {
      final bytes = File('assets/fonts/IBMPlexSans-$file.ttf')
          .readAsBytesSync();
      plex.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await plex.load();
    // The test font draws 16 letters 320 wide; the real one about 150.
    final probe = TextPainter(
      text: const TextSpan(
        text: 'Illinois minimum',
        style: TextStyle(fontFamily: 'IBMPlexSans', fontSize: 20),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    expect(probe.width, lessThan(250), reason: 'IBM Plex Sans did not load');
    probe.dispose();
  });
  tearDownAll(() => WidgetController.hitTestWarningShouldBeFatal = false);

  for (final language in ['en', 'id']) {
    for (final profile in profiles) {
      testWidgets('${profile.name}, $language: every screen fits', (
        tester,
      ) async {
        await _walk(tester, profile, language);
      });
    }
  }
}

Future<void> _walk(
  WidgetTester tester,
  Profile profile,
  String language,
) async {
  final where = '${profile.name}, $language';
  tester.view.physicalSize = profile.size * profile.pixelRatio;
  tester.view.devicePixelRatio = profile.pixelRatio;
  addTearDown(tester.view.reset);

  Future<void> check(String step, {bool targets = true}) =>
      _check(tester, '$where: $step', touchTargets: profile.phone && targets);
  // The system Back: closes the top dialog, popup or page.
  Future<void> back() async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  // Escape closes an open menu.
  Future<void> escape() async {
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
  }

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder.first);
    await tester.pumpAndSettle();
    await tester.tap(finder.first);
    await tester.pumpAndSettle();
  }

  await _seed(language);
  final sheet = FakeSheetScript();
  await _startApp(tester, sheet);
  await check('sign-in');

  // Not the owner.
  await _signIn(tester, 'other@test.local', 'other123');
  await check('no access');
  await tap(find.byIcon(Icons.logout));
  await check('sign-in again');

  await _signIn(tester, 'owner@test.local', 'owner123');
  await check('main screen');
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
  await check('main screen, scrolled to the end');
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
  await tester.pumpAndSettle();

  // The person with the longest name and the largest amounts.
  await tap(find.byKey(const ValueKey('account-acc-long')));
  await check('person screen');
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
  await check('person screen, scrolled');
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
  await tester.pumpAndSettle();
  await tap(find.byKey(const Key('search-person')));
  await check('search from the person screen');
  await back();
  await tap(find.byKey(const Key('sort')));
  await check('person screen, sort menu');
  await tap(find.byKey(const Key('sort-categories')));
  await check('choose categories');
  await tap(find.byKey(const ValueKey('choose-named-$longCategory')));
  await check('choose categories, one ticked');
  await tap(find.byKey(const Key('categories-done')));
  await check('person screen, one category');
  await tap(find.byKey(const ValueKey('bubble-named-$longCategory')));
  await check('person screen, the category bubble off');
  await tap(find.byKey(const Key('entry-filter-clear')));
  await tap(find.byKey(const Key('month')));
  await check('person screen, Show menu');
  await tap(find.byKey(const Key('date-range')));
  await check('date range popup');
  await tap(find.byKey(const Key('range-year')));
  // The grid scrolls: its top row is cut at the edge on purpose.
  await check('date range popup, years', targets: false);
  await back();

  // The entry form, also with the keyboard open on a phone.
  await tap(find.byKey(const Key('send')));
  await check('entry form');
  await tester.enterText(find.byKey(const Key('amount')), '999999999999.99');
  await check('entry form, largest amount');
  await tap(find.byKey(const Key('date-other')));
  // 7 days of 48 dp need a 360 dp dialog: on a 360 dp screen they are
  // 43 dp, like Flutter's own date picker. Checked on the main phones.
  await check('date dialog', targets: profile.size.width >= 390);
  await back();
  if (profile.phone) {
    tester.view.viewInsets = FakeViewPadding(
      bottom: keyboardHeight * profile.pixelRatio,
    );
    await check('entry form, keyboard open');
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
  }
  await tap(find.byKey(const Key('close-form')));
  // Typed text: the form asks before it closes.
  await check('discard question');
  await tap(find.byKey(const Key('discard-form')));
  await check('person screen after the form');

  // Edit name dialog.
  await tap(find.byKey(const Key('edit-person')));
  await check('edit name dialog');
  if (profile.phone) {
    tester.view.viewInsets = FakeViewPadding(
      bottom: keyboardHeight * profile.pixelRatio,
    );
    await check('edit name dialog, keyboard open');
    tester.view.resetViewInsets();
  }
  await back();
  await back();

  // Quick add.
  await tap(find.byKey(const Key('quick-add')));
  await check('quick add');
  await tap(find.byKey(const Key('close-form')));

  // Add person.
  await tap(find.byKey(const Key('add-person')));
  await check('add person dialog');
  await back();

  // Search, with every filter shown.
  await tap(find.byKey(const Key('open-search')));
  await check('search');
  await tester.enterText(find.byKey(const Key('search-text')), 'biaya');
  await check('search, results');
  await tap(find.byKey(const Key('filter-category')));
  await check('search, category menu');
  await escape();
  // A date range: the field shows it, with a button to clear it.
  await tap(find.byKey(const Key('filter-date')));
  await check('search, date popup');
  await tap(find.byKey(const Key('range-save')));
  await check('search, with a date range');
  await back();

  // Reports.
  await tap(find.byKey(const Key('open-reports')));
  await check('reports');
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -4000));
  await check('reports, scrolled to the end');
  await back();

  // Settings and its panels.
  for (final panel in [
    'open-categories',
    'recently-deleted',
    'open-google-sheet',
  ]) {
    await tap(find.byKey(const Key('settings')));
    await check('settings');
    await tap(find.byKey(Key(panel)));
    await check('settings panel $panel');
    await tap(find.byKey(const Key('close-panel')));
  }

  // The Google Sheet: each question, and the longest status texts.
  await tap(find.byKey(const Key('settings')));
  await tap(find.byKey(const Key('open-google-sheet')));
  await tester.enterText(
    find.byKey(const Key('sheet-link')),
    'https://script.google.com/macros/s/AKfy/exec',
  );
  await tester.enterText(find.byKey(const Key('sheet-key')), 'secret');
  await tap(find.byKey(const Key('sheet-save')));
  await check('copy to the empty Sheet question');
  await tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(FilledButton),
    ),
  );
  await check('Google Sheet, connected');
  sheet.changedElsewhere();
  await tap(find.byKey(const Key('sheet-sync')));
  await check('which data to keep question');
  await tap(find.byKey(const Key('sync-replace')));
  await check('replace the Sheet question');
  await back();
  await check('Google Sheet, conflict');
  await tap(find.byKey(const Key('sheet-restore')));
  await check('restore question');
  sheet.failWith = 'setup';
  await tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(FilledButton),
    ),
  );
  await check('Google Sheet, failed');
  await tap(find.byKey(const Key('close-panel')));
  await check('main screen with the sync icon');

  // Start empty: the welcome card takes the place of the list.
  await tap(find.byIcon(Icons.science_outlined));
  await tap(find.byKey(const Key('start-empty')));
  await check('start empty question');
  await tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(FilledButton),
    ),
  );
  await tester.pump(const Duration(seconds: 10)); // the SnackBar goes away
  expect(find.byKey(const Key('welcome')), findsOneWidget);
  await check('welcome card');
}

/// Fails with [where] when the last frames reported a layout error, such as
/// an overflow, or when a text sticks out of the screen on the left or
/// right. With [touchTargets] (phones), every button and field must also be
/// at least 48 x 48, the smallest touch target on Android.
Future<void> _check(
  WidgetTester tester,
  String where, {
  required bool touchTargets,
}) async {
  await tester.pumpAndSettle();
  final problem = tester.takeException();
  if (problem != null) fail('$where: $problem');
  if (touchTargets) {
    final targets = await androidTapTargetGuideline.evaluate(tester);
    if (!targets.passed) fail('$where: too small to tap: ${targets.reason}');
  }

  final view = tester.view;
  final width = view.physicalSize.width / view.devicePixelRatio;
  final height = view.physicalSize.height / view.devicePixelRatio;
  for (final element in find.byType(RichText).evaluate()) {
    final box = element.renderObject;
    if (box is! RenderBox || !box.hasSize || !box.attached) continue;
    final rect = MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
    // Scrolled away, or in a row that scrolls sideways on purpose.
    if (rect.isEmpty || rect.bottom <= 0 || rect.top >= height) continue;
    if (_inSidewaysScroll(element)) continue;
    if (rect.left < -0.5 || rect.right > width + 0.5) {
      final text = (element.widget as RichText).text.toPlainText();
      fail('$where: "$text" goes past the screen edge ($rect, width $width)');
    }
  }
}

bool _inSidewaysScroll(Element element) {
  var sideways = false;
  element.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    if (widget is Scrollable && widget.axisDirection == AxisDirection.right) {
      sideways = true;
      return false;
    }
    return true;
  });
  return sideways;
}

/// The sample data, plus a person with the longest name, the largest
/// amounts, the longest category and the longest note.
Future<void> _seed(String language) async {
  SharedPreferences.setMockInitialValues({
    'local.schema': '2',
    'settings.language': language,
    'settings.show_cents': true,
    'local.accounts': jsonEncode([
      ...sampleAccounts,
      {'id': 'acc-long', 'display_name': longName},
    ]),
    'local.categories': jsonEncode([
      {'name': longCategory, 'last_used_at': '2026-11-29T08:00:00.000Z'},
      ...sampleCategories,
    ]),
    'local.transactions': jsonEncode([
      ...sampleTransactions,
      for (final (i, kind) in ['sent', 'sent', 'received'].indexed)
        {
          'id': 'long-$i',
          'account_id': 'acc-long',
          'kind': kind,
          'amount_minor': maxAmountMinor,
          'balance_delta_minor': kind == 'sent'
              ? maxAmountMinor
              : -maxAmountMinor,
          'occurred_on': '2026-11-2$i',
          'recorded_at': '2026-11-2${i}T08:00:00.000Z',
          'recorded_by': ownerUserId,
          'category': longCategory,
          'detail': 'Catatan panjang ' * 31,
        },
    ]),
  });
}

Future<void> _startApp(WidgetTester tester, FakeSheetScript sheet) async {
  final store = await LocalStore.open();
  final authRepository = LocalAuthRepository(store);
  final ledgerRepository = LocalLedgerRepository(
    store: store,
    currentUserId: () => authRepository.activeUserId,
  );
  final settings = SettingsViewModel(
    SettingsStore(await SharedPreferences.getInstance()),
  );
  final syncService = SheetSyncService(
    store: store,
    client: () => switch (settings.sheetLink) {
      null => null,
      (:final link, :final key) => SheetClient(
        link: link,
        key: key,
        http: sheet.client,
        followRedirects: false,
      ),
    },
  );
  addTearDown(syncService.dispose);
  final auth = AuthViewModel(authRepository);
  final ledger = LedgerViewModel(
    SyncedLedgerRepository(ledgerRepository, onChanged: syncService.changed),
    onSessionExpired: () => auth.signOut(expired: true),
    now: () => DateTime(2026, 11, 30),
  );
  await tester.pumpWidget(
    MyExpensesApp(
      key: UniqueKey(),
      auth: auth,
      ledger: ledger,
      settings: settings,
      sync: SyncViewModel(
        service: syncService,
        settings: settings,
        onDataLoaded: ledger.reloadAll,
      ),
      localTools: LocalTestTools(
        store: store,
        ledger: ledgerRepository,
        onDataReplaced: syncService.refresh,
      ),
    ),
  );
  await auth.restoreSession();
  await tester.pumpAndSettle();
}

Future<void> _signIn(WidgetTester tester, String email, String password) async {
  await tester.enterText(find.byKey(const Key('email')), email);
  await tester.enterText(find.byKey(const Key('password')), password);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}
