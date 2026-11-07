// Walks the checks of Local_First_Plan.md section 4 through the real screens,
// with the local repositories and an in-memory shared_preferences.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_expenses/app.dart';
import 'package:my_expenses/models/entry_kind.dart';
import 'package:my_expenses/repositories/local/local_auth_repository.dart';
import 'package:my_expenses/repositories/local/local_ledger_repository.dart';
import 'package:my_expenses/repositories/local/local_store.dart';
import 'package:my_expenses/repositories/local/local_test_tools.dart';
import 'package:my_expenses/repositories/settings_store.dart';
import 'package:my_expenses/view_models/auth_view_model.dart';
import 'package:my_expenses/view_models/ledger_view_model.dart';
import 'package:my_expenses/view_models/settings_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('owner, no-access, and member flows', (tester) async {
    _tallScreen(tester);
    final tools = await _startApp(tester);

    // Open the app with no login: sign-in, no expense data.
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Book club'), findsNothing);

    // No-access user: access denied.
    await _signIn(tester, 'noaccess@test.local', 'noaccess123');
    expect(find.text('No access'), findsOneWidget);
    expect(find.text('Book club'), findsNothing);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    // Wrong password.
    await _signIn(tester, 'owner@test.local', 'wrong');
    expect(find.text('Wrong email or password.'), findsOneWidget);

    // Owner adds Travel group. The first reply is lost; Retry uses the same
    // request ID, so there is still one Travel group.
    await _signIn(tester, 'owner@test.local', 'owner123');
    expect(find.text('Tracked accounts'), findsOneWidget);
    tools.loseNextReply();
    await tester.tap(find.text('Add account'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('account-name')),
      'Travel group',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No reply from the server'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Travel group'), findsOneWidget);

    // Record an expense of 300.
    await tester.tap(find.text('Travel group'));
    await tester.pumpAndSettle();
    expect(find.text('Settled'), findsOneWidget);
    await _addEntry(tester, button: 'Add entry', amount: '300');
    expect(find.text('They owe you 300'), findsOneWidget);

    // Paid me back 400 with no date: You owe them 100.
    await tester.tap(find.text('Paid me back'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('date')), findsOneWidget);
    expect(find.text('Date not recorded'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '400');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('You owe them 100'), findsOneWidget);

    // History shows Date not recorded for the repayment.
    await tester.tap(find.text('Full history'));
    await tester.pumpAndSettle();
    final undatedTile = find.ancestor(
      of: find.text('400'),
      matching: find.byType(ListTile),
    );
    expect(
      find.descendant(
        of: undatedTile,
        matching: find.text('Date not recorded'),
      ),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    // A 150 expense: They owe you 50.
    await _addEntry(tester, button: 'Add entry', amount: '150');
    expect(find.text('They owe you 50'), findsOneWidget);
    expect(find.text('Spending: 450'), findsOneWidget);

    // Void the 150 expense. The first reply is lost, and Retry repeats the
    // void: back to You owe them 100, and it leaves the spending.
    tools.loseNextReply();
    final expenseTile = find.ancestor(
      of: find.text('150'),
      matching: find.byType(ListTile),
    );
    await tester.tap(
      find.descendant(of: expenseTile, matching: find.byTooltip('More')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Void this entry'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Void'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No reply from the server'), findsOneWidget);
    await tester.tap(find.widgetWithText(SnackBarAction, 'Retry'));
    await tester.pumpAndSettle();
    expect(find.text('You owe them 100'), findsOneWidget);
    expect(find.text('Spending: 300'), findsOneWidget);
    expect(
      find.descendant(of: expenseTile, matching: find.text('Voided')),
      findsOneWidget,
    );
    await _letSnackBarsExpire(tester);

    // Sign out: records clear, back to sign-in.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Travel group'), findsNothing);

    // Member: only their account, labels from their side, and only
    // spending from an advance.
    await _signIn(tester, 'member@test.local', 'member123');
    expect(find.text('Hi, Sam'), findsOneWidget);
    expect(find.text('Book club'), findsNothing);
    expect(find.text('Travel group'), findsNothing);
    expect(find.text('Add account'), findsNothing);
    expect(find.text('Recently deleted'), findsNothing);
    expect(find.text('You owe Rik 500'), findsOneWidget);
    await tester.tap(find.text('You owe Rik 500'));
    await tester.pumpAndSettle();
    expect(find.text('Add entry'), findsNothing);
    expect(find.byTooltip('More'), findsNothing);
    expect(find.text('Paid me back'), findsNothing);
    await _addEntry(tester, button: 'Add spending', amount: '70');
    expect(find.text('You owe Rik 500'), findsOneWidget);
    expect(find.text('Spending: 190'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Close and reopen the app: the session and the data are still there.
    await _reopenApp(tester);
    expect(find.text('Hi, Sam'), findsOneWidget);
    await tester.tap(find.text('You owe Rik 500'));
    await tester.pumpAndSettle();
    expect(find.text('Spending: 190'), findsOneWidget);
  });

  testWidgets('remove an entry, undo it, and restore it from the bin', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');

    await tester.tap(find.text('Book club'));
    await tester.pumpAndSettle();
    expect(find.text('They owe you 80'), findsOneWidget);
    await _addEntry(tester, button: 'Add entry', amount: '20');
    expect(find.text('They owe you 100'), findsOneWidget);

    Future<void> removeEntry(String amount) async {
      final tile = find.ancestor(
        of: find.text(amount),
        matching: find.byType(ListTile),
      );
      await tester.tap(
        find.descendant(of: tile, matching: find.byTooltip('More')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove this entry'));
      await tester.pumpAndSettle();
      expect(find.text('Remove this entry?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
    }

    // Remove the 20 expense: it leaves the balance and the list. Undo.
    await removeEntry('20');
    expect(find.text('They owe you 80'), findsOneWidget);
    expect(find.text('20'), findsNothing);
    expect(
      find.text('Entry removed. You can restore it for 24 hours.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Entry restored.'), findsOneWidget);
    expect(find.text('They owe you 100'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);

    // Remove it again. The message with Undo goes away by itself.
    await removeEntry('20');
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);

    // The main screen links to Recently deleted, which shows the time left.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recently deleted'));
    await tester.pumpAndSettle();
    final removed = find.byType(ListTile);
    expect(
      find.descendant(
        of: removed,
        matching: find.textContaining('Book club · '),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('24 hours left'), findsOneWidget);
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    expect(find.text('Entry restored.'), findsOneWidget);
    expect(
      find.text('Nothing was removed in the last 24 hours.'),
      findsOneWidget,
    );

    // Back in the account with its balance.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book club'));
    await tester.pumpAndSettle();
    expect(find.text('They owe you 100'), findsOneWidget);
  });

  testWidgets('cents: typed, rounded down when hidden, shown when on', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');

    // Type 12.5. The preview shows the cents, even though cents are hidden.
    await tester.tap(find.text('Book club'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add entry'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amount')), '12.5');
    await tester.pump();
    expect(find.text('You entered 12.50'), findsOneWidget);
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();

    // 80 + 12.50 = 92.50, shown rounded down.
    expect(find.text('They owe you 92'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);

    // Turn cents on in the settings: every amount shows its cents at once.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('They owe you 92'), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('show-cents')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('They owe you 92.50'), findsOneWidget);
    expect(find.text('12.50'), findsOneWidget);

    // Settle up fills in the exact balance, cents included.
    await tester.tap(find.text('Book club'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settle-up')));
    await tester.pumpAndSettle();
    expect(_fieldText(tester, 'amount'), '92.50');
    expect(find.text('You entered 92.50'), findsOneWidget);
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('Settled'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // The setting stays after the app is reopened.
    await _reopenApp(tester);
    expect(find.text('80.00'), findsOneWidget);
  });

  testWidgets('the language changes at once and stays after reopening', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);

    await _pickLanguage(tester, 'Bahasa Indonesia');
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Sign in'), findsNothing);

    await _signIn(tester, 'owner@test.local', 'owner123', button: 'Masuk');
    expect(find.text('Akun yang dipantau'), findsOneWidget);
    expect(find.text('Mereka berutang 80 kepada Anda'), findsOneWidget);
    // The Personal account's name follows the language.
    expect(find.textContaining('· Pribadi'), findsWidgets);

    // Indonesian groups thousands with dots.
    await tester.tap(find.text('Book club'));
    await tester.pumpAndSettle();
    await _addEntry(tester, button: 'Tambah transaksi', amount: '1500');
    expect(find.text('Mereka berutang 1.580 kepada Anda'), findsOneWidget);
    // Material's own texts are translated too: "Back" is "Kembali".
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    await _reopenApp(tester);
    expect(find.text('Akun yang dipantau'), findsOneWidget);

    await _pickLanguage(tester, 'English');
    expect(find.text('Tracked accounts'), findsOneWidget);
    expect(find.text('They owe you 1,580'), findsOneWidget);
  });

  testWidgets('settle up, fix an entry, category suggestions, amount preview', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Book club'));
    await tester.pumpAndSettle();
    expect(find.text('They owe you 80'), findsOneWidget);

    // Settle up opens Paid me back with the balance filled in.
    await tester.tap(find.byKey(const Key('settle-up')));
    await tester.pumpAndSettle();
    expect(_kind(tester), EntryKind.repaymentReceived);
    expect(_fieldText(tester, 'amount'), '80');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('Settled'), findsOneWidget);
    expect(find.byKey(const Key('settle-up')), findsNothing);

    // The amount is shown with separators while typing, and the category
    // field suggests one used before.
    await tester.tap(find.text('Add entry'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amount')), '1500000');
    await tester.pump();
    expect(find.text('You entered 1,500,000'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('category')), 'bo');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Books'));
    await tester.pumpAndSettle();
    expect(_fieldText(tester, 'category'), 'Books');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('They owe you 1,500,000'), findsOneWidget);

    // Fix it: the amount should have been 150. "books" is saved with the
    // spelling used before.
    final wrongTile = find.ancestor(
      of: find.text('1,500,000'),
      matching: find.byType(ListTile),
    );
    await tester.tap(
      find.descendant(of: wrongTile, matching: find.byTooltip('More')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fix this entry'));
    await tester.pumpAndSettle();
    expect(find.text('Fix entry'), findsOneWidget);
    expect(_kind(tester), EntryKind.paidForParty);
    expect(_fieldText(tester, 'amount'), '1500000');
    expect(_fieldText(tester, 'category'), 'Books');
    await tester.enterText(find.byKey(const Key('amount')), '150');
    await tester.enterText(find.byKey(const Key('category')), 'books');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('They owe you 150'), findsOneWidget);
    expect(
      find.descendant(of: wrongTile, matching: find.text('Voided')),
      findsOneWidget,
    );
    final fixedTile = find.ancestor(
      of: find.text('150'),
      matching: find.byType(ListTile),
    );
    expect(
      find.descendant(
        of: fixedTile,
        matching: find.text('I paid for them · Books'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('sign-in: Enter moves on and signs in, the eye shows the '
      'password', (tester) async {
    _tallScreen(tester);
    await _startApp(tester);
    EditableText password() => tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('password')),
        matching: find.byType(EditableText),
      ),
    );

    expect(password().obscureText, isTrue);
    await tester.tap(find.byKey(const Key('show-password')));
    await tester.pump();
    expect(password().obscureText, isFalse);

    await tester.enterText(find.byKey(const Key('email')), 'owner@test.local');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(password().focusNode.hasFocus, isTrue);

    await tester.enterText(find.byKey(const Key('password')), 'owner123');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Tracked accounts'), findsOneWidget);
  });
}

void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<LocalTestTools> _startApp(WidgetTester tester) async {
  final store = LocalStore(await SharedPreferences.getInstance());
  final authRepository = LocalAuthRepository(store);
  final ledgerRepository = LocalLedgerRepository(
    store: store,
    currentUserId: () => authRepository.currentUser?.id,
  );
  final tools = LocalTestTools(store: store, ledger: ledgerRepository);
  final auth = AuthViewModel(authRepository);
  final ledger = LedgerViewModel(
    ledgerRepository,
    onSessionExpired: auth.signOut,
  );
  final settings = SettingsViewModel(
    SettingsStore(await SharedPreferences.getInstance()),
  );
  await tester.pumpWidget(
    MyExpensesApp(
      key: UniqueKey(),
      auth: auth,
      ledger: ledger,
      settings: settings,
      localTools: tools,
    ),
  );
  await auth.restoreSession();
  await tester.pumpAndSettle();
  return tools;
}

/// Closes the app and opens it again with what it saved.
Future<void> _reopenApp(WidgetTester tester) async {
  final prefs = await SharedPreferences.getInstance();
  SharedPreferences.setMockInitialValues({
    for (final key in prefs.getKeys()) key: prefs.get(key)!,
  });
  await _startApp(tester);
}

Future<void> _pickLanguage(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(const Key('settings')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

Future<void> _signIn(
  WidgetTester tester,
  String email,
  String password, {
  String button = 'Sign in',
}) async {
  await tester.enterText(find.byKey(const Key('email')), email);
  await tester.enterText(find.byKey(const Key('password')), password);
  await tester.tap(find.text(button));
  await tester.pumpAndSettle();
}

String _fieldText(WidgetTester tester, String key) => tester
    .widget<EditableText>(
      find.descendant(
        of: find.byKey(Key(key)),
        matching: find.byType(EditableText),
      ),
    )
    .controller
    .text;

EntryKind? _kind(WidgetTester tester) => tester
    .widget<DropdownButtonFormField<EntryKind>>(find.byKey(const Key('kind')))
    .initialValue;

Future<void> _addEntry(
  WidgetTester tester, {
  required String button,
  required String amount,
}) async {
  await tester.tap(find.text(button));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('amount')), amount);
  await tester.tap(find.byKey(const Key('save')));
  await tester.pumpAndSettle();
}

Future<void> _letSnackBarsExpire(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 11));
  await tester.pumpAndSettle();
}
