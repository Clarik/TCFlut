// Walks the checks of Local_First_Plan.md section 4 through the real screens,
// with the local repositories and an in-memory shared_preferences.

import 'dart:convert';

import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_expenses/app.dart';
import 'package:my_expenses/app_themes.dart';
import 'package:my_expenses/models/entry_kind.dart';
import 'package:my_expenses/repositories/ledger_repository.dart'
    show maxAmountMinor, maxNoteLength;
import 'package:my_expenses/repositories/local/local_auth_repository.dart';
import 'package:my_expenses/repositories/local/local_ledger_repository.dart';
import 'package:my_expenses/repositories/local/local_store.dart';
import 'package:my_expenses/repositories/local/local_test_tools.dart';
import 'package:my_expenses/repositories/local/sample_data.dart';
import 'package:my_expenses/views/widgets/formatting.dart' show toIsoDate;
import 'package:my_expenses/repositories/settings_store.dart';
import 'package:my_expenses/repositories/sync/sheet_client.dart';
import 'package:my_expenses/repositories/sync/sheet_sync_service.dart';
import 'package:my_expenses/repositories/sync/synced_ledger_repository.dart';
import 'package:my_expenses/view_models/auth_view_model.dart';
import 'package:my_expenses/view_models/ledger_view_model.dart';
import 'package:my_expenses/view_models/settings_view_model.dart';
import 'package:my_expenses/view_models/sync_view_model.dart';
import 'package:my_expenses/views/widgets/entry_tile.dart'
    show EntryTile, moneyInColor;
import 'package:my_expenses/views/widgets/menu_field.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_sheet_script.dart';
import 'full_storage.dart';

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
    expect(_onLine('Mom', 'Owes you 400,000'), findsOneWidget);
    expect(_onLine('Dad', 'Owes you 250,000'), findsOneWidget);
    expect(_onLine('Rina', 'You owe 200,000'), findsOneWidget);
    expect(find.text('Settled'), findsOneWidget);
    expect(find.textContaining('owes you'), findsNothing);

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
    expect(find.text('Owes you 300'), findsOneWidget);

    // Kim sent me 400, with no date: You owe Kim 100.
    await tester.tap(find.byKey(const Key('receive')));
    await tester.pumpAndSettle();
    expect(_kind(tester), EntryKind.received);
    expect(find.text('Date not recorded'), findsNothing);
    await _noDate(tester);
    expect(find.text('Date not recorded'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '400');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('You owe 100'), findsOneWidget);

    // The entries show Date not recorded for it.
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

    // I sent Kim 150: Kim owes you 50.
    await _addEntry(tester, button: 'send', amount: '150');
    expect(find.text('Owes you 50'), findsOneWidget);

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
    // Sign out is in Settings (not next to the gear), with the account
    // shown, and asks first: Cancel keeps you signed in.
    expect(find.byTooltip('Sign out'), findsNothing);
    await _openSignOut(tester);
    expect(find.text('owner@test.local'), findsNothing); // settings closed
    expect(find.text('Sign out?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Kim'), findsOneWidget);
    await _openSignOut(tester);
    await tester.tap(find.byKey(const Key('confirm-sign-out')));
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
    await tester.tap(find.widgetWithText(MenuItemButton, 'Transport'));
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

    // Totals by category, you and Rina apart.
    expect(find.text('By category'), findsOneWidget);
    expect(_totalText(tester, 'Food'), 'You sent 300');
    expect(_totalText(tester, 'Groceries'), 'Rina sent 300,000');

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
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Category deleted.'),
      ),
      findsOneWidget,
    );
    expect(find.text('Food'), findsNothing);
    await tester.tap(find.byKey(const Key('close-panel')));
    await tester.pumpAndSettle();

    // The entry shows Deleted category, and an edit can keep it.
    await tester.tap(find.text('Rina'));
    await tester.pumpAndSettle();
    expect(find.text('You sent Rina · Deleted category'), findsOneWidget);
    // A tap on the entry itself opens it for editing (no menu needed).
    await tester.tap(find.text('You sent Rina · Deleted category'));
    await tester.pumpAndSettle();
    expect(find.text('Edit entry'), findsOneWidget);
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
    await tester.tap(find.byKey(const Key('close-panel')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rina'));
    await tester.pumpAndSettle();
    expect(find.text('You sent Rina · food'), findsOneWidget);
  });

  testWidgets('categories: rename, and a taken name is refused', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await _openSettingsPage(tester, 'open-categories');

    // Groceries is taken: the dialog says so and stays open.
    await tester.tap(find.byKey(const ValueKey('rename-category-Bills')));
    await tester.pumpAndSettle();
    expect(find.text('Rename category'), findsOneWidget);
    expect(
      find.text('Every entry with this category gets the new name.'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('category-name')), 'groceries');
    await tester.tap(find.byKey(const Key('save-category')));
    await tester.pumpAndSettle();
    expect(
      find.text('There is already a category called Groceries.'),
      findsOneWidget,
    );

    // A free name works, and the place in the list stays.
    await tester.enterText(find.byKey(const Key('category-name')), 'Utilities');
    await tester.pump();
    expect(
      find.text('There is already a category called Groceries.'),
      findsNothing,
    );
    await tester.tap(find.byKey(const Key('save-category')));
    await tester.pumpAndSettle();
    expect(find.text('Category renamed.'), findsOneWidget);
    expect(find.text('Bills'), findsNothing);
    final order = ['Pay back', 'Groceries', 'Utilities', 'Transport'];
    expect(_topToBottom(tester, order), order);

    // Tapping the name opens it too. Saving with no change just closes.
    await tester.tap(find.text('Utilities'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-category')));
    await tester.pumpAndSettle();
    expect(find.text('Rename category'), findsNothing);

    // Mom's entry shows the new name.
    await tester.tap(find.byKey(const Key('close-panel')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();
    expect(find.text('You sent Mom · Utilities'), findsOneWidget);
    expect(find.textContaining('Bills'), findsNothing);
  });

  testWidgets('people: edit the name, remove with Undo, restore', (
    tester,
  ) async {
    _tallScreen(tester);
    final tools = await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');

    Future<void> tapPersonButton(String key) async {
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    // Edit Dad's name from his screen.
    await tester.tap(find.text('Dad'));
    await tester.pumpAndSettle();
    // The card at the top says whose screen this is.
    expect(_keyText(tester, 'person-name'), 'Dad');
    await tapPersonButton('edit-person');
    expect(find.text('Edit name'), findsOneWidget);
    // Another person's name is refused, in any case.
    await tester.enterText(find.byKey(const Key('account-name')), 'mom');
    await tester.tap(find.byKey(const Key('save-person')));
    await tester.pumpAndSettle();
    expect(find.text('There is already a person called Mom.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('account-name')), '  Papa ');
    await tester.pump();
    expect(find.text('There is already a person called Mom.'), findsNothing);
    await tester.tap(find.byKey(const Key('save-person')));
    await tester.pumpAndSettle();
    expect(_keyText(tester, 'person-name'), 'Papa');
    expect(find.text('I sent Papa'), findsOneWidget);
    expect(find.text('Dad'), findsNothing);

    // The main screen has the new name, still sorted by name.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_onLine('Papa', 'Owes you 250,000'), findsOneWidget);
    final names = ['Mom', 'Papa', 'Rina', 'Sam'];
    expect(_topToBottom(tester, names), names);

    // Remove Mom. The question says what happens and that the balance is
    // not settled. Cancel keeps her.
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();
    await tapPersonButton('remove-person');
    expect(find.text('Remove Mom?'), findsOneWidget);
    expect(
      find.textContaining('Not settled yet: Mom owes you 400,000.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Owes you 400,000'), findsOneWidget);

    // Remove: back on the main screen. The reply is lost; Retry.
    await tapPersonButton('remove-person');
    tools.loseNextReply();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('add-person')), findsOneWidget);
    expect(find.textContaining('No reply from the server'), findsOneWidget);
    await tester.tap(find.widgetWithText(SnackBarAction, 'Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Mom removed.'), findsOneWidget);
    expect(find.text('Mom'), findsNothing);

    // Undo brings Mom back, with the balance.
    await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Mom restored, with all entries.'), findsOneWidget);
    expect(_onLine('Mom', 'Owes you 400,000'), findsOneWidget);

    // Remove her again, then restore her from Recently deleted.
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();
    await tapPersonButton('remove-person');
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    await _openSettingsPage(tester, 'recently-deleted');
    expect(find.text('People'), findsOneWidget);
    final line = find.byKey(const ValueKey('deleted-person-acc-mom'));
    expect(
      find.descendant(
        of: line,
        matching: find.textContaining('Owes you 400,000 · 2 entries'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: line, matching: find.textContaining('24 hours left')),
      findsOneWidget,
    );
    await tester.tap(find.descendant(of: line, matching: find.text('Restore')));
    await tester.pumpAndSettle();
    expect(find.text('Mom restored, with all entries.'), findsOneWidget);
    expect(
      find.text('Nothing was removed in the last 24 hours.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('close-panel')));
    await tester.pumpAndSettle();
    expect(_onLine('Mom', 'Owes you 400,000'), findsOneWidget);
  });

  testWidgets('remove an entry, undo it, and restore it from the bin', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');

    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();
    expect(find.text('Owes you 400,000'), findsOneWidget);
    await _addEntry(tester, button: 'send', amount: '20');
    expect(find.text('Owes you 400,020'), findsOneWidget);

    Future<void> removeEntry(String amount) async {
      await _openMenu(tester, amount, 'Remove this entry');
      expect(find.text('Remove this entry?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
    }

    // Remove the 20: it leaves the balance and the list. Undo.
    await removeEntry('20');
    expect(find.text('Owes you 400,000'), findsOneWidget);
    expect(find.text('20'), findsNothing);
    expect(
      find.text('Entry removed. You can restore it for 24 hours.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Entry restored.'), findsOneWidget);
    expect(find.text('Owes you 400,020'), findsOneWidget);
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
    await tester.tap(find.byKey(const Key('close-panel')));
    await tester.pumpAndSettle();
    expect(_onLine('Mom', 'Owes you 400,020'), findsOneWidget);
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
    expect(find.text('Owes you 12'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);

    // Turn cents on in the settings: every amount shows its cents at once.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_onLine('Sam', 'Owes you 12'), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('show-cents')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(_onLine('Sam', 'Owes you 12.50'), findsOneWidget);
    expect(_onLine('Mom', 'Owes you 400,000.00'), findsOneWidget);

    // Settle records the exact balance at once, cents included, as money
    // Sam sent you. Undo takes it back.
    await tester.tap(find.text('Sam'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settle')));
    await tester.pumpAndSettle();
    expect(find.text('Recorded: Sam sent you 12.50. Settled.'), findsOneWidget);
    // The balance, and the mark on the new entry.
    expect(find.text('Settled'), findsNWidgets(2));
    expect(find.text('Sam sent you'), findsOneWidget);
    expect(find.byKey(const Key('settle')), findsNothing);

    await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Settle undone.'), findsOneWidget);
    expect(find.text('Owes you 12.50'), findsOneWidget);
    expect(find.text('Sam sent you'), findsNothing);

    // Settle again and keep it.
    await tester.tap(find.byKey(const Key('settle')));
    await tester.pumpAndSettle();
    expect(find.text('Settled'), findsNWidgets(2));
    await tester.pageBack();
    await tester.pumpAndSettle();

    // The setting stays after the app is reopened.
    await _reopenApp(tester);
    expect(_onLine('Mom', 'Owes you 400,000.00'), findsOneWidget);
  });

  testWidgets('amounts: thousands separators are read when they are clear', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Sam'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();

    // "1.500" alone could be 1500 or 1.50: refused, with the usual hint.
    await tester.enterText(find.byKey(const Key('amount')), '1.500');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter an amount above zero, like 1500 or 12.50.'),
      findsOneWidget,
    );

    // As typed in Indonesia, with cents: read, previewed, and saved.
    await tester.enterText(find.byKey(const Key('amount')), '1.500.000,50');
    await tester.pump();
    expect(find.text('You entered 1,500,000.50'), findsOneWidget);
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('Owes you 1,500,000'), findsOneWidget);
  });

  testWidgets('start empty: every person, entry and category is deleted', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    expect(find.text('Mom'), findsOneWidget);

    await tester.tap(find.byTooltip('Local test tools'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('start-empty')));
    await tester.pumpAndSettle();
    expect(find.text('Start with no data?'), findsOneWidget);
    // Cancel changes nothing.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Mom'), findsOneWidget);

    await tester.tap(find.byTooltip('Local test tools'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('start-empty')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete all'));
    await tester.pumpAndSettle();
    expect(
      find.text('All data deleted. Add a person to start.'),
      findsOneWidget,
    );
    expect(find.text('Mom'), findsNothing);
    // The welcome card takes the place of the list.
    expect(find.byKey(const Key('welcome')), findsOneWidget);

    // Still empty after the app is reopened: the sample data does not come
    // back by itself.
    await _reopenApp(tester);
    expect(find.text('Mom'), findsNothing);
    expect(find.byKey(const Key('add-person')), findsOneWidget);
  });

  testWidgets('a full storage says so, and Retry saves once after space', (
    tester,
  ) async {
    _tallScreen(tester);
    final full = FullStoragePrefs(await SharedPreferences.getInstance());
    await _startApp(tester, prefs: full);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Sam'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amount')), '500');

    full.mode = FullMode.throws;
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining(
        'This device could not save the change. Its storage for this app '
        'may be full.',
      ),
      findsOneWidget,
    );
    expect(find.text('Something went wrong. Try again.'), findsNothing);

    // Space again (for example after a cleanup): Retry saves it once.
    full.mode = FullMode.off;
    await tester.tap(find.byKey(const Key('retry')));
    await tester.pumpAndSettle();
    expect(find.text('Owes you 500'), findsOneWidget);
  });

  testWidgets('settle a balance above the largest entry: a clear message', (
    tester,
  ) async {
    _tallScreen(tester);
    // Sam gets two entries of the largest amount: the balance is twice it.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('local.schema', '2');
    await prefs.setString(
      'local.transactions',
      jsonEncode([
        ...sampleTransactions,
        for (final id in ['big-1', 'big-2'])
          {
            'id': id,
            'account_id': 'acc-sam',
            'kind': 'sent',
            'amount_minor': maxAmountMinor,
            'balance_delta_minor': maxAmountMinor,
            'occurred_on': '2026-11-20',
            'recorded_at': '2026-11-20T08:00:00.000Z',
            'recorded_by': ownerUserId,
          },
      ]),
    );
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Sam'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('settle')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'This balance is too large to settle in one entry. The largest '
        'entry is 999,999,999,999.99. Record the payment in parts.',
      ),
      findsOneWidget,
    );
    // Nothing was recorded: the balance is the same, no Settled entry.
    expect(find.text('Owes you 1,999,999,999,999'), findsOneWidget);
    expect(find.text('Sam sent you'), findsNothing);
  });

  testWidgets('settle from the main screen: colors, lost reply, undo', (
    tester,
  ) async {
    _tallScreen(tester);
    final tools = await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');

    // "Owes you" uses the normal text color, "You owe" is red.
    final colors = Theme.of(tester.element(find.text('Owes you 400,000')))
        .colorScheme;
    expect(_textColor(tester, 'Owes you 400,000'), colors.onSurface);
    expect(_textColor(tester, 'You owe 200,000'), colors.error);
    expect(_textColor(tester, 'Settled'), colors.onSurfaceVariant);
    // Sam is settled: no Settle button.
    expect(find.byKey(const ValueKey('settle-acc-sam')), findsNothing);

    // You owe Rina: Settle records that you sent her the money. The reply
    // is lost; Retry sends the same request, so it is counted once.
    tools.loseNextReply();
    await tester.tap(find.byKey(const ValueKey('settle-acc-rina')));
    await tester.pumpAndSettle();
    expect(find.textContaining('No reply from the server'), findsOneWidget);
    await tester.tap(find.widgetWithText(SnackBarAction, 'Retry'));
    await tester.pumpAndSettle();
    expect(
      find.text('Recorded: you sent Rina 200,000. Settled.'),
      findsOneWidget,
    );
    expect(find.text('Settled'), findsNWidgets(2));
    expect(find.byKey(const ValueKey('settle-acc-rina')), findsNothing);

    // Undo: the balance is back, and the entry is in Recently deleted.
    await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Settle undone.'), findsOneWidget);
    expect(_onLine('Rina', 'You owe 200,000'), findsOneWidget);
    // Let the message with Undo go away.
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    await _openSettingsPage(tester, 'recently-deleted');
    expect(find.text('You sent Rina'), findsOneWidget);
    // It still says it was a Settle, so it is easy to find again.
    expect(find.byKey(const Key('settled-tag')), findsOneWidget);
    await tester.tap(find.byKey(const Key('close-panel')));
    await tester.pumpAndSettle();

    // Rina's own screen: one tap settles it, and the new entry is listed
    // once, with no category.
    await tester.tap(find.text('Rina'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settle')));
    await tester.pumpAndSettle();
    expect(find.text('You sent Rina'), findsOneWidget);
    // The balance says "Settled", and the entry carries the Settled mark,
    // so it reads apart from the entries typed in by hand.
    expect(
      find.descendant(
        of: find.byKey(const Key('settled-tag')),
        matching: find.text('Settled'),
      ),
      findsOneWidget,
    );
    expect(find.text('Settled'), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byType(EntryTile),
        matching: find.byKey(const Key('settled-tag')),
      ),
      findsOneWidget,
    );
    // An entry typed in by hand has no mark.
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amount')), '50');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settled-tag')), findsOneWidget);
  });

  testWidgets('hold and drag an entry within its day', (tester) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();

    // Two entries for today. Mom also has 100,000 on 15 Nov.
    for (final amount in ['30', '40']) {
      await tester.tap(find.byKey(const Key('send')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('amount')), amount);
      await tester.tap(find.byKey(const Key('save')));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const Key('reorder-tip')), findsOneWidget);
    // The day header, and the date line of each of the two entries.
    expect(find.text(_todayLabel()), findsNWidgets(3));
    final order = ['40', '30', '100,000'];
    // The newest is on top.
    expect(_topToBottom(tester, order), ['40', '30', '100,000']);

    Future<void> holdAndDrag(String text, double dy) async {
      final gesture = await tester.startGesture(
        tester.getCenter(find.text(text)),
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(Offset(0, dy / 10));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pumpAndSettle();
    }

    // A drag without the hold scrolls; it does not move the entry.
    await tester.drag(find.text('40'), const Offset(0, 80));
    await tester.pumpAndSettle();
    expect(_topToBottom(tester, order), ['40', '30', '100,000']);

    // Far down: it stops at the end of today, above 15 Nov.
    await holdAndDrag('40', 600);
    expect(_topToBottom(tester, order), ['30', '40', '100,000']);
    expect(find.byType(SnackBar), findsNothing);

    // The order is saved: it is the same after leaving and coming back.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();
    expect(_topToBottom(tester, order), ['30', '40', '100,000']);

    // A new entry today goes on top of the day.
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amount')), '50');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(_topToBottom(tester, ['50', ...order]), [
      '50',
      '30',
      '40',
      '100,000',
    ]);
  });

  testWidgets('entries: whole days fill the page, more show on scroll', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Mom gets 40 more entries, one a day from 1 Sep to 10 Oct 2026.
    final prefs = await SharedPreferences.getInstance();
    // Without the data version, the first start replaces the data.
    await prefs.setString('local.schema', '2');
    await prefs.setString(
      'local.transactions',
      jsonEncode([
        ...sampleTransactions,
        for (var i = 1; i <= 40; i++)
          {
            'id': 'extra-$i',
            'account_id': 'acc-mom',
            'kind': 'sent',
            'amount_minor': (1000 + i) * 100,
            'balance_delta_minor': (1000 + i) * 100,
            'occurred_on': toIsoDate(DateTime(2026, 9, i)),
            'recorded_at': '2026-10-11T08:00:00.000Z',
            'recorded_by': ownerUserId,
          },
      ]),
    );
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();

    // The page is filled: more than one day shows, but not all 42.
    expect(find.byKey(const Key('back-to-top')), findsNothing);
    expect(find.text('100,000'), findsOneWidget);
    expect(find.text('500,000'), findsOneWidget);
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    expect(position.extentAfter, greaterThanOrEqualTo(400));
    expect(find.text('1,001'), findsNothing);

    // Scrolling down adds the older days, down to the oldest.
    await tester.scrollUntilVisible(
      find.text('1,001'),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('1,001'), findsOneWidget);

    // Deep down, Back to top shows; it goes up and hides again.
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('back-to-top')), findsOneWidget);
    await tester.tap(find.byKey(const Key('back-to-top')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('person-name')).hitTestable(), findsOneWidget);
    expect(find.byKey(const Key('back-to-top')), findsNothing);
  });

  testWidgets('by category: the largest five, then Show all', (tester) async {
    _tallScreen(tester);
    // Mom gets one entry in each of 8 categories, Cat 1 the smallest.
    final names = [for (var i = 1; i <= 8; i++) 'Cat $i'];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('local.schema', '2');
    await prefs.setString(
      'local.categories',
      jsonEncode([
        for (final name in names)
          {'name': name, 'last_used_at': '2026-10-11T08:00:00.000Z'},
      ]),
    );
    await prefs.setString(
      'local.transactions',
      jsonEncode([
        for (final (i, name) in names.indexed)
          {
            'id': 'cat-$i',
            'account_id': 'acc-mom',
            'kind': 'sent',
            'amount_minor': (i + 1) * 100000,
            'balance_delta_minor': (i + 1) * 100000,
            'occurred_on': '2026-10-01',
            'recorded_at': '2026-10-11T08:00:00.000Z',
            'recorded_by': ownerUserId,
            'category': name,
          },
      ]),
    );
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();

    Finder total(String name) => find.byKey(ValueKey('total-named-$name'));
    for (final name in ['Cat 8', 'Cat 7', 'Cat 6', 'Cat 5', 'Cat 4']) {
      expect(total(name), findsOneWidget);
    }
    expect(total('Cat 3'), findsNothing);
    expect(find.text('Show all 8 categories'), findsOneWidget);

    await tester.tap(find.byKey(const Key('category-show-all')));
    await tester.pumpAndSettle();
    for (final name in names) {
      expect(total(name), findsOneWidget);
    }
    await tester.tap(find.text('Show fewer'));
    await tester.pumpAndSettle();
    expect(total('Cat 3'), findsNothing);
  });

  testWidgets('entries: only the chosen categories, one or more', (
    tester,
  ) async {
    _tallScreen(tester);
    // One day: two Food, one Bills, one with no category. A day before: Gift.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('local.schema', '2');
    await prefs.setString(
      'local.categories',
      jsonEncode([
        for (final name in ['Food', 'Bills', 'Gift'])
          {'name': name, 'last_used_at': '2026-10-11T08:00:00.000Z'},
      ]),
    );
    await prefs.setString(
      'local.transactions',
      jsonEncode([
        for (final (i, (category, day)) in [
          ('Food', '02'),
          ('food', '02'),
          ('Bills', '02'),
          (null, '02'),
          ('Gift', '01'),
        ].indexed)
          {
            'id': 'e$i',
            'account_id': 'acc-mom',
            'kind': 'sent',
            'amount_minor': (i + 1) * 100000,
            'balance_delta_minor': (i + 1) * 100000,
            'occurred_on': '2026-10-$day',
            'recorded_at': '2026-10-11T08:00:00.000Z',
            'recorded_by': ownerUserId,
            'category': ?category,
          },
      ]),
    );
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();

    Future<void> tap(Key key) async {
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
    }

    Set<int> shown() => {
      for (var i = 0; i < 5; i++)
        if (find.byKey(ValueKey('entry-e$i')).evaluate().isNotEmpty) i,
    };
    bool canDrag() => tester
        .widgetList<ReorderableDelayedDragStartListener>(
          find.byType(ReorderableDelayedDragStartListener),
        )
        .any((w) => w.enabled);

    expect(shown(), {0, 1, 2, 3, 4});
    expect(canDrag(), isTrue);

    // One category, also spelled another way. The list behind changes at
    // each tick.
    await tap(const Key('sort'));
    await tap(const Key('sort-categories'));
    await tap(const ValueKey('choose-named-Food'));
    expect(shown(), {0, 1});
    // Two and three, one of them "No category".
    await tap(const ValueKey('choose-named-Gift'));
    expect(shown(), {0, 1, 4});
    await tap(const ValueKey('choose-none-'));
    expect(shown(), {0, 1, 3, 4});
    // Untick one.
    await tap(const ValueKey('choose-named-Food'));
    expect(shown(), {3, 4});
    await tap(const Key('categories-done'));
    // Each chosen category has a bubble, on.
    Finder bubble(String key) => find.byKey(ValueKey('bubble-$key'));
    bool isOn(String key) => tester.widget<FilterChip>(bubble(key)).selected;
    expect(find.byType(FilterChip), findsNWidgets(2));
    expect(isOn('named-Gift'), isTrue);
    expect(isOn('none-'), isTrue);
    // Some entries of a day are hidden, so they cannot be moved.
    expect(canDrag(), isFalse);
    expect(find.byKey(const Key('reorder-tip')), findsNothing);
    // By category still shows every total.
    expect(find.byKey(const ValueKey('total-named-Bills')), findsOneWidget);

    // A tap turns a bubble off, but it stays; another tap turns it on.
    await tap(const ValueKey('bubble-none-'));
    expect(isOn('none-'), isFalse);
    expect(shown(), {4});
    // Another category picked now starts on; this one stays off.
    await tap(const Key('sort'));
    await tap(const Key('sort-categories'));
    await tap(const ValueKey('choose-named-Bills'));
    await tap(const Key('categories-done'));
    expect(isOn('named-Bills'), isTrue);
    expect(isOn('none-'), isFalse);
    expect(shown(), {2, 4});
    // All off: every entry shows, and can be moved.
    final note = find.byKey(const Key('no-filter-note'));
    await tap(const ValueKey('bubble-named-Bills'));
    expect(note, findsNothing);
    await tap(const ValueKey('bubble-named-Gift'));
    expect(note, findsOneWidget);
    expect(find.byType(FilterChip), findsNWidgets(3));
    expect(shown(), {0, 1, 2, 3, 4});
    expect(canDrag(), isTrue);
    await tap(const ValueKey('bubble-none-'));
    expect(note, findsNothing);
    await tap(const ValueKey('bubble-named-Gift'));
    expect(shown(), {3, 4});

    // Works together with the order.
    double top(int i) =>
        tester.getTopLeft(find.byKey(ValueKey('entry-e$i'))).dy;
    expect(top(3), lessThan(top(4)));
    await tap(const Key('sort'));
    await tap(const Key('sort-oldestDate'));
    expect(shown(), {3, 4});
    expect(top(4), lessThan(top(3)));

    // The last chosen entry goes away: the list says why it is empty.
    await tap(const Key('sort'));
    await tap(const Key('sort-categories'));
    await tap(const ValueKey('choose-none-'));
    await tap(const Key('categories-done'));
    expect(bubble('none-'), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('entry-e4')),
        matching: find.byTooltip('More'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove this entry'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No entries in the chosen categories.'), findsOneWidget);
    expect(isOn('named-Gift'), isTrue);

    // Every entry again.
    await tap(const Key('entry-filter-clear'));
    expect(shown(), {0, 1, 2, 3});
    expect(find.byType(FilterChip), findsNothing);
    expect(note, findsNothing);
    expect(canDrag(), isTrue);
  });

  testWidgets('sort the entries and pick a date range', (tester) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();

    // Add 20 with no date. Mom's other entries: 100,000 on 15 Nov and
    // 500,000 on 3 Nov.
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    await _noDate(tester);
    await tester.enterText(find.byKey(const Key('amount')), '20');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();

    Future<void> sortBy(String order) async {
      await tester.tap(find.byKey(const Key('sort')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('sort-$order')));
      await tester.pumpAndSettle();
    }

    // Newest date first by default; undated entries last.
    expect(_topToBottom(tester, ['20', '500,000', '100,000']), [
      '100,000',
      '500,000',
      '20',
    ]);
    await sortBy('oldestDate');
    expect(_topToBottom(tester, ['20', '500,000', '100,000']), [
      '500,000',
      '100,000',
      '20',
    ]);

    // The dated entries keep that order.
    expect(_topToBottom(tester, ['500,000', '100,000']), [
      '500,000',
      '100,000',
    ]);

    // Pick 1 to 10 November: only the 500,000 is in it.
    await tester.tap(find.byKey(const Key('month')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Date range…').last);
    await tester.pumpAndSettle();
    await _pickRange(tester, DateTime(2026, 11, 1), DateTime(2026, 11, 10));
    expect(find.text('Entries from 1 Nov 2026 to 10 Nov 2026'), findsOneWidget);
    expect(find.text('1 Nov 2026 – 10 Nov 2026'), findsOneWidget);
    expect(find.text('500,000'), findsOneWidget);
    expect(find.text('100,000'), findsNothing);
    expect(_totalText(tester, 'Bills'), 'You sent 500,000');
    expect(find.byKey(const ValueKey('total-named-Pay back')), findsNothing);
    // An undated entry is in no period, so it is hidden.
    expect(find.text('20'), findsNothing);

    // Back to all months.
    await tester.tap(find.byKey(const Key('month')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All months').last);
    await tester.pumpAndSettle();
    expect(find.text('100,000'), findsOneWidget);
  });

  testWidgets('phone width: long names and the largest amounts fit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');

    // A 100-letter name, the longest allowed.
    final longName = 'Bartholomew ' * 8 + 'Kim';
    // Add person is the last line of the people card: scroll it out from
    // under the New entry button.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-person')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('account-name')), longName);
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();

    // Turn cents on, so the amounts are as long as they get.
    await tester.tap(find.byKey(const Key('settings')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('show-cents')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('show-cents')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // The largest amount, twice: the balance is above the largest amount
    // one entry may have.
    await tester.tap(find.text(longName));
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await _addEntry(tester, button: 'send', amount: '999999999999.99');
    }
    // The balance, and the total in By category.
    expect(find.textContaining('1,999,999,999,999.98'), findsNWidgets(2));

    // Settle cannot record more than one entry may have: it says why, and
    // nothing changes. The message fits the narrow phone.
    await tester.ensureVisible(find.byKey(const Key('settle')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('settle')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'This balance is too large to settle in one entry. The largest '
        'entry is 999,999,999,999.99. Record the payment in parts.',
      ),
      findsOneWidget,
    );
    // The balance, and the total in By category.
    expect(find.textContaining('1,999,999,999,999.98'), findsNWidgets(2));
    // The long message covers the bottom of this narrow page for 8 s.
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();

    // A date range, and the sort menu.
    await tester.tap(find.byKey(const Key('month')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Date range…').last);
    await tester.pumpAndSettle();
    await _pickRange(tester, DateTime(2000), DateTime(2030, 12, 31));
    expect(find.text('Entries from 1 Jan 2000 to 31 Dec 2030'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sort-oldestDate')));
    await tester.pumpAndSettle();
    // Back to all months. The same person keeps the period, and the test
    // font is too wide for a picker header with two years in it.
    await tester.ensureVisible(find.byKey(const Key('month')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('month')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All months').last);
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // The main screen with a Settle button next to the long name.
    expect(
      find.byKey(ValueKey('settle-${_accountId(tester, longName)}')),
      findsOneWidget,
    );

    // Indonesian texts are longer.
    await _pickLanguage(tester, 'Bahasa Indonesia');
    // Scroll the row up, away from the two buttons at the bottom.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text(longName));
    await tester.pumpAndSettle();
    expect(find.text('Lunasi'), findsOneWidget);
    // Pencil and trash at the right end of the name line, Settle at the
    // right end of the balance line, all inside the card.
    expect(find.byKey(const Key('person-menu')), findsNothing);
    final card = tester.getRect(find.byType(Card).first);
    final name = tester.getRect(find.byKey(const Key('person-name')));
    final edit = tester.getRect(find.byKey(const Key('edit-person')));
    final trash = tester.getRect(find.byKey(const Key('remove-person')));
    final balance = tester.getRect(find.byKey(const Key('balance')));
    final settle = tester.getRect(find.byKey(const Key('settle')));
    expect(edit.left, greaterThanOrEqualTo(name.right));
    expect(trash.left, greaterThanOrEqualTo(edit.right));
    expect(trash.right, lessThanOrEqualTo(card.right));
    expect(edit.bottom, lessThanOrEqualTo(balance.top + 1));
    expect(settle.left, greaterThanOrEqualTo(balance.right));
    expect(settle.right, lessThanOrEqualTo(card.right));
    expect(settle.top, greaterThan(name.top));
    // Both dialogs, with the long name.
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('edit-person')));
    await tester.pumpAndSettle();
    expect(find.text('Ubah nama'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('remove-person')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Belum lunas: '), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('month')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('month')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rentang tanggal…').last);
    await tester.pumpAndSettle();
    // The popup fits the phone in Indonesian, then Batal closes it.
    expect(find.text('Pilih tanggal'), findsOneWidget);
    await tester.tap(find.byKey(const Key('range-cancel')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sort-oldestDate')));
    await tester.pumpAndSettle();
    expect(find.text('Tanggal terlama dulu'), findsNothing);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('theme-ocean')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('theme-ocean')));
    await tester.pumpAndSettle();
    expect(find.text('Samudra'), findsOneWidget);
  });

  testWidgets('the theme changes at once and stays after reopening', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    Color page() =>
        Theme.of(tester.element(find.byKey(const Key('email'))))
            .colorScheme
            .surface;

    expect(app().themeMode, ThemeMode.system);
    await tester.tap(find.byKey(const Key('settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('theme-ocean')));
    await tester.pumpAndSettle();
    expect(app().theme, same(oceanTheme));
    expect(page(), const Color(0xFFEAF4FB));

    // The settings stay open, so the user can try another one.
    await tester.tap(find.byKey(const Key('theme-dark')));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byKey(const Key('email')))).brightness,
      Brightness.dark,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await _reopenApp(tester);
    expect(app().themeMode, ThemeMode.dark);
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
    expect(_onLine('Mom', 'Berutang 400.000 kepada Anda'), findsOneWidget);
    expect(_onLine('Rina', 'Anda berutang 200.000'), findsOneWidget);
    expect(find.text('Lunas'), findsOneWidget);

    await tester.tap(find.text('Sam'));
    await tester.pumpAndSettle();
    expect(find.text('Saya kirim ke Sam'), findsOneWidget);
    await _addEntry(tester, button: 'send', amount: '1500');
    expect(find.text('Berutang 1.500 kepada Anda'), findsOneWidget);
    // Material's own texts are translated too: "Back" is "Kembali".
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    await _reopenApp(tester);
    expect(_onLine('Sam', 'Berutang 1.500 kepada Anda'), findsOneWidget);

    await _pickLanguage(tester, 'English');
    expect(_onLine('Sam', 'Owes you 1,500'), findsOneWidget);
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

  testWidgets('a sign-out in another tab: the next action asks to sign in', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    expect(find.text('Sam'), findsOneWidget);

    // Another tab signs out: the saved session is gone.
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('local.session_user_id');

    // The next action here is refused, and the sign-in screen says why.
    await tester.tap(find.text('Sam'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('email')), findsOneWidget);
    expect(find.text('Sam'), findsNothing);
    expect(
      find.text('You were signed out. Please sign in again.'),
      findsOneWidget,
    );

    // Signing in again works and the message goes away.
    await _signIn(tester, 'owner@test.local', 'owner123');
    expect(find.text('Sam'), findsOneWidget);
    expect(
      find.text('You were signed out. Please sign in again.'),
      findsNothing,
    );
  });

  testWidgets('main screen totals, quick add, and search with filters', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');

    // Mom owes 400,000 and Dad 250,000. You owe Rina 200,000.
    expect(_keyText(tester, 'total-owed-to-you'), '650,000');
    expect(_keyText(tester, 'total-you-owe'), '200,000');

    // Quick add: the form asks who the entry is with.
    await tester.tap(find.byKey(const Key('quick-add')));
    await tester.pumpAndSettle();
    expect(find.text('Choose who this entry is with'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '50000');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    // The hint and the error.
    expect(find.text('Choose a person.'), findsNWidgets(2));
    await tester.tap(find.byKey(const Key('person')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Dad'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a person.'), findsNothing);
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('Saved: You sent Dad, 50,000.'), findsOneWidget);
    expect(_keyText(tester, 'total-owed-to-you'), '700,000');
    expect(_onLine('Dad', 'Owes you 300,000'), findsOneWidget);

    // Search: with no words or filters, every entry of every person. The
    // search box has the keyboard at once.
    await tester.tap(find.byKey(const Key('open-search')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(const Key('search-text')),
              matching: find.byType(EditableText),
            ),
          )
          .focusNode
          .hasFocus,
      isTrue,
    );
    expect(
      _keyText(tester, 'search-summary'),
      '8 entries · You sent 975,000 · You received 475,000',
    );
    // A word finds the category.
    await tester.enterText(find.byKey(const Key('search-text')), 'groceries');
    await tester.pumpAndSettle();
    expect(
      _keyText(tester, 'search-summary'),
      '2 entries · You sent 75,000 · You received 300,000',
    );
    expect(find.text('Rina sent you · Groceries'), findsOneWidget);
    // Only what you received.
    await tester.tap(find.byKey(const Key('filter-kind')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'You received'));
    await tester.pumpAndSettle();
    expect(
      _keyText(tester, 'search-summary'),
      '1 entry · You sent 0 · You received 300,000',
    );
    // Clear filters empties the text too.
    await tester.tap(find.byKey(const Key('filter-clear')));
    await tester.pumpAndSettle();
    expect(_fieldText(tester, 'search-text'), '');
    expect(find.byKey(const Key('filter-clear')), findsNothing);
    // One person, and an amount typed as words.
    await tester.tap(find.byKey(const Key('filter-person')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Mom'));
    await tester.pumpAndSettle();
    expect(_keyText(tester, 'search-summary'), startsWith('2 entries'));
    await tester.enterText(find.byKey(const Key('search-text')), '500');
    await tester.pumpAndSettle();
    expect(
      _keyText(tester, 'search-summary'),
      '1 entry · You sent 500,000 · You received 0',
    );
    await tester.enterText(find.byKey(const Key('search-text')), 'xyz');
    await tester.pumpAndSettle();
    expect(find.text('No entries match.'), findsOneWidget);
  });

  testWidgets('search from a person: only them, the main search is kept', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    String typed() => tester
        .widget<TextField>(find.byKey(const Key('search-text')))
        .controller!
        .text;
    String person() => tester
        .widget<MenuField<String>>(find.byKey(const Key('filter-person')))
        .value!;

    // A search on the main screen.
    await tap(find.byKey(const Key('open-search')));
    await tester.enterText(find.byKey(const Key('search-text')), 'groceries');
    await tester.pumpAndSettle();
    await tap(find.byTooltip('Back'));

    // On Mom's screen it starts new, with only her 2 entries.
    await tap(find.text('Mom'));
    await tap(find.byKey(const Key('search-person')));
    expect(typed(), isEmpty);
    expect(person(), 'acc-mom');
    expect(_keyText(tester, 'search-summary'), startsWith('2 entries'));
    expect(find.byKey(const Key('filter-clear')), findsNothing);
    await tester.enterText(find.byKey(const Key('search-text')), 'groceries');
    await tester.pumpAndSettle();
    expect(find.text('No entries match.'), findsOneWidget);
    // Clear filters keeps the person.
    await tap(find.byKey(const Key('filter-clear')));
    expect(typed(), isEmpty);
    expect(person(), 'acc-mom');
    expect(_keyText(tester, 'search-summary'), startsWith('2 entries'));
    await tap(find.byTooltip('Back'));
    expect(find.byKey(const Key('person-name')), findsOneWidget);
    await tap(find.byTooltip('Back'));

    // The main search is as it was.
    await tap(find.byKey(const Key('open-search')));
    expect(typed(), 'groceries');
    expect(person(), '');
    expect(
      _keyText(tester, 'search-summary'),
      '2 entries · You sent 75,000 · You received 300,000',
    );
  });

  testWidgets('reports: totals and the four charts, by period and person', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.byKey(const Key('open-reports')));
    await tester.pumpAndSettle();

    // The last 12 months, everyone.
    Finder inCard(String card, String text) =>
        find.descendant(of: find.byKey(Key(card)), matching: find.text(text));
    expect(inCard('report-totals', 'Everyone'), findsOneWidget);
    expect(_figure(tester, 'report-sent'), 'You sent 925,000');
    expect(_figure(tester, 'report-received'), 'You received 475,000');

    // By month: the newest month with entries is shown first; a tap shows
    // another month.
    expect(
      _keyText(tester, 'month-detail'),
      'November 2026\nYou sent 675,000 · You received 475,000',
    );
    await tester.tap(find.byKey(const ValueKey('month-bar-2026-10')));
    await tester.pumpAndSettle();
    expect(
      _keyText(tester, 'month-detail'),
      'October 2026\nYou sent 250,000 · You received 0',
    );

    // The scale says the full figure, like the other amounts.
    expect(find.textContaining('Top: '), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Top: [\d,]+$')), findsOneWidget);

    // By category and by person, largest first.
    expect(
      find.byKey(const ValueKey('bars-category-named-Groceries')),
      findsOneWidget,
    );
    // Bills: only sent (500,000); the received side is 0, so it is left
    // out. Groceries has both.
    Finder inBars(String id, String text) => find.descendant(
      of: find.byKey(ValueKey('bars-category-named-$id')),
      matching: find.text(text),
    );
    expect(inBars('Bills', '500,000'), findsOneWidget);
    expect(inBars('Bills', '0'), findsNothing);
    expect(inBars('Groceries', '75,000'), findsOneWidget);
    expect(inBars('Groceries', '300,000'), findsOneWidget);
    expect(_topToBottom(tester, ['Mom', 'Rina', 'Dad', 'Sam']).first, 'Mom');
    // The net balance: 650,000 owed to you minus 200,000 you owe.
    await tester.ensureVisible(find.byKey(const Key('balance-detail')));
    await tester.pumpAndSettle();
    expect(
      _keyText(tester, 'balance-detail'),
      '20 Nov 2026\nNet: owed to you 450,000',
    );
    // The last date sits at the right end of the line.
    expect(
      tester.getTopRight(find.byKey(const Key('balance-last-date'))).dx,
      moreOrLessEquals(
        tester.getTopRight(find.byKey(const Key('balance-chart'))).dx,
      ),
    );

    // One person: no "By person" chart, and their own balance.
    await tester.ensureVisible(find.byKey(const Key('report-person')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('report-person')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Rina'));
    await tester.pumpAndSettle();
    expect(inCard('report-totals', 'Rina'), findsOneWidget);
    expect(find.byKey(const Key('chart-people')), findsNothing);
    expect(_keyText(tester, 'balance-detail'), '18 Nov 2026\nYou owe 200,000');

    // Last year has no entries.
    await tester.tap(find.byKey(const Key('report-period')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Last year'));
    await tester.pumpAndSettle();
    expect(_figure(tester, 'report-sent'), 'You sent 0');
    // Months, categories, and balance: all empty.
    expect(find.text('No entries in this period.'), findsNWidgets(3));
    expect(find.byKey(const Key('month-detail')), findsNothing);

    // The choices stay after leaving the screen, while the app is open.
    await tester.tap(find.byKey(const Key('report-period')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'All time'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-reports')));
    await tester.pumpAndSettle();
    expect(inCard('report-totals', 'Rina'), findsOneWidget);
    expect(find.text('All time'), findsOneWidget);
  });

  testWidgets('Google Sheet: a wrong link, connect, send, conflict, restore', (
    tester,
  ) async {
    _tallScreen(tester);
    final sheet = FakeSheetScript();
    await _startApp(tester, sheet: sheet);
    await _signIn(tester, 'owner@test.local', 'owner123');
    expect(find.byKey(const Key('sync-status')), findsNothing);
    await _openSettingsPage(tester, 'open-google-sheet');
    expect(_keyText(tester, 'sheet-status'), 'No link saved.');

    // A link that is not an Apps Script web app, and no key.
    await tester.enterText(
      find.byKey(const Key('sheet-link')),
      'https://example.com/exec',
    );
    await tester.tap(find.byKey(const Key('sheet-save')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'The link must start with https://script.google.com/ and end '
        'with /exec.',
      ),
      findsOneWidget,
    );
    expect(find.text('Enter the secret key.'), findsOneWidget);

    // A wrong key: said in the status line, nothing is sent.
    const link = 'https://script.google.com/macros/s/AKfy123/exec';
    await tester.enterText(find.byKey(const Key('sheet-link')), link);
    await tester.enterText(find.byKey(const Key('sheet-key')), 'wrong');
    await tester.tap(find.byKey(const Key('sheet-save')));
    await tester.pumpAndSettle();
    expect(
      _keyText(tester, 'sheet-status'),
      startsWith('The secret key does not match'),
    );

    // The right key: the Sheet is empty, so it asks to copy the data.
    await tester.enterText(find.byKey(const Key('sheet-key')), 'secret');
    await tester.tap(find.byKey(const Key('sheet-save')));
    await tester.pumpAndSettle();
    expect(find.textContaining('This device has 4 people'), findsOneWidget);
    expect(sheet.pushes, 0);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(_keyText(tester, 'sheet-status'), 'Link saved. Not connected yet.');
    await tester.tap(find.byKey(const Key('sheet-sync')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy to Sheet'));
    await tester.pumpAndSettle();
    expect(
      _keyText(tester, 'sheet-status'),
      startsWith('All changes are in the Sheet. Last checked: '),
    );
    // The message shows inside the popup, and does not cover the buttons.
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('All changes are in the Sheet.'),
      ),
      findsOneWidget,
    );
    expect(
      tester.getRect(find.byType(SnackBar)).top,
      greaterThanOrEqualTo(
        tester.getRect(find.byKey(const Key('sheet-restore'))).bottom,
      ),
    );
    expect(sheet.rows('accounts'), hasLength(4));
    await tester.tap(find.byKey(const Key('close-panel')));
    await tester.pumpAndSettle();

    // A change goes to the Sheet by itself, a few seconds later.
    Future<void> addPerson(String name) async {
      await tester.tap(find.byKey(const Key('add-person')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('account-name')), name);
      await tester.tap(find.byKey(const Key('save-person')));
      await tester.pumpAndSettle();
    }

    await addPerson('Kim');
    // The change is counted in the background, after the dialog is done.
    await tester.pumpAndSettle();
    expect(find.byTooltip('1 change is waiting to be sent.'), findsOneWidget);
    expect(sheet.rows('accounts'), hasLength(4));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(sheet.rows('accounts'), hasLength(5));
    expect(find.byIcon(Icons.cloud_done_outlined), findsOneWidget);

    // Still connected after a restart, with the link and the key kept.
    await _reopenApp(tester, sheet: sheet);
    await tester.tap(find.byKey(const Key('sync-status')));
    await tester.pumpAndSettle();
    expect(_fieldText(tester, 'sheet-link'), link);
    expect(_fieldText(tester, 'sheet-key'), 'secret');
    await tester.tap(find.byKey(const Key('close-panel')));
    await tester.pumpAndSettle();

    // Another device takes Kim out of the Sheet, then this one adds Lee.
    sheet.changedElsewhere();
    sheet.rows('accounts').removeWhere((a) => a['display_name'] == 'Kim');
    await addPerson('Lee');
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sync-status')));
    await tester.pumpAndSettle();
    expect(
      _keyText(tester, 'sheet-status'),
      startsWith('The Sheet was changed on another device.'),
    );
    await tester.tap(find.byKey(const Key('sheet-sync')));
    await tester.pumpAndSettle();
    expect(find.text('Which data do you want to keep?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sync-load')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Loaded from the Sheet: 4 people'), findsOne);
    await tester.tap(find.byKey(const Key('close-panel')));
    await tester.pumpAndSettle();
    expect(find.text('Kim'), findsNothing);
    expect(find.text('Lee'), findsNothing);
    expect(find.text('Mom'), findsOneWidget);

    // Restore shows an edit made by hand in the Sheet.
    (sheet.rows('accounts').first as Map)['display_name'] = 'Tante';
    await tester.tap(find.byKey(const Key('sync-status')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet-restore')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    expect(find.text('Tante'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sheet-remove')));
    await tester.pumpAndSettle();
    expect(_keyText(tester, 'sheet-status'), 'No link saved.');
    expect(_fieldText(tester, 'sheet-link'), '');
  });

  testWidgets('phone width: the new screens fit in Indonesian', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await _pickLanguage(tester, 'Bahasa Indonesia');

    // Reports, with every chart scrolled into view.
    await tester.tap(find.byKey(const Key('open-reports')));
    await tester.pumpAndSettle();
    for (final card in [
      'chart-months',
      'chart-categories',
      'chart-people',
      'chart-balance',
    ]) {
      await tester.ensureVisible(find.byKey(Key(card)));
      await tester.pumpAndSettle();
    }
    // Tap the left end of the line: the first day with entries.
    await tester.tapAt(
      tester.getTopLeft(find.byKey(const Key('balance-chart'))),
    );
    await tester.pumpAndSettle();
    expect(_keyText(tester, 'balance-detail'), startsWith('20 Okt 2026'));
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    // Search, with every filter set.
    await tester.tap(find.byKey(const Key('open-search')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('search-text')), 'a');
    await tester.tap(find.byKey(const Key('filter-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Groceries'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('filter-clear')), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    // Quick add, and the Google Sheet page.
    await tester.tap(find.byKey(const Key('quick-add')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('new-person')), findsOneWidget);
    // The form is a popup: its close button says "Tutup".
    await tester.tap(find.byKey(const Key('close-form')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('open-google-sheet')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-google-sheet')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('sheet-restore')));
    await tester.pumpAndSettle();
  });

  testWidgets('one name, one person: add, quick add, and restore', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');

    // Add person with a name that is taken.
    await tester.tap(find.byKey(const Key('add-person')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('account-name')), ' RINA ');
    await tester.tap(find.byKey(const Key('save-person')));
    await tester.pumpAndSettle();
    expect(find.text('There is already a person called Rina.'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // The same from "New person" in quick add.
    await tester.tap(find.byKey(const Key('quick-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('new-person')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('account-name')), 'sam');
    await tester.tap(find.byKey(const Key('save-person')));
    await tester.pumpAndSettle();
    expect(find.text('There is already a person called Sam.'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('close-form')));
    await tester.pumpAndSettle();
    expect(find.text('Sam'), findsOneWidget);

    // Remove Sam, then add a new "Sam": the old one cannot come back while
    // the name is taken.
    await tester.tap(find.text('Sam'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('remove-person')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-person')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('account-name')), 'Sam');
    await tester.tap(find.byKey(const Key('save-person')));
    await tester.pumpAndSettle();
    expect(find.text('Sam'), findsOneWidget);
    await _openSettingsPage(tester, 'recently-deleted');
    final line = find.byKey(const ValueKey('deleted-person-acc-sam'));
    await tester.tap(find.descendant(of: line, matching: find.text('Restore')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'There is already a person called Sam. Rename or remove that '
        'person first.',
      ),
      findsOneWidget,
    );
    expect(line, findsOneWidget);
  });

  testWidgets('a lost reply, then leaving: the screen shows what was saved', (
    tester,
  ) async {
    _tallScreen(tester);
    final tools = await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');

    // Settle Rina; the reply is lost, but the payment is saved.
    tools.loseNextReply();
    await tester.tap(find.byKey(const ValueKey('settle-acc-rina')));
    await tester.pumpAndSettle();
    expect(find.textContaining('No reply from the server'), findsOneWidget);
    // Instead of Retry, open Add person and cancel.
    await tester.tap(find.byKey(const Key('add-person')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    // Rina is settled, so there is no second Settle to pay twice.
    expect(_onLine('Rina', 'Settled'), findsOneWidget);
    expect(find.byKey(const ValueKey('settle-acc-rina')), findsNothing);
    expect(_keyText(tester, 'total-you-owe'), '0');
  });

  testWidgets('quick add: lost replies, Back, and the largest amount', (
    tester,
  ) async {
    _tallScreen(tester);
    final tools = await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.byKey(const Key('quick-add')));
    await tester.pumpAndSettle();

    // Too large: a clear message, nothing is sent.
    await tester.enterText(find.byKey(const Key('amount')), '9999999999999');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(
      find.text('The largest amount is 999,999,999,999.99.'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('amount')), '700');

    // New person: the reply is lost; Back closes the dialog. The form is
    // not stuck, and Budi (saved after all) is in the list.
    await tester.tap(find.byKey(const Key('new-person')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('account-name')), 'Budi');
    tools.loseNextReply();
    await tester.tap(find.byKey(const Key('save-person')));
    await tester.pumpAndSettle();
    final dialogRetry = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Retry'),
    );
    expect(dialogRetry, findsOneWidget);
    // A tap outside does not close it.
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(dialogRetry, findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('account-name')), findsNothing);
    expect(find.byKey(const Key('save')), findsOneWidget);
    expect(find.byKey(const Key('retry')), findsNothing);
    await tester.tap(find.byKey(const Key('person')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Budi'));
    await tester.pumpAndSettle();

    // Save: the reply is lost; Retry still says what was saved.
    tools.loseNextReply();
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('retry')));
    await tester.pumpAndSettle();
    expect(find.text('Saved: You sent Budi, 700.'), findsOneWidget);
    expect(_onLine('Budi', 'Owes you 700'), findsOneWidget);
  });

  testWidgets('an empty name says "Enter a name." in both name dialogs', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');

    // Add person: only spaces is no name. Typing takes the message away.
    await tester.tap(find.byKey(const Key('add-person')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('account-name')), '   ');
    await tester.tap(find.byKey(const Key('save-person')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a name.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('account-name')), 'Kim');
    await tester.pumpAndSettle();
    expect(find.text('Enter a name.'), findsNothing);
    await tester.tap(find.byKey(const Key('save-person')));
    await tester.pumpAndSettle();
    expect(find.text('Kim'), findsOneWidget);

    // New category: the same.
    await _openSettingsPage(tester, 'open-categories');
    await tester.tap(find.byKey(const Key('new-category')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-category')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a name.'), findsOneWidget);
    expect(find.byKey(const Key('category-name')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('category-name')), 'Gifts');
    await tester.pumpAndSettle();
    expect(find.text('Enter a name.'), findsNothing);
  });

  testWidgets('settings panels are popups; menus are as wide as fields', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');

    // Each panel opens over the main screen and fits its content: nothing
    // was removed yet, so Recently deleted is short. A tap outside closes.
    for (final key in ['open-categories', 'recently-deleted']) {
      await _openSettingsPage(tester, key);
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('People owe you'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
    }
    await _openSettingsPage(tester, 'recently-deleted');
    final panel = tester.getRect(
      find.descendant(of: find.byType(Dialog), matching: find.byType(Scaffold)),
    );
    expect(panel.height, lessThan(300));
    await tester.tap(find.byKey(const Key('close-panel')));
    await tester.pumpAndSettle();

    // The form's category menu opens under the field, exactly as wide.
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category')));
    await tester.pumpAndSettle();
    final field = tester.getRect(find.byKey(const Key('category')));
    final item = tester.getRect(
      find.widgetWithText(MenuItemButton, 'No category'),
    );
    expect(item.width, field.width);
    expect(item.left, field.left);
    expect(item.top, greaterThan(field.bottom));
    await tester.tap(find.widgetWithText(MenuItemButton, 'Bills'));
    await tester.pumpAndSettle();
    expect(_category(tester), 'Bills');
  });

  testWidgets('the entry form is a popup: a tap outside closes it', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();

    // "I sent Mom" opens the form over the person screen.
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byKey(const Key('person-name')), findsOneWidget);

    // A tap outside closes it, and nothing is saved.
    await tester.enterText(find.byKey(const Key('amount')), '10');
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('amount')), findsNothing);
    expect(find.text('Owes you 400,000'), findsOneWidget);

    // The close button too, for "Mom sent me".
    await tester.tap(find.byKey(const Key('receive')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('close-form')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('amount')), findsNothing);
  });

  testWidgets('the date range calendar is a popup; a tap outside closes it', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();

    // The month field has its label "Show" and no grey focus box.
    final month = tester.widget<InkWell>(
      find
          .descendant(
            of: find.byKey(const Key('month')),
            matching: find.byType(InkWell),
          )
          .first,
    );
    expect(month.focusColor, Colors.transparent);
    expect(find.text('Show'), findsOneWidget);

    // Its menu opens under it, exactly as wide, and marks the choice.
    await tester.tap(find.byKey(const Key('month')));
    await tester.pumpAndSettle();
    final field = tester.getRect(find.byKey(const Key('month')));
    final menuItem = tester.getRect(
      find.ancestor(
        of: find.text('All months').last,
        matching: find.byType(MenuItemButton),
      ),
    );
    expect(menuItem.left, field.left);
    expect(menuItem.width, field.width);
    expect(menuItem.top, greaterThan(field.bottom));
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.tap(find.text('November 2026').last);
    await tester.pumpAndSettle();
    expect(_keyText(tester, 'period-shown'), 'November 2026');
    await tester.tap(find.byKey(const Key('month')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All months').last);
    await tester.pumpAndSettle();
    expect(_keyText(tester, 'period-shown'), 'All months');

    await tester.tap(find.byKey(const Key('month')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Date range…').last);
    await tester.pumpAndSettle();
    // Card size, not the whole screen (1000 x 2400 here).
    final popup = find.byKey(const Key('range-popup'));
    expect(tester.getSize(popup).width, lessThanOrEqualTo(400));
    expect(tester.getSize(popup).height, lessThanOrEqualTo(600));

    // A tap outside closes it; the period stays "All months".
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('range-save')), findsNothing);
    expect(find.text('Entries'), findsOneWidget);

    // The year opens the years, a year opens its months, a month its days.
    await tester.tap(find.byKey(const Key('month')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Date range…').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('range-year')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('year-2025')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('year-2025')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('month-1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('month-3')));
    await tester.pumpAndSettle();
    expect(find.text('March'), findsOneWidget);
    expect(find.text('2025'), findsOneWidget);

    // First tap the 12th, then the 3rd: the earlier day becomes the start.
    await tester.tap(find.byKey(const Key('day-2025-03-12')));
    await tester.pumpAndSettle();
    expect(find.text('Now tap the last day'), findsOneWidget);
    await tester.tap(find.byKey(const Key('day-2025-03-03')));
    await tester.pumpAndSettle();
    expect(_keyText(tester, 'range-chosen'), '3 Mar 2025 – 12 Mar 2025');

    // The arrows move one month.
    await tester.tap(find.byKey(const Key('range-next')));
    await tester.pumpAndSettle();
    expect(find.text('April'), findsOneWidget);
    await tester.tap(find.byKey(const Key('range-save')));
    await tester.pumpAndSettle();
    expect(find.text('Entries from 3 Mar 2025 to 12 Mar 2025'), findsOneWidget);
  });

  testWidgets('entries: money out is red with "−", money in green with "+"', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();
    final theme = Theme.of(tester.element(find.text('500,000')));

    // You sent Mom 500,000 (Bills); Mom sent you 100,000 (Pay back).
    Color? colorOf(String text) =>
        tester.widget<Text>(find.text(text)).style?.color;
    expect(colorOf('500,000'), theme.colorScheme.error);
    expect(colorOf('100,000'), moneyInColor(theme));
    String signOf(String amount) => tester
        .widgetList<Text>(
          find.descendant(
            of: find
                .ancestor(of: find.text(amount), matching: find.byType(Row))
                .first,
            matching: find.byType(Text),
          ),
        )
        .first
        .data!;
    expect(signOf('500,000'), '−');
    expect(signOf('100,000'), '+');
  });

  testWidgets('a long note stops at what the server takes, and saves', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amount')), '10');
    // A pasted text longer than the limit is cut to it.
    await tester.enterText(find.byKey(const Key('note')), 'x' * 600);
    await tester.pump();
    final note = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('note')),
        matching: find.byType(TextField),
      ),
    );
    expect(note.controller!.text.length, maxNoteLength);
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();

    // Saved, not refused: the form closed and the balance moved.
    expect(find.byKey(const Key('save')), findsNothing);
    expect(find.text('Owes you 400,010'), findsOneWidget);
  });

  testWidgets('person screen: the two entry buttons look equal', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();
    final send = find.byKey(const Key('send'));
    final receive = find.byKey(const Key('receive'));
    // The same kind of button, the same size.
    expect(tester.widget(send).runtimeType, tester.widget(receive).runtimeType);
    expect(tester.getSize(send), tester.getSize(receive));
  });

  testWidgets('entry form: the amount is ready to type, Enter saves', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');

    // From the person screen the person is known: the amount has the
    // keyboard at once, and Done (Enter) saves.
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    expect(_amountHasFocus(tester), isTrue);
    tester.testTextInput.enterText('25');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('save')), findsNothing);
    expect(find.text('Owes you 400,025'), findsOneWidget);

    // Enter with no amount saves nothing and says why.
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('save')), findsOneWidget);
    expect(find.text('Owes you 400,025'), findsOneWidget);
    await tester.tap(find.byKey(const Key('close-form')));
    await tester.pumpAndSettle();

    // An edit does not open the keyboard: the person may change any field.
    await tester.tap(find.text('25'));
    await tester.pumpAndSettle();
    expect(find.text('Edit entry'), findsOneWidget);
    expect(_amountHasFocus(tester), isFalse);
    await tester.tap(find.byKey(const Key('close-form')));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // A quick add asks who first; once picked, the amount is next.
    await tester.tap(find.byKey(const Key('quick-add')));
    await tester.pumpAndSettle();
    expect(_amountHasFocus(tester), isFalse);
    await tester.tap(find.byKey(const Key('person')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Dad'));
    await tester.pumpAndSettle();
    expect(_amountHasFocus(tester), isTrue);
  });

  testWidgets('entry form: closing with something typed asks first', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();

    // Nothing typed: a tap outside closes at once.
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('save')), findsNothing);

    // An amount typed: a tap outside asks. Keep editing keeps it.
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amount')), '900');
    await tester.pump();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Discard this entry?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('keep-editing')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('save')), findsOneWidget);
    expect(find.text('You entered 900'), findsOneWidget);

    // ✕ asks too. Discard closes, and nothing was saved.
    await tester.tap(find.byKey(const Key('close-form')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('discard-form')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('save')), findsNothing);
    expect(find.text('Owes you 400,000'), findsOneWidget);

    // An edit with no change closes at once; a changed one asks.
    await tester.tap(find.text('You sent Mom · Bills'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('close-form')));
    await tester.pumpAndSettle();
    expect(find.text('Edit entry'), findsNothing);
    await tester.tap(find.text('You sent Mom · Bills'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('date-today')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('close-form')));
    await tester.pumpAndSettle();
    expect(find.text('Discard your changes?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('discard-form')));
    await tester.pumpAndSettle();
    expect(find.text('Edit entry'), findsNothing);
    expect(find.text('3 Nov 2026 · Electricity'), findsOneWidget);
  });

  testWidgets('amount: 000 button and typed shortcuts', (tester) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    bool zerosOn() =>
        tester
            .widget<TextButton>(find.byKey(const Key('amount-000')))
            .onPressed !=
        null;

    // Empty: nothing to add zeros to.
    expect(zerosOn(), isFalse);
    // 2, 000, 000 is 2,000,000.
    await tester.enterText(find.byKey(const Key('amount')), '2');
    await tester.pump();
    await tester.tap(find.byKey(const Key('amount-000')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('amount-000')));
    await tester.pump();
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(const Key('amount')),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      '2000000',
    );
    // The field keeps the focus: the number pad stays open.
    expect(_amountHasFocus(tester), isTrue);
    expect(find.text('You entered 2,000,000'), findsOneWidget);
    // After cents, zeros would break the amount: the button is off.
    await tester.enterText(find.byKey(const Key('amount')), '1,5');
    await tester.pump();
    expect(zerosOn(), isFalse);

    // Typed shortcuts, with the preview showing the full amount.
    await tester.enterText(find.byKey(const Key('amount')), '1,5jt');
    await tester.pump();
    expect(find.text('You entered 1,500,000'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '50k');
    await tester.pump();
    expect(find.text('You entered 50,000'), findsOneWidget);
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('Owes you 450,000'), findsOneWidget);
  });

  testWidgets('a new, empty app shows a welcome with the steps', (
    tester,
  ) async {
    _tallScreen(tester);
    // Saved data with nobody in it (not the sample data).
    SharedPreferences.setMockInitialValues({
      'local.schema': '2',
      'local.accounts': '[]',
      'local.transactions': '[]',
    });
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');

    expect(find.byKey(const Key('welcome')), findsOneWidget);
    expect(find.text('No one in your book yet'), findsOneWidget);
    expect(find.text('Add a person'), findsOneWidget);
    // No totals and no empty people card yet.
    expect(find.byKey(const Key('open-reports')), findsNothing);

    // The button is the first step.
    await tester.tap(find.byKey(const Key('add-person')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('account-name')), 'Ana');
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();

    // Then the usual main screen.
    expect(find.byKey(const Key('welcome')), findsNothing);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.byKey(const Key('add-person')), findsOneWidget);
  });

  testWidgets('an edit can be undone from its message', (tester) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();

    // Change 500,000 (Bills, 3 Nov) to 550,000 with a new note.
    await tester.tap(find.text('You sent Mom · Bills'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amount')), '550000');
    await tester.enterText(find.byKey(const Key('note')), 'Water too');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('Changes saved.'), findsOneWidget);
    expect(find.text('Owes you 450,000'), findsOneWidget);
    expect(find.text('3 Nov 2026 · Water too'), findsOneWidget);

    // Undo puts every old value back.
    await tester.tap(find.byKey(const Key('undo-edit')));
    await tester.pumpAndSettle();
    expect(find.text('Change undone.'), findsOneWidget);
    expect(find.text('Owes you 400,000'), findsOneWidget);
    expect(find.text('3 Nov 2026 · Electricity'), findsOneWidget);
    expect(find.text('500,000'), findsWidgets);
  });

  testWidgets('entry form: Today, Yesterday, Other date, No date', (
    tester,
  ) async {
    _tallScreen(tester);
    await _startApp(tester);
    await _signIn(tester, 'owner@test.local', 'owner123');
    await tester.tap(find.text('Mom'));
    await tester.pumpAndSettle();
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    bool chosen(String key) =>
        tester.widget<ChoiceChip>(find.byKey(Key(key))).selected;

    // A new entry starts at Today, written out below the chips.
    await tester.tap(find.byKey(const Key('send')));
    await tester.pumpAndSettle();
    expect(chosen('date-today'), isTrue);
    expect(find.text(_day(now)), findsOneWidget);
    expect(find.byKey(const Key('clear-date')), findsNothing);

    // Yesterday in one tap.
    await tester.tap(find.byKey(const Key('date-yesterday')));
    await tester.pump();
    expect(chosen('date-yesterday'), isTrue);
    expect(chosen('date-today'), isFalse);
    expect(find.text(_day(yesterday)), findsOneWidget);

    // Other date: Cancel changes nothing; OK keeps the calendar's day.
    await tester.tap(find.byKey(const Key('date-other')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('date-chosen')), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(chosen('date-yesterday'), isTrue);

    // No date is only in the calendar. The chip then says so.
    await _noDate(tester);
    expect(chosen('date-other'), isTrue);
    expect(
      find.descendant(
        of: find.byKey(const Key('date-other')),
        matching: find.text('No date'),
      ),
      findsOneWidget,
    );
    expect(find.text('Date not recorded'), findsOneWidget);

    // Back to a day: Today again.
    await tester.tap(find.byKey(const Key('date-today')));
    await tester.pump();
    expect(chosen('date-today'), isTrue);
    await tester.enterText(find.byKey(const Key('amount')), '7');
    await tester.tap(find.byKey(const Key('save')));
    await tester.pumpAndSettle();
    expect(find.text('Owes you 400,007'), findsOneWidget);

    // An older entry's day shows on the Other date chip.
    await tester.tap(find.text('You sent Mom · Bills'));
    await tester.pumpAndSettle();
    expect(chosen('date-other'), isTrue);
    expect(
      find.descendant(
        of: find.byKey(const Key('date-other')),
        matching: find.text('3 Nov 2026'),
      ),
      findsOneWidget,
    );
  });
}

/// Opens Settings, checks the signed-in account shows, and taps Sign out:
/// the question shows.
Future<void> _openSignOut(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('settings')));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('sign-out')));
  await tester.pumpAndSettle();
  expect(find.text('owner@test.local'), findsOneWidget);
  await tester.tap(find.byKey(const Key('sign-out')));
  await tester.pumpAndSettle();
}

/// [day] as the English app writes it: "16 Dec 2026".
String _day(DateTime day) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${day.day} ${months[day.month - 1]} ${day.year}';
}

/// In the entry form: Other date, then the calendar's "No date".
Future<void> _noDate(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('date-other')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('date-none')));
  await tester.pumpAndSettle();
}

/// Whether the entry form's amount field has the keyboard focus.
bool _amountHasFocus(WidgetTester tester) => tester
    .widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('amount')),
        matching: find.byType(EditableText),
      ),
    )
    .focusNode
    .hasFocus;

/// Picks [from] to [to] in the date range popup, as a user would: the
/// year, then the month, then the day, for each end. Then saves.
Future<void> _pickRange(WidgetTester tester, DateTime from, DateTime to) async {
  for (final day in [from, to]) {
    await tester.tap(find.byKey(const Key('range-year')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(Key('year-${day.year}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('year-${day.year}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('month-${day.month}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('day-${toIsoDate(day)}')));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.byKey(const Key('range-save')));
  await tester.pumpAndSettle();
}

/// The text of the [Text] widget with the key [key].
String _keyText(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key))).data!;

void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// [prefs] replaces the saved values, for example with [FullStoragePrefs].
/// [sheet] plays the script behind every link.
Future<LocalTestTools> _startApp(
  WidgetTester tester, {
  SharedPreferences? prefs,
  FakeSheetScript? sheet,
}) async {
  final LocalStore store;
  if (prefs == null) {
    store = await LocalStore.open();
  } else {
    store = LocalStore(prefs);
    await store.upgrade();
  }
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
        http: (sheet ?? FakeSheetScript()).client,
        followRedirects: false,
      ),
    },
  );
  addTearDown(syncService.dispose);
  final tools = LocalTestTools(
    store: store,
    ledger: ledgerRepository,
    onDataReplaced: syncService.refresh,
  );
  final auth = AuthViewModel(authRepository);
  final ledger = LedgerViewModel(
    SyncedLedgerRepository(ledgerRepository, onChanged: syncService.changed),
    onSessionExpired: () => auth.signOut(expired: true),
    // The reports count back from this day. The sample entries are from
    // October and November 2026.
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
      localTools: tools,
    ),
  );
  await auth.restoreSession();
  await tester.pumpAndSettle();
  return tools;
}

/// Closes the app and opens it again with what it saved.
Future<void> _reopenApp(WidgetTester tester, {FakeSheetScript? sheet}) async {
  final prefs = await SharedPreferences.getInstance();
  SharedPreferences.setMockInitialValues({
    for (final key in prefs.getKeys()) key: prefs.get(key)!,
  });
  await _startApp(tester, sheet: sheet);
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

MenuField<String> _categoryField(WidgetTester tester) =>
    tester.widget<MenuField<String>>(find.byKey(const Key('category')));

/// The chosen category name, or '' for none.
String? _category(WidgetTester tester) => _categoryField(tester).value;

/// The names in the category list on the form, in order.
List<String> _categoryChoices(WidgetTester tester) => [
  for (final choice in _categoryField(tester).choices) choice.label,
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

/// The ID of the person card that shows [name].
/// [text] inside the line of the person called [name] on the main screen.
Finder _onLine(String name, String text) => find.descendant(
  of: find.ancestor(of: find.text(name), matching: find.byType(ListTile)),
  matching: find.text(text),
);

String _accountId(WidgetTester tester, String name) {
  final card = tester.widget<ListTile>(
    find.ancestor(of: find.text(name), matching: find.byType(ListTile)),
  );
  return (card.key! as ValueKey<String>).value.substring('account-'.length);
}

/// The color of the text [text].
/// A reports figure as one line: its label, then its amount.
String _figure(WidgetTester tester, String key) => tester
    .widgetList<Text>(
      find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)),
    )
    .map((t) => t.data)
    .join(' ');

Color? _textColor(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

/// [texts] as they appear on screen, from top to bottom.
List<String> _topToBottom(WidgetTester tester, List<String> texts) =>
    [...texts]..sort(
      (a, b) => tester
          .getTopLeft(find.text(a))
          .dy
          .compareTo(tester.getTopLeft(find.text(b)).dy),
    );

/// Today as the app writes dates in English, such as "7 Dec 2026".
String _todayLabel() {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final now = DateTime.now();
  return '${now.day} ${months[now.month - 1]} ${now.year}';
}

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
  await tester.ensureVisible(find.byKey(Key(button)));
  await tester.pump();
  await tester.tap(find.byKey(Key(button)));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('amount')), amount);
  // On a phone the Save button can be below the screen edge.
  await tester.ensureVisible(find.byKey(const Key('save')));
  await tester.pump();
  await tester.tap(find.byKey(const Key('save')));
  await tester.pumpAndSettle();
}
