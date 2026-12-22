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
      'When off, amounts are rounded down to whole numbers';

  @override
  String get settingsData => 'Your data';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get themeSystem => 'Same as device';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeOcean => 'Ocean';

  @override
  String get themeOceanHint => 'Light, with soft blue colors';

  @override
  String get close => 'Close';

  @override
  String get done => 'Done';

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
  String get discardEntryQuestion => 'Discard this entry?';

  @override
  String get discardChangesQuestion => 'Discard your changes?';

  @override
  String get discardNote => 'What you typed will be lost.';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get add => 'Add';

  @override
  String get signOut => 'Sign out';

  @override
  String get settingsAccount => 'Account';

  @override
  String get signOutQuestion => 'Sign out?';

  @override
  String get signOutNote =>
      'Your records stay saved. Sign in again to see them.';

  @override
  String get signInSubtitle => 'Sign in to see your records';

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
  String get signInSessionEnded => 'You were signed out. Please sign in again.';

  @override
  String get testLoginsTitle => 'Local mode. Tap a test login:';

  @override
  String testLogin(String role, String email) {
    return '$role: $email';
  }

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleNoAccess => 'Not the owner';

  @override
  String get noAccessTitle => 'No access';

  @override
  String noAccessBody(String email) {
    return 'You are signed in as $email. Only the owner of this app can see its records.';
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
  String get problemStorageFull =>
      'This device could not save the change. Its storage for this app may be full.';

  @override
  String get welcomeTitle => 'No one in your book yet';

  @override
  String get welcomeBody =>
      'MyExpenses keeps a running balance with each person you lend to or borrow from.';

  @override
  String get welcomeStep1 => 'Add a person';

  @override
  String get welcomeStep2 => 'Record what you send them and what they send you';

  @override
  String get welcomeStep3 =>
      'When they pay you back, Settle records it in one tap';

  @override
  String get welcomeAction => 'Add your first person';

  @override
  String get noEntries => 'No entries yet.';

  @override
  String get addPerson => 'Add person';

  @override
  String get addPersonHint =>
      'Someone you send money to or get money from, such as Mom';

  @override
  String get personNameLabel => 'Name';

  @override
  String get nameRequired => 'Enter a name.';

  @override
  String get rangeTitle => 'Choose dates';

  @override
  String get rangeTapLastDay => 'Now tap the last day';

  @override
  String get rangeChooseMonth => 'Choose the month';

  @override
  String get rangeChooseYear => 'Choose the year';

  @override
  String get addPersonRetryNote =>
      'Retry sends the same request. The person is added only once.';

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
      'This deletes every local person, entry, and category on this device and puts the sample data back.';

  @override
  String get testResetConfirm => 'Reset';

  @override
  String get testResetDone => 'Sample data restored.';

  @override
  String get testToolEmpty => 'Start empty: delete all data';

  @override
  String get testEmptyTitle => 'Start with no data?';

  @override
  String get testEmptyBody =>
      'This deletes every person, entry, and category on this device, and empties Recently deleted. Nothing is put back. Your settings stay.';

  @override
  String get testEmptyConfirm => 'Delete all';

  @override
  String get testEmptyDone => 'All data deleted. Add a person to start.';

  @override
  String get settle => 'Settle';

  @override
  String get settleTooltip => 'Record the payment that makes the balance 0';

  @override
  String settleDoneTheyPaid(String name, String amount) {
    return 'Recorded: $name sent you $amount. Settled.';
  }

  @override
  String settleDoneYouPaid(String name, String amount) {
    return 'Recorded: you sent $name $amount. Settled.';
  }

  @override
  String get settleUndone => 'Settle undone.';

  @override
  String settleTooLarge(String amount) {
    return 'This balance is too large to settle in one entry. The largest entry is $amount. Record the payment in parts.';
  }

  @override
  String get settledTag => 'Settled';

  @override
  String get settledTagTooltip => 'Recorded with Settle';

  @override
  String get balanceSettled => 'Settled';

  @override
  String balanceTheyOweYou(String name, String amount) {
    return '$name owes you $amount';
  }

  @override
  String balanceYouOweThem(String name, String amount) {
    return 'You owe $name $amount';
  }

  @override
  String kindSentChoice(String name) {
    return 'I sent $name';
  }

  @override
  String kindReceivedChoice(String name) {
    return '$name sent me';
  }

  @override
  String entrySentTitle(String name) {
    return 'You sent $name';
  }

  @override
  String entryReceivedTitle(String name) {
    return '$name sent you';
  }

  @override
  String effectSent(String name) {
    return 'This adds to what $name owes you, or lowers what you owe $name.';
  }

  @override
  String effectReceived(String name) {
    return 'This lowers what $name owes you, or adds to what you owe $name.';
  }

  @override
  String get newEntryTitle => 'New entry';

  @override
  String get editEntryTitle => 'Edit entry';

  @override
  String get amountLabel => 'Amount';

  @override
  String get amountHelper => 'Like 50000, 12.50, 50k or 1.5jt';

  @override
  String get addThreeZeros => 'Add three zeros';

  @override
  String amountPreview(String amount) {
    return 'You entered $amount';
  }

  @override
  String get amountInvalid => 'Enter an amount above zero, like 1500 or 12.50.';

  @override
  String get dateLabel => 'Date';

  @override
  String get dateToday => 'Today';

  @override
  String get dateYesterday => 'Yesterday';

  @override
  String get dateOther => 'Other date';

  @override
  String get dateNone => 'No date';

  @override
  String get ok => 'OK';

  @override
  String get dateNotRecorded => 'Date not recorded';

  @override
  String get noteOptional => 'Note (optional)';

  @override
  String get entryRetryNote =>
      'Retry sends the same entry. It is counted only once.';

  @override
  String get categoryLabel => 'Category';

  @override
  String get noCategory => 'No category';

  @override
  String get deletedCategory => 'Deleted category';

  @override
  String get newCategory => 'New category';

  @override
  String get newCategoryHint => 'Such as Groceries, Bills, or Pay back';

  @override
  String get categoryNameLabel => 'Name';

  @override
  String get categoriesTitle => 'Categories';

  @override
  String get categoriesHint =>
      'One list for every person. The most recently used one is first.';

  @override
  String get noCategories => 'No categories yet. Use New category to add one.';

  @override
  String get deleteCategoryTooltip => 'Delete category';

  @override
  String deleteCategoryTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get deleteCategoryBody =>
      'Entries with this category will show Deleted category. If you add the same name again, they show it again.';

  @override
  String get deleteCategoryConfirm => 'Delete';

  @override
  String get categoryDeleted => 'Category deleted.';

  @override
  String get historyShow => 'Show';

  @override
  String get allMonths => 'All months';

  @override
  String get byCategory => 'By category';

  @override
  String youSentAmount(String amount) {
    return 'You sent $amount';
  }

  @override
  String theySentAmount(String name, String amount) {
    return '$name sent $amount';
  }

  @override
  String get noTotals => 'No entries in this period.';

  @override
  String showAllCategories(int count) {
    return 'Show all $count categories';
  }

  @override
  String get showFewerCategories => 'Show fewer';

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
  String get sortTooltip => 'Sort and choose categories';

  @override
  String get sortNewestDate => 'Newest date first';

  @override
  String get sortOldestDate => 'Oldest date first';

  @override
  String get chooseCategories => 'Choose categories…';

  @override
  String get chooseCategoriesTitle => 'Choose categories';

  @override
  String get noFilterOn =>
      'No filter is on. Every entry shows. Tap a category to filter.';

  @override
  String get noEntriesInCategories => 'No entries in the chosen categories.';

  @override
  String get reorderTip => 'Hold an entry to move it within its day';

  @override
  String get backToTop => 'Back to top';

  @override
  String get dateRange => 'Date range…';

  @override
  String entriesInRange(String from, String to) {
    return 'Entries from $from to $to';
  }

  @override
  String get moreActions => 'More';

  @override
  String get editThisEntry => 'Edit this entry';

  @override
  String get removeThisEntry => 'Remove this entry';

  @override
  String get removeDialogTitle => 'Remove this entry?';

  @override
  String get removeDialogBody =>
      'It leaves the history and the balance. For 24 hours you can get it back from Recently deleted in Settings. After that it is deleted for good.';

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
      'Removed people and entries stay here for 24 hours. After that they are deleted for good.';

  @override
  String get noDeletedEntries => 'Nothing was removed in the last 24 hours.';

  @override
  String get restore => 'Restore';

  @override
  String get restoreDone => 'Entry restored.';

  @override
  String get editSaved => 'Changes saved.';

  @override
  String get editUndone => 'Change undone.';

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

  @override
  String balanceOwesYouShort(String amount) {
    return 'Owes you $amount';
  }

  @override
  String balanceYouOweShort(String amount) {
    return 'You owe $amount';
  }

  @override
  String get editPersonName => 'Edit name';

  @override
  String get removePerson => 'Remove person';

  @override
  String removePersonTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String removePersonBody(String name) {
    return '$name and all entries with $name move to Recently deleted. You can restore them there for 24 hours.';
  }

  @override
  String removePersonNotSettled(String balance) {
    return 'Not settled yet: $balance.';
  }

  @override
  String get removePersonConfirm => 'Remove';

  @override
  String personRemoved(String name) {
    return '$name removed.';
  }

  @override
  String personRestored(String name) {
    return '$name restored, with all entries.';
  }

  @override
  String get personGone => 'This person is not in the list any more.';

  @override
  String get deletedPeople => 'People';

  @override
  String deletedPersonEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
      zero: 'No entries',
    );
    return '$_temp0';
  }

  @override
  String get renameCategory => 'Rename category';

  @override
  String get renameCategoryTooltip => 'Rename';

  @override
  String get renameCategoryHint =>
      'Every entry with this category gets the new name.';

  @override
  String categoryNameTaken(String name) {
    return 'There is already a category called $name.';
  }

  @override
  String get categoryRenamed => 'Category renamed.';

  @override
  String get totalsOwedToYou => 'People owe you';

  @override
  String get totalsYouOwe => 'You owe';

  @override
  String get reportsTitle => 'Reports';

  @override
  String get openReports => 'Reports and charts';

  @override
  String get searchTitle => 'Search';

  @override
  String get searchEntries => 'Search entries';

  @override
  String searchEntriesOf(String name) {
    return 'Search entries of $name';
  }

  @override
  String get searchHint => 'Note, category, person or amount';

  @override
  String get searchClearText => 'Clear text';

  @override
  String get filterEveryone => 'Everyone';

  @override
  String get filterAnyCategory => 'Any category';

  @override
  String get filterBothWays => 'Sent and received';

  @override
  String get filterSentOnly => 'You sent';

  @override
  String get filterReceivedOnly => 'You received';

  @override
  String get filterAnyDate => 'Any date';

  @override
  String get filterClearDate => 'Clear dates';

  @override
  String get filterClearAll => 'Clear filters';

  @override
  String get filterKindLabel => 'Direction';

  @override
  String get filterDateLabel => 'Dates';

  @override
  String searchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries',
      one: '1 entry',
      zero: 'No entries',
    );
    return '$_temp0';
  }

  @override
  String receivedAmount(String amount) {
    return 'You received $amount';
  }

  @override
  String get searchNoResults => 'No entries match.';

  @override
  String get personLabel => 'Person';

  @override
  String get personRequired => 'Choose a person.';

  @override
  String get newPerson => 'New person';

  @override
  String get kindSentGeneric => 'I sent';

  @override
  String get kindReceivedGeneric => 'They sent me';

  @override
  String get choosePersonFirst => 'Choose who this entry is with';

  @override
  String entrySaved(String title, String amount) {
    return 'Saved: $title, $amount.';
  }

  @override
  String get periodLastSixMonths => 'Last 6 months';

  @override
  String get periodLastTwelveMonths => 'Last 12 months';

  @override
  String get periodThisYear => 'This year';

  @override
  String get periodLastYear => 'Last year';

  @override
  String get periodAllTime => 'All time';

  @override
  String reportUndatedLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries with no date are not counted.',
      one: '1 entry with no date is not counted.',
    );
    return '$_temp0';
  }

  @override
  String reportUndatedNotCharted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count entries with no date are in the totals, but not in the month and balance charts.',
      one: '1 entry with no date is in the totals, but not in the month and balance charts.',
    );
    return '$_temp0';
  }

  @override
  String get chartByMonth => 'Sent and received by month';

  @override
  String get chartByPerson => 'By person';

  @override
  String get chartBalance => 'Balance over time';

  @override
  String get chartNetBalance => 'Net balance over time';

  @override
  String get chartNetBalanceHint => 'What people owe you minus what you owe';

  @override
  String get chartNoData => 'No entries in this period.';

  @override
  String get chartTapBars => 'Tap a month to see its amounts';

  @override
  String get chartTapLine => 'Tap the chart to see the balance on a day';

  @override
  String netOwedToYou(String amount) {
    return 'Net: owed to you $amount';
  }

  @override
  String netYouOwe(String amount) {
    return 'Net: you owe $amount';
  }

  @override
  String get netSettled => 'Net: settled';

  @override
  String get googleSheetTitle => 'Google Sheet';

  @override
  String get googleSheetIntro =>
      'The app copies every change to your own Google Sheet, and can load your data from it on a new device. The Sheet is a copy: the next sync writes over changes you make there, unless you use Restore from Sheet first. Anyone with the link and the key can read and change your data, so keep both private.';

  @override
  String get googleSheetLinkLabel => 'Apps Script link';

  @override
  String get googleSheetLinkHint =>
      'Like https://script.google.com/macros/s/…/exec';

  @override
  String get googleSheetLinkInvalid =>
      'The link must start with https://script.google.com/ and end with /exec.';

  @override
  String get googleSheetKeyLabel => 'Secret key';

  @override
  String get googleSheetKeyRequired => 'Enter the secret key.';

  @override
  String get googleSheetSaveLink => 'Save link';

  @override
  String get googleSheetRemove => 'Remove link';

  @override
  String get googleSheetRemoved => 'Link removed.';

  @override
  String get googleSheetStatusNone => 'No link saved.';

  @override
  String get googleSheetStatusSaved => 'Link saved. Not connected yet.';

  @override
  String get googleSheetSyncNow => 'Sync now';

  @override
  String get googleSheetRestore => 'Restore from Sheet';

  @override
  String get syncStatusRunning => 'Syncing…';

  @override
  String syncStatusDone(String time) {
    return 'All changes are in the Sheet. Last checked: $time.';
  }

  @override
  String syncStatusWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes are waiting to be sent.',
      one: '1 change is waiting to be sent.',
    );
    return '$_temp0';
  }

  @override
  String get syncStatusConflict =>
      'The Sheet was changed on another device. Tap Sync now to choose which data to keep.';

  @override
  String get syncProblemNoReply =>
      'No answer from the Sheet. Check your internet connection, and that the script\'s access is set to Anyone.';

  @override
  String get syncProblemBadKey =>
      'The secret key does not match the key in the script. Correct it and save the link again.';

  @override
  String get syncProblemBusy =>
      'Another sync is running. Try again in a moment.';

  @override
  String get syncProblemSetup =>
      'This link does not lead to a finished MyExpenses script. Do the script\'s setup steps again.';

  @override
  String get syncProblemIncomplete =>
      'The last save to the Sheet stopped halfway. Sync from the device that has your data first.';

  @override
  String get syncProblemEmptySheet =>
      'The Sheet is empty, so there is nothing to restore.';

  @override
  String get syncProblemOldScript =>
      'The script in your Sheet is older than this app. Paste the new Code.gs and deploy a new version.';

  @override
  String get syncProblemNewerData =>
      'The Sheet was written by a newer version of this app. Update this app first.';

  @override
  String syncProblemBadValue(String tab, int row, String column) {
    return 'Nothing was changed. The value in tab $tab, row $row, column $column is not valid.';
  }

  @override
  String get syncProblemUnexpected => 'The sync did not work. Try again.';

  @override
  String syncCounts(int people, int entries) {
    String _temp0 = intl.Intl.pluralLogic(
      people,
      locale: localeName,
      other: '$people people',
      one: '1 person',
    );
    String _temp1 = intl.Intl.pluralLogic(
      entries,
      locale: localeName,
      other: '$entries entries',
      one: '1 entry',
    );
    return '$_temp0 and $_temp1';
  }

  @override
  String get syncCopyTitle => 'Copy this device\'s data to the Sheet?';

  @override
  String syncCopyBody(String counts) {
    return 'The Sheet is empty. This device has $counts. After this, every change is copied by itself.';
  }

  @override
  String get syncCopyConfirm => 'Copy to Sheet';

  @override
  String get syncChooseTitle => 'Which data do you want to keep?';

  @override
  String syncChooseBody(String sheet, String device) {
    return 'The Sheet has $sheet. This device has $device. They are not merged: the data you do not keep is replaced.';
  }

  @override
  String get syncChooseLoad => 'Load from Sheet';

  @override
  String get syncChooseReplace => 'Replace the Sheet';

  @override
  String get syncChooseLater => 'Not now';

  @override
  String get syncReplaceTitle => 'Replace the Sheet?';

  @override
  String syncReplaceBody(String sheet, String device) {
    return 'The Sheet\'s $sheet are replaced by $device from this device.';
  }

  @override
  String get syncRestoreTitle => 'Restore from Sheet?';

  @override
  String syncRestoreBody(String device) {
    return 'All data on this device ($device) is replaced with the data from the Sheet.';
  }

  @override
  String get syncRestoreConfirm => 'Restore';

  @override
  String syncRestored(String counts) {
    return 'Loaded from the Sheet: $counts.';
  }

  @override
  String get syncDone => 'All changes are in the Sheet.';

  @override
  String chartScaleTop(String amount) {
    return 'Top: $amount';
  }

  @override
  String get showSecretKey => 'Show key';

  @override
  String get hideSecretKey => 'Hide key';

  @override
  String personNameTaken(String name) {
    return 'There is already a person called $name.';
  }

  @override
  String personRestoreNameTaken(String name) {
    return 'There is already a person called $name. Rename or remove that person first.';
  }

  @override
  String amountTooLarge(String amount) {
    return 'The largest amount is $amount.';
  }
}
