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

  testWidgets('owner and non-owner flows, add, edit, and retry', (
    tester,
  ) async {
    _tallScreen(tester);
    final tools = await _startApp(tester);

    // Open the app with no login: sign-in, no records.
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Mom'), findsNothing);

    // A login that is not the owner: access denied.
    await _signIn(tester, 'other@test.local', 'other123');
    expect(find.text('No access'), findsOneWidget);
    expect(find.text('Mom'), findsNothing);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    // Wrong password.
    await _signIn(tester, 'owner@test.local', 'wrong');
    expect(find.text('Wrong email or password.'), findsOneWidget);

    // The owner sees the report: one line per person.
    await _signIn(tester, 'owner@test.local', 'owner123');
    expect(find.text('Mom owes you 400,000'), findsOneWidget);
    expect(find.text('Dad owes you 250,000'), findsOneWidget);
    expect(find.text('You owe Rina 200,000'), findsOneWidget);
    expect(find.text('Settled'), findsOneWidget);

    // Add Kim. The first reply is lost; Retry uses the same request ID, so
    // there is still one Kim.
    tools.loseNextReply();
    await tester.tap(find.byKey(const Key('add-person')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('account-name')), 'Kim');
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No reply from the server'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Kim'), findsOneWidget);
    expect(find.text('Settled'), findsNWidgets(2));

    // I sent Kim 300.
    await tester.tap(find.text('Kim'));
    await tester.pumpAndSettle();
    expect(find.text('Settled'), findsOneWidget);
    await _addEntry(tester, button: 'send', amount: '300');
    expect(find.text('Kim owes you 300'), findsOneWidget);

    // Kim sent me 400, with no date: You owe Kim 100.
    await tester.tap(find.byKey(const Key('receive')));
    await tester.pumpAndSettle();
    expect(_kind(tester), EntryKind.received);
    expect(find.text('Date not recorded'), findsNothing);
    await tester.tap(find.byKey(const Key('clear-date')));
    await tester.pump();
    expect(find.text('Date not recorded'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '400');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('You owe Kim 100'), findsOneWidget);

    // History shows Date not recorded for it.
    await tester.tap(find.text('Full history'));
    await tester.pumpAndSettle();
    final undatedTile = find.ancestor(
      of: find.text('400'),
      matching: find.byType(ListTile),
    );
    expect(
      find.descendant(of: undatedTile, matching: find.text('Kim sent you')),
      findsOneWidget,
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

    // I sent Kim 150: Kim owes you 50.
    await _addEntry(tester, button: 'send', amount: '150');
    expect(find.text('Kim owes you 50'), findsOneWidget);

    // Edit the 150 to 100. The first reply is lost; Retry sends the same
    // edit: Settled.
    await _openMenu(tester, '150', 'Edit this entry');
    expect(find.text('Edit entry'), findsOneWidget);
    expect(_kind(tester), EntryKind.sent);
    expect(_fieldText(tester, 'amount'), '150');
    await tester.enterText(find.byKey(const Key('amount')), '100');
    tools.loseNextReply();
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.textContaining('No reply from the server'), findsOneWidget);
    await tester.tap(find.byKey(const Key('retry')));
    await tester.pumpAndSettle();
    expect(find.text('Settled'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
    expect(find.text('150'), findsNothing);

    // Sign out: records clear, back to sign-in.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Settled'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Kim'), findsNothing);

    // Close and reopen the app: the session and the data are still there.
    await _signIn(tester, 'owner@test.local', 'owner123');
    await _reopenApp(tester);
    expect(find.text('Kim'), findsOneWidget);
    expect(find.text('Settled'), findsNWidgets(2));
  });

  testWidgets('categories: add, sort by use, delete, and add again', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Rina'));
    await tester.pumpAndSettle();

    // A new entry starts with no category. Add Food from the form.
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    expect(_category(tester), '');
    expect(_categoryChoices(tester), [
      'No category',
      'Pay back',
      'Groceries',
      'Bills',
      'Transport',
    ]);
    await tester.tap(find.byKey(const Key('new-category')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('category-name')), ' Food ');
    await tester.tap(find.byKey(const Key('add-category')));
    await tester.pumpAndSettle();
    expect(_category(tester), 'Food');
    await tester.enterText(find.byKey(const Key('amount')), '300');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('You sent Rina · Food'), findsOneWidget);

    // Food was used last, so it is first. Pick Transport this time.
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    expect(_categoryChoices(tester).take(3), [
      'No category',
      'Food',
      'Pay back',
    ]);
    await tester.tap(find.byKey(const Key('category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transport').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amount')), '50');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();

    // Now Transport is first, then Food.
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    expect(_categoryChoices(tester).take(3), [
      'No category',
      'Transport',
      'Food',
    ]);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // History: totals by category, you and Rina apart.
    await tester.tap(find.text('Full history'));
    await tester.pumpAndSettle();
    expect(find.text('By category'), findsOneWidget);
    expect(_totalText(tester, 'Food'), 'You sent 300');
    expect(_totalText(tester, 'Groceries'), 'Rina sent 300,000');
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Delete Food in Settings > Categories.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _openSettingsPage(tester, 'open-categories');
    expect(find.text('Food'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('delete-category-Food')));
    await tester.pumpAndSettle();
    expect(find.text('Delete Food?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Category deleted.'), findsOneWidget);
    expect(find.text('Food'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // The entry shows Deleted category, and an edit can keep it.
    await tester.tap(find.text('Rina'));
    await tester.pumpAndSettle();
    expect(find.text('You sent Rina · Deleted category'), findsOneWidget);
    await _openMenu(tester, '300', 'Edit this entry');
    expect(_category(tester), 'Food');
    expect(
      find.descendant(
        of: find.byKey(const Key('category')),
        matching: find.text('Deleted category'),
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('amount')), '350');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('You sent Rina · Deleted category'), findsOneWidget);
    expect(find.text('350'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Add "food" again: the entry shows it again.
    await _openSettingsPage(tester, 'open-categories');
    await tester.tap(find.byKey(const Key('new-category')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('category-name')), 'food');
    await tester.tap(find.byKey(const Key('add-category')));
    await tester.pumpAndSettle();
    expect(find.text('food'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rina'));
    await tester.pumpAndSettle();
    expect(find.text('You sent Rina · food'), findsOneWidget);
  });

  testWidgets('remove an entry, undo it, and restore it from the bin', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');

    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();
    expect(find.text('Mom owes you 400,000'), findsOneWidget);
    await _addEntry(tester, button: 'send', amount: '20');
    expect(find.text('Mom owes you 400,020'), findsOneWidget);

    Future<void> removeEntry(String amount) async {
      await _openMenu(tester, amount, 'Remove this entry');
      expect(find.text('Remove this entry?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
    }

    // Remove the 20: it leaves the balance and the list. Undo.
    await removeEntry('20');
    expect(find.text('Mom owes you 400,000'), findsOneWidget);
    expect(find.text('20'), findsNothing);
    expect(
      find.text('Entry removed. You can restore it for 24 hours.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Entry restored.'), findsOneWidget);
    expect(find.text('Mom owes you 400,020'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);

    // Remove it again. The message with Undo goes away by itself.
    await removeEntry('20');
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);

    // Settings opens Recently deleted, which shows the time left.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _openSettingsPage(tester, 'recently-deleted');
    expect(find.text('You sent Mom'), findsOneWidget);
    expect(find.textContaining('24 hours left'), findsOneWidget);
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    expect(find.text('Entry restored.'), findsOneWidget);
    expect(
      find.text('Nothing was removed in the last 24 hours.'),
      findsOneWidget,
    );

    // The report has the balance back.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Mom owes you 400,020'), findsOneWidget);
  });

  testWidgets('cents: typed, rounded down when hidden, shown when on', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');

    // Type 12.5. The preview shows the cents, even though cents are hidden.
    await tester.tap(find.text('Sam'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amount')), '12.5');
    await tester.pump();
    expect(find.text('You entered 12.50'), findsOneWidget);
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();

    // 12.50, shown rounded down.
    expect(find.text('Sam owes you 12'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);

    // Turn cents on in the settings: every amount shows its cents at once.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Sam owes you 12'), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('show-cents')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Sam owes you 12.50'), findsOneWidget);
    expect(find.text('Mom owes you 400,000.00'), findsOneWidget);

    // Settle up fills in the exact balance, cents included, as money Sam
    // sends you.
    await tester.tap(find.text('Sam'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settle-up')));
    await tester.pumpAndSettle();
    expect(_kind(tester), EntryKind.received);
    expect(_fieldText(tester, 'amount'), '12.50');
    expect(find.text('You entered 12.50'), findsOneWidget);
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('Settled'), findsOneWidget);
    expect(find.byKey(const Key('settle-up')), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // The setting stays after the app is reopened.
    await _reopenApp(tester);
    expect(find.text('Mom owes you 400,000.00'), findsOneWidget);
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
    // Indonesian groups thousands with dots.
    expect(find.text('Mom berutang 400.000 kepada Anda'), findsOneWidget);
    expect(find.text('Anda berutang 200.000 kepada Rina'), findsOneWidget);
    expect(find.text('Lunas'), findsOneWidget);

    await tester.tap(find.text('Sam'));
    await tester.pumpAndSettle();
    expect(find.text('Saya kirim ke Sam'), findsOneWidget);
    await _addEntry(tester, button: 'send', amount: '1500');
    expect(find.text('Sam berutang 1.500 kepada Anda'), findsOneWidget);
    // Material's own texts are translated too: "Back" is "Kembali".
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    await _reopenApp(tester);
    expect(find.text('Sam berutang 1.500 kepada Anda'), findsOneWidget);

    await _pickLanguage(tester, 'English');
    expect(find.text('Sam owes you 1,500'), findsOneWidget);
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
    expect(find.text('Add person'), findsOneWidget);
  });
}

void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<LocalTestTools> _startApp(WidgetTester tester) async {
  final store = await LocalStore.open();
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

EntryKind _kind(WidgetTester tester) => tester
    .widget<SegmentedButton<EntryKind>>(find.byKey(const Key('kind')))
    .selected
    .single;

DropdownButton<String> _categoryField(WidgetTester tester) =>
    tester.widget<DropdownButton<String>>(find.byKey(const Key('category')));

/// The chosen category name, or '' for none.
String? _category(WidgetTester tester) => _categoryField(tester).value;

/// The names in the category list on the form, in order.
List<String> _categoryChoices(WidgetTester tester) => [
  for (final item in _categoryField(tester).items!) (item.child as Text).data!,
];

/// The line under a category in the history's totals.
String _totalText(WidgetTester tester, String category) => tester
    .widget<Text>(
      find
          .descendant(
            of: find.byKey(ValueKey('total-named-$category')),
            matching: find.byType(Text),
          )
          .last,
    )
    .data!;

/// Opens a page from the settings dialog on the main screen.
Future<void> _openSettingsPage(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(const Key('settings')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// Opens the More menu of the entry that shows [amount], then picks
/// [action].
Future<void> _openMenu(
  WidgetTester tester,
  String amount,
  String action,
) async {
  final tile = find.ancestor(
    of: find.text(amount),
    matching: find.byType(ListTile),
  );
  await tester.tap(find.descendant(of: tile, matching: find.byTooltip('More')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(action));
  await tester.pumpAndSettle();
}

/// Taps the "I sent" ([button] `send`) or "sent me" (`receive`) button,
/// types [amount], and saves.
Future<void> _addEntry(
  WidgetTester tester, {
  required String button,
  required String amount,
}) async {
  await tester.tap(find.byKey(Key(button)));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('amount')), amount);
  await tester.tap(find.byKey(const Key('save')));
  await tester.pumpAndSettle();
}
