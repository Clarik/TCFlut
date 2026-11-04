// Walks the checks of Local_First_Plan.md section 4 through the real screens,
// with the local repositories and an in-memory shared_preferences.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_expenses/app.dart';
import 'package:my_expenses/repositories/local/local_auth_repository.dart';
import 'package:my_expenses/repositories/local/local_ledger_repository.dart';
import 'package:my_expenses/repositories/local/local_store.dart';
import 'package:my_expenses/repositories/local/local_test_tools.dart';
import 'package:my_expenses/view_models/auth_view_model.dart';
import 'package:my_expenses/view_models/ledger_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('owner, no-access, and member flows', (tester) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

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
    expect(find.text('You owe Rik 500'), findsOneWidget);
    await tester.tap(find.text('You owe Rik 500'));
    await tester.pumpAndSettle();
    expect(find.text('Add entry'), findsNothing);
    expect(find.text('Paid me back'), findsNothing);
    await _addEntry(tester, button: 'Add spending', amount: '70');
    expect(find.text('You owe Rik 500'), findsOneWidget);
    expect(find.text('Spending: 190'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Close and reopen the app: the session and the data are still there.
    final saved = {
      for (final key in (await SharedPreferences.getInstance()).getKeys())
        key: (await SharedPreferences.getInstance()).get(key)!,
    };
    SharedPreferences.setMockInitialValues(saved);
    await _startApp(tester);
    expect(find.text('Hi, Sam'), findsOneWidget);
    await tester.tap(find.text('You owe Rik 500'));
    await tester.pumpAndSettle();
    expect(find.text('Spending: 190'), findsOneWidget);
  });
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
  await tester.pumpWidget(
    MyExpensesApp(
      key: UniqueKey(),
      auth: auth,
      ledger: ledger,
      localTools: tools,
    ),
  );
  await auth.restoreSession();
  await tester.pumpAndSettle();
  return tools;
}

Future<void> _signIn(WidgetTester tester, String email, String password) async {
  await tester.enterText(find.byKey(const Key('email')), email);
  await tester.enterText(find.byKey(const Key('password')), password);
  await tester.tap(find.text('Sign in'));
  await tester.pumpAndSettle();
}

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
