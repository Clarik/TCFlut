// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsAmounts => 'Amounts';

  @override
  String get settingsShowCents => 'Show cents';

  @override
  String get settingsShowCentsHint =>
      'When off, amounts are rounded down to whole numbers.';

  @override
  String get close => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String get retry => 'Retry';

  @override
  String get tryAgain => 'Try again';

  @override
  String get save => 'Save';

  @override
  String get saving => 'Saving…';

  @override
  String get discard => 'Discard';

  @override
  String get add => 'Add';

  @override
  String get signOut => 'Sign out';

  @override
  String get signInSubtitle => 'Sign in to see your records.';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get signInButton => 'Sign in';

  @override
  String get signInMissingFields => 'Enter your email and password.';

  @override
  String get signInWrongLogin => 'Wrong email or password.';

  @override
  String get signInFailed => 'Sign-in failed. Try again.';

  @override
  String get testLoginsTitle => 'Local mode. Tap a test login:';

  @override
  String testLogin(String role, String email) {
    return '$role: $email';
  }

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleMember => 'Member';

  @override
  String get roleNoAccess => 'No access';

  @override
  String get noAccessTitle => 'No access';

  @override
  String noAccessBody(String email) {
    return 'You are signed in as $email, but this login has no access to any expense records. Ask the owner to give you access.';
  }

  @override
  String get problemForbidden => 'You do not have access to do this.';

  @override
  String get problemInvalidInput =>
      'The server did not accept this. Check the values and try again.';

  @override
  String get problemNoReply =>
      'No reply from the server. Check the connection and try again.';

  @override
  String get problemUnexpected => 'Something went wrong. Try again.';

  @override
  String greeting(String name) {
    return 'Hi, $name';
  }

  @override
  String get personalAccountName => 'Personal';

  @override
  String get personalSpending => 'Personal spending';

  @override
  String get personalSpendingHint =>
      'Your expenses and bills others paid for you';

  @override
  String get trackedAccounts => 'Tracked accounts';

  @override
  String get yourAccounts => 'Your accounts';

  @override
  String get noTrackedAccounts =>
      'No tracked accounts yet. Use Add account to track a person or group.';

  @override
  String get noAccounts => 'No accounts yet.';

  @override
  String get recentEntries => 'Recent entries';

  @override
  String get noEntries => 'No entries yet.';

  @override
  String get addAccount => 'Add account';

  @override
  String get addAccountHint =>
      'A person or group to track, such as Travel group.';

  @override
  String get accountNameLabel => 'Name';

  @override
  String get addAccountRetryNote =>
      'Retry sends the same request. The account is added only once.';

  @override
  String get testToolsTooltip => 'Local test tools';

  @override
  String get testToolLoseReply => 'Test: lose the next reply';

  @override
  String get testToolReset => 'Test: reset sample data';

  @override
  String get testLoseReplyDone =>
      'The next save is stored, but the app gets no reply. Then use Retry.';

  @override
  String get testResetTitle => 'Reset sample data?';

  @override
  String get testResetBody =>
      'This deletes every local account and entry on this device and puts the sample data back.';

  @override
  String get testResetConfirm => 'Reset';

  @override
  String get testResetDone => 'Sample data restored.';

  @override
  String get fullHistory => 'Full history';

  @override
  String get latestEntries => 'Latest entries';

  @override
  String get addEntry => 'Add entry';

  @override
  String get addSpending => 'Add spending';

  @override
  String get addExpense => 'Add expense';

  @override
  String get settleUp => 'Settle up';

  @override
  String get yourSpending => 'Your spending';

  @override
  String get yourSpendingHint =>
      'Your expenses, plus bills others paid for you.';

  @override
  String get balanceTitle => 'Balance';

  @override
  String spendingLine(String amount) {
    return 'Spending: $amount';
  }

  @override
  String get balanceSettled => 'Settled';

  @override
  String balanceTheyOweYou(String amount) {
    return 'They owe you $amount';
  }

  @override
  String balanceYouOweThem(String amount) {
    return 'You owe them $amount';
  }

  @override
  String balanceYouOweOwner(String owner, String amount) {
    return 'You owe $owner $amount';
  }

  @override
  String balanceOwnerOwesYou(String owner, String amount) {
    return '$owner owes you $amount';
  }

  @override
  String get kindPaidForParty => 'I paid for them';

  @override
  String get kindAdvanceToParty => 'I advanced money';

  @override
  String get kindRepaymentReceived => 'Paid me back';

  @override
  String get kindPartyPaidForMe => 'They paid for me';

  @override
  String get kindRepaymentSent => 'I paid them back';

  @override
  String get kindSpentFromAdvance => 'Spent from an advance';

  @override
  String get kindPersonalExpense => 'Personal expense';

  @override
  String get kindOpeningBalance => 'Opening balance';

  @override
  String get kindLegacyEntry => 'Old record';

  @override
  String get kindVoidEntry => 'Correction';

  @override
  String memberKindPaidForParty(String owner) {
    return '$owner paid for you';
  }

  @override
  String memberKindAdvanceToParty(String owner) {
    return 'Advance from $owner';
  }

  @override
  String memberKindRepaymentReceived(String owner) {
    return 'You paid $owner back';
  }

  @override
  String memberKindPartyPaidForMe(String owner) {
    return 'You paid for $owner';
  }

  @override
  String memberKindRepaymentSent(String owner) {
    return '$owner paid you back';
  }

  @override
  String get effectPaidForParty =>
      'You paid an expense for them. They owe you this amount more.';

  @override
  String get effectAdvanceToParty =>
      'You gave them money to spend later. They owe you this amount more.';

  @override
  String get effectRepaymentReceived =>
      'They gave money back. They owe you this amount less. It can cover several expenses or leave a credit.';

  @override
  String get effectPartyPaidForMe =>
      'They paid a bill for you. They owe you this amount less. It counts as your own spending.';

  @override
  String get effectRepaymentSent =>
      'You gave money back to them. You owe them this amount less.';

  @override
  String get effectSpentFromAdvance =>
      'A purchase made with money you advanced. The balance does not change, because the advance already counted.';

  @override
  String get effectPersonalExpense =>
      'Your own spending. It does not change any tracked balance.';

  @override
  String get effectMemberSpentFromAdvance =>
      'Records a purchase made with money you got earlier. The balance does not change.';

  @override
  String get fixEntryTitle => 'Fix entry';

  @override
  String get fixEntryNote =>
      'Saving voids the old entry and saves this one. The old entry stays in history, marked as voided.';

  @override
  String get whatHappened => 'What happened';

  @override
  String get amountLabel => 'Amount';

  @override
  String get amountHelper => 'Whole number, or with cents like 12.50';

  @override
  String amountPreview(String amount) {
    return 'You entered $amount';
  }

  @override
  String get amountInvalid => 'Enter an amount above zero, like 1500 or 12.50.';

  @override
  String get dateOptional => 'Date (optional)';

  @override
  String get dateNotRecorded => 'Date not recorded';

  @override
  String get setDate => 'Set date';

  @override
  String get changeDate => 'Change';

  @override
  String get clearDate => 'Clear date';

  @override
  String get categoryOptional => 'Category (optional)';

  @override
  String get categoryHint => 'Food, Travel, Books…';

  @override
  String get noteOptional => 'Note (optional)';

  @override
  String get entryRetryNote =>
      'Retry sends the same entry. It is counted only once.';

  @override
  String historyTitle(String name) {
    return 'History · $name';
  }

  @override
  String get historyShow => 'Show';

  @override
  String get allMonths => 'All months';

  @override
  String get spendingByMonth => 'Spending by month';

  @override
  String get noSpending => 'No spending yet.';

  @override
  String get notInMonthlyTotals => 'Not in the monthly totals';

  @override
  String get entries => 'Entries';

  @override
  String entriesInMonth(String month) {
    return 'Entries in $month';
  }

  @override
  String get noDatedEntries => 'No dated entries.';

  @override
  String get everyEntryHasDate => 'Every entry has a date.';

  @override
  String get entryVoided => 'Voided';

  @override
  String get moreActions => 'More';

  @override
  String get fixThisEntry => 'Fix this entry';

  @override
  String get voidThisEntry => 'Void this entry';

  @override
  String get voidDialogTitle => 'Void this entry?';

  @override
  String get voidDialogBody =>
      'It stays in history marked as voided, and is left out of the balance and spending. You can then record the correct entry.';

  @override
  String get voidDialogCancel => 'Cancel';

  @override
  String get voidDialogConfirm => 'Void';

  @override
  String get voidDone => 'Entry voided.';

  @override
  String get removeThisEntry => 'Remove this entry';

  @override
  String get removeDialogTitle => 'Remove this entry?';

  @override
  String get removeDialogBody =>
      'It leaves the history, the balance, and spending. For 24 hours you can get it back from Recently deleted on the main screen. After that it is deleted for good.';

  @override
  String get removeDialogConfirm => 'Remove';

  @override
  String get removeDone => 'Entry removed. You can restore it for 24 hours.';

  @override
  String get undo => 'Undo';

  @override
  String get recentlyDeleted => 'Recently deleted';

  @override
  String get recentlyDeletedHint =>
      'Removed entries stay here for 24 hours. After that they are deleted for good.';

  @override
  String get noDeletedEntries => 'Nothing was removed in the last 24 hours.';

  @override
  String get restore => 'Restore';

  @override
  String get restoreDone => 'Entry restored.';

  @override
  String deletedHoursLeft(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours left',
      one: '1 hour left',
    );
    return '$_temp0';
  }

  @override
  String get deletedUnderAnHour => 'Less than 1 hour left';
}
