import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsAmounts.
  ///
  /// In en, this message translates to:
  /// **'Amounts'**
  String get settingsAmounts;

  /// No description provided for @settingsShowCents.
  ///
  /// In en, this message translates to:
  /// **'Show cents'**
  String get settingsShowCents;

  /// No description provided for @settingsShowCentsHint.
  ///
  /// In en, this message translates to:
  /// **'When off, amounts are rounded down to whole numbers'**
  String get settingsShowCentsHint;

  /// No description provided for @settingsData.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get settingsData;

  /// No description provided for @settingsTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as device'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeOcean.
  ///
  /// In en, this message translates to:
  /// **'Ocean'**
  String get themeOcean;

  /// No description provided for @themeOceanHint.
  ///
  /// In en, this message translates to:
  /// **'Light, with soft blue colors'**
  String get themeOceanHint;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @discardEntryQuestion.
  ///
  /// In en, this message translates to:
  /// **'Discard this entry?'**
  String get discardEntryQuestion;

  /// No description provided for @discardChangesQuestion.
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get discardChangesQuestion;

  /// No description provided for @discardNote.
  ///
  /// In en, this message translates to:
  /// **'What you typed will be lost.'**
  String get discardNote;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @signOutQuestion.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutQuestion;

  /// No description provided for @signOutNote.
  ///
  /// In en, this message translates to:
  /// **'Your records stay saved. Sign in again to see them.'**
  String get signOutNote;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your records'**
  String get signInSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @signInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInButton;

  /// No description provided for @signInMissingFields.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and password.'**
  String get signInMissingFields;

  /// No description provided for @signInWrongLogin.
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password.'**
  String get signInWrongLogin;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed. Try again.'**
  String get signInFailed;

  /// No description provided for @signInSessionEnded.
  ///
  /// In en, this message translates to:
  /// **'You were signed out. Please sign in again.'**
  String get signInSessionEnded;

  /// No description provided for @testLoginsTitle.
  ///
  /// In en, this message translates to:
  /// **'Local mode. Tap a test login:'**
  String get testLoginsTitle;

  /// No description provided for @testLogin.
  ///
  /// In en, this message translates to:
  /// **'{role}: {email}'**
  String testLogin(String role, String email);

  /// No description provided for @roleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get roleOwner;

  /// No description provided for @roleNoAccess.
  ///
  /// In en, this message translates to:
  /// **'Not the owner'**
  String get roleNoAccess;

  /// No description provided for @noAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'No access'**
  String get noAccessTitle;

  /// No description provided for @noAccessBody.
  ///
  /// In en, this message translates to:
  /// **'You are signed in as {email}. Only the owner of this app can see its records.'**
  String noAccessBody(String email);

  /// No description provided for @problemForbidden.
  ///
  /// In en, this message translates to:
  /// **'You do not have access to do this.'**
  String get problemForbidden;

  /// No description provided for @problemInvalidInput.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept this. Check the values and try again.'**
  String get problemInvalidInput;

  /// No description provided for @problemNoReply.
  ///
  /// In en, this message translates to:
  /// **'No reply from the server. Check the connection and try again.'**
  String get problemNoReply;

  /// No description provided for @problemUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get problemUnexpected;

  /// No description provided for @problemStorageFull.
  ///
  /// In en, this message translates to:
  /// **'This device could not save the change. Its storage for this app may be full.'**
  String get problemStorageFull;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'No one in your book yet'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'MyExpenses keeps a running balance with each person you lend to or borrow from.'**
  String get welcomeBody;

  /// No description provided for @welcomeStep1.
  ///
  /// In en, this message translates to:
  /// **'Add a person'**
  String get welcomeStep1;

  /// No description provided for @welcomeStep2.
  ///
  /// In en, this message translates to:
  /// **'Record what you send them and what they send you'**
  String get welcomeStep2;

  /// No description provided for @welcomeStep3.
  ///
  /// In en, this message translates to:
  /// **'When they pay you back, Settle records it in one tap'**
  String get welcomeStep3;

  /// No description provided for @welcomeAction.
  ///
  /// In en, this message translates to:
  /// **'Add your first person'**
  String get welcomeAction;

  /// No description provided for @noEntries.
  ///
  /// In en, this message translates to:
  /// **'No entries yet.'**
  String get noEntries;

  /// No description provided for @addPerson.
  ///
  /// In en, this message translates to:
  /// **'Add person'**
  String get addPerson;

  /// No description provided for @addPersonHint.
  ///
  /// In en, this message translates to:
  /// **'Someone you send money to or get money from, such as Mom'**
  String get addPersonHint;

  /// No description provided for @personNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get personNameLabel;

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get nameRequired;

  /// No description provided for @rangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get rangeTitle;

  /// No description provided for @rangeTapLastDay.
  ///
  /// In en, this message translates to:
  /// **'Now tap the last day'**
  String get rangeTapLastDay;

  /// No description provided for @rangeChooseMonth.
  ///
  /// In en, this message translates to:
  /// **'Choose the month'**
  String get rangeChooseMonth;

  /// No description provided for @rangeChooseYear.
  ///
  /// In en, this message translates to:
  /// **'Choose the year'**
  String get rangeChooseYear;

  /// No description provided for @addPersonRetryNote.
  ///
  /// In en, this message translates to:
  /// **'Retry sends the same request. The person is added only once.'**
  String get addPersonRetryNote;

  /// No description provided for @testToolsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Local test tools'**
  String get testToolsTooltip;

  /// No description provided for @testToolLoseReply.
  ///
  /// In en, this message translates to:
  /// **'Test: lose the next reply'**
  String get testToolLoseReply;

  /// No description provided for @testToolReset.
  ///
  /// In en, this message translates to:
  /// **'Test: reset sample data'**
  String get testToolReset;

  /// No description provided for @testLoseReplyDone.
  ///
  /// In en, this message translates to:
  /// **'The next save is stored, but the app gets no reply. Then use Retry.'**
  String get testLoseReplyDone;

  /// No description provided for @testResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset sample data?'**
  String get testResetTitle;

  /// No description provided for @testResetBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes every local person, entry, and category on this device and puts the sample data back.'**
  String get testResetBody;

  /// No description provided for @testResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get testResetConfirm;

  /// No description provided for @testResetDone.
  ///
  /// In en, this message translates to:
  /// **'Sample data restored.'**
  String get testResetDone;

  /// No description provided for @testToolEmpty.
  ///
  /// In en, this message translates to:
  /// **'Start empty: delete all data'**
  String get testToolEmpty;

  /// No description provided for @testEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Start with no data?'**
  String get testEmptyTitle;

  /// No description provided for @testEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes every person, entry, and category on this device, and empties Recently deleted. Nothing is put back. Your settings stay.'**
  String get testEmptyBody;

  /// No description provided for @testEmptyConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get testEmptyConfirm;

  /// No description provided for @testEmptyDone.
  ///
  /// In en, this message translates to:
  /// **'All data deleted. Add a person to start.'**
  String get testEmptyDone;

  /// No description provided for @settle.
  ///
  /// In en, this message translates to:
  /// **'Settle'**
  String get settle;

  /// No description provided for @settleTooltip.
  ///
  /// In en, this message translates to:
  /// **'Record the payment that makes the balance 0'**
  String get settleTooltip;

  /// No description provided for @settleDoneTheyPaid.
  ///
  /// In en, this message translates to:
  /// **'Recorded: {name} sent you {amount}. Settled.'**
  String settleDoneTheyPaid(String name, String amount);

  /// No description provided for @settleDoneYouPaid.
  ///
  /// In en, this message translates to:
  /// **'Recorded: you sent {name} {amount}. Settled.'**
  String settleDoneYouPaid(String name, String amount);

  /// No description provided for @settleUndone.
  ///
  /// In en, this message translates to:
  /// **'Settle undone.'**
  String get settleUndone;

  /// No description provided for @settleTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This balance is too large to settle in one entry. The largest entry is {amount}. Record the payment in parts.'**
  String settleTooLarge(String amount);

  /// Small mark on an entry recorded with the Settle button.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get settledTag;

  /// No description provided for @settledTagTooltip.
  ///
  /// In en, this message translates to:
  /// **'Recorded with Settle'**
  String get settledTagTooltip;

  /// No description provided for @balanceSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get balanceSettled;

  /// No description provided for @balanceTheyOweYou.
  ///
  /// In en, this message translates to:
  /// **'{name} owes you {amount}'**
  String balanceTheyOweYou(String name, String amount);

  /// No description provided for @balanceYouOweThem.
  ///
  /// In en, this message translates to:
  /// **'You owe {name} {amount}'**
  String balanceYouOweThem(String name, String amount);

  /// No description provided for @kindSentChoice.
  ///
  /// In en, this message translates to:
  /// **'I sent {name}'**
  String kindSentChoice(String name);

  /// No description provided for @kindReceivedChoice.
  ///
  /// In en, this message translates to:
  /// **'{name} sent me'**
  String kindReceivedChoice(String name);

  /// No description provided for @entrySentTitle.
  ///
  /// In en, this message translates to:
  /// **'You sent {name}'**
  String entrySentTitle(String name);

  /// No description provided for @entryReceivedTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} sent you'**
  String entryReceivedTitle(String name);

  /// No description provided for @effectSent.
  ///
  /// In en, this message translates to:
  /// **'This adds to what {name} owes you, or lowers what you owe {name}.'**
  String effectSent(String name);

  /// No description provided for @effectReceived.
  ///
  /// In en, this message translates to:
  /// **'This lowers what {name} owes you, or adds to what you owe {name}.'**
  String effectReceived(String name);

  /// No description provided for @newEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'New entry'**
  String get newEntryTitle;

  /// No description provided for @editEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get editEntryTitle;

  /// No description provided for @amountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountLabel;

  /// No description provided for @amountHelper.
  ///
  /// In en, this message translates to:
  /// **'Like 50000, 12.50, 50k or 1.5jt'**
  String get amountHelper;

  /// No description provided for @addThreeZeros.
  ///
  /// In en, this message translates to:
  /// **'Add three zeros'**
  String get addThreeZeros;

  /// No description provided for @amountPreview.
  ///
  /// In en, this message translates to:
  /// **'You entered {amount}'**
  String amountPreview(String amount);

  /// No description provided for @amountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero, like 1500 or 12.50.'**
  String get amountInvalid;

  /// No description provided for @dateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get dateLabel;

  /// No description provided for @dateToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dateToday;

  /// No description provided for @dateYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dateYesterday;

  /// No description provided for @dateOther.
  ///
  /// In en, this message translates to:
  /// **'Other date'**
  String get dateOther;

  /// No description provided for @dateNone.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get dateNone;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @dateNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Date not recorded'**
  String get dateNotRecorded;

  /// No description provided for @noteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get noteOptional;

  /// No description provided for @entryRetryNote.
  ///
  /// In en, this message translates to:
  /// **'Retry sends the same entry. It is counted only once.'**
  String get entryRetryNote;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// No description provided for @noCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get noCategory;

  /// No description provided for @deletedCategory.
  ///
  /// In en, this message translates to:
  /// **'Deleted category'**
  String get deletedCategory;

  /// No description provided for @newCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get newCategory;

  /// No description provided for @newCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Such as Groceries, Bills, or Pay back'**
  String get newCategoryHint;

  /// No description provided for @categoryNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get categoryNameLabel;

  /// No description provided for @categoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesTitle;

  /// No description provided for @categoriesHint.
  ///
  /// In en, this message translates to:
  /// **'One list for every person. The most recently used one is first.'**
  String get categoriesHint;

  /// No description provided for @noCategories.
  ///
  /// In en, this message translates to:
  /// **'No categories yet. Use New category to add one.'**
  String get noCategories;

  /// No description provided for @deleteCategoryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete category'**
  String get deleteCategoryTooltip;

  /// No description provided for @deleteCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteCategoryTitle(String name);

  /// No description provided for @deleteCategoryBody.
  ///
  /// In en, this message translates to:
  /// **'Entries with this category will show Deleted category. If you add the same name again, they show it again.'**
  String get deleteCategoryBody;

  /// No description provided for @deleteCategoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteCategoryConfirm;

  /// No description provided for @categoryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Category deleted.'**
  String get categoryDeleted;

  /// No description provided for @historyShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get historyShow;

  /// No description provided for @allMonths.
  ///
  /// In en, this message translates to:
  /// **'All months'**
  String get allMonths;

  /// No description provided for @byCategory.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get byCategory;

  /// No description provided for @youSentAmount.
  ///
  /// In en, this message translates to:
  /// **'You sent {amount}'**
  String youSentAmount(String amount);

  /// No description provided for @theySentAmount.
  ///
  /// In en, this message translates to:
  /// **'{name} sent {amount}'**
  String theySentAmount(String name, String amount);

  /// No description provided for @noTotals.
  ///
  /// In en, this message translates to:
  /// **'No entries in this period.'**
  String get noTotals;

  /// No description provided for @showAllCategories.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} categories'**
  String showAllCategories(int count);

  /// No description provided for @showFewerCategories.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get showFewerCategories;

  /// No description provided for @entries.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get entries;

  /// No description provided for @entriesInMonth.
  ///
  /// In en, this message translates to:
  /// **'Entries in {month}'**
  String entriesInMonth(String month);

  /// No description provided for @noDatedEntries.
  ///
  /// In en, this message translates to:
  /// **'No dated entries.'**
  String get noDatedEntries;

  /// No description provided for @everyEntryHasDate.
  ///
  /// In en, this message translates to:
  /// **'Every entry has a date.'**
  String get everyEntryHasDate;

  /// No description provided for @sortTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sort and choose categories'**
  String get sortTooltip;

  /// No description provided for @sortNewestDate.
  ///
  /// In en, this message translates to:
  /// **'Newest date first'**
  String get sortNewestDate;

  /// No description provided for @sortOldestDate.
  ///
  /// In en, this message translates to:
  /// **'Oldest date first'**
  String get sortOldestDate;

  /// No description provided for @chooseCategories.
  ///
  /// In en, this message translates to:
  /// **'Choose categories…'**
  String get chooseCategories;

  /// No description provided for @chooseCategoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose categories'**
  String get chooseCategoriesTitle;

  /// No description provided for @noFilterOn.
  ///
  /// In en, this message translates to:
  /// **'No filter is on. Every entry shows. Tap a category to filter.'**
  String get noFilterOn;

  /// No description provided for @noEntriesInCategories.
  ///
  /// In en, this message translates to:
  /// **'No entries in the chosen categories.'**
  String get noEntriesInCategories;

  /// No description provided for @reorderTip.
  ///
  /// In en, this message translates to:
  /// **'Hold an entry to move it within its day'**
  String get reorderTip;

  /// No description provided for @backToTop.
  ///
  /// In en, this message translates to:
  /// **'Back to top'**
  String get backToTop;

  /// No description provided for @dateRange.
  ///
  /// In en, this message translates to:
  /// **'Date range…'**
  String get dateRange;

  /// No description provided for @entriesInRange.
  ///
  /// In en, this message translates to:
  /// **'Entries from {from} to {to}'**
  String entriesInRange(String from, String to);

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreActions;

  /// No description provided for @editThisEntry.
  ///
  /// In en, this message translates to:
  /// **'Edit this entry'**
  String get editThisEntry;

  /// No description provided for @removeThisEntry.
  ///
  /// In en, this message translates to:
  /// **'Remove this entry'**
  String get removeThisEntry;

  /// No description provided for @removeDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this entry?'**
  String get removeDialogTitle;

  /// No description provided for @removeDialogBody.
  ///
  /// In en, this message translates to:
  /// **'It leaves the history and the balance. For 24 hours you can get it back from Recently deleted in Settings. After that it is deleted for good.'**
  String get removeDialogBody;

  /// No description provided for @removeDialogConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeDialogConfirm;

  /// No description provided for @removeDone.
  ///
  /// In en, this message translates to:
  /// **'Entry removed. You can restore it for 24 hours.'**
  String get removeDone;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @recentlyDeleted.
  ///
  /// In en, this message translates to:
  /// **'Recently deleted'**
  String get recentlyDeleted;

  /// No description provided for @recentlyDeletedHint.
  ///
  /// In en, this message translates to:
  /// **'Removed people and entries stay here for 24 hours. After that they are deleted for good.'**
  String get recentlyDeletedHint;

  /// No description provided for @noDeletedEntries.
  ///
  /// In en, this message translates to:
  /// **'Nothing was removed in the last 24 hours.'**
  String get noDeletedEntries;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'Entry restored.'**
  String get restoreDone;

  /// No description provided for @editSaved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved.'**
  String get editSaved;

  /// No description provided for @editUndone.
  ///
  /// In en, this message translates to:
  /// **'Change undone.'**
  String get editUndone;

  /// No description provided for @deletedHoursLeft.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour left} other{{hours} hours left}}'**
  String deletedHoursLeft(int hours);

  /// No description provided for @deletedUnderAnHour.
  ///
  /// In en, this message translates to:
  /// **'Less than 1 hour left'**
  String get deletedUnderAnHour;

  /// No description provided for @balanceOwesYouShort.
  ///
  /// In en, this message translates to:
  /// **'Owes you {amount}'**
  String balanceOwesYouShort(String amount);

  /// No description provided for @balanceYouOweShort.
  ///
  /// In en, this message translates to:
  /// **'You owe {amount}'**
  String balanceYouOweShort(String amount);

  /// No description provided for @editPersonName.
  ///
  /// In en, this message translates to:
  /// **'Edit name'**
  String get editPersonName;

  /// No description provided for @removePerson.
  ///
  /// In en, this message translates to:
  /// **'Remove person'**
  String get removePerson;

  /// No description provided for @removePersonTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String removePersonTitle(String name);

  /// No description provided for @removePersonBody.
  ///
  /// In en, this message translates to:
  /// **'{name} and all entries with {name} move to Recently deleted. You can restore them there for 24 hours.'**
  String removePersonBody(String name);

  /// No description provided for @removePersonNotSettled.
  ///
  /// In en, this message translates to:
  /// **'Not settled yet: {balance}.'**
  String removePersonNotSettled(String balance);

  /// No description provided for @removePersonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removePersonConfirm;

  /// No description provided for @personRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name} removed.'**
  String personRemoved(String name);

  /// No description provided for @personRestored.
  ///
  /// In en, this message translates to:
  /// **'{name} restored, with all entries.'**
  String personRestored(String name);

  /// No description provided for @personGone.
  ///
  /// In en, this message translates to:
  /// **'This person is not in the list any more.'**
  String get personGone;

  /// No description provided for @deletedPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get deletedPeople;

  /// No description provided for @deletedPersonEntries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No entries} =1{1 entry} other{{count} entries}}'**
  String deletedPersonEntries(int count);

  /// No description provided for @renameCategory.
  ///
  /// In en, this message translates to:
  /// **'Rename category'**
  String get renameCategory;

  /// No description provided for @renameCategoryTooltip.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get renameCategoryTooltip;

  /// No description provided for @renameCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Every entry with this category gets the new name.'**
  String get renameCategoryHint;

  /// No description provided for @categoryNameTaken.
  ///
  /// In en, this message translates to:
  /// **'There is already a category called {name}.'**
  String categoryNameTaken(String name);

  /// No description provided for @categoryRenamed.
  ///
  /// In en, this message translates to:
  /// **'Category renamed.'**
  String get categoryRenamed;

  /// No description provided for @totalsOwedToYou.
  ///
  /// In en, this message translates to:
  /// **'People owe you'**
  String get totalsOwedToYou;

  /// No description provided for @totalsYouOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe'**
  String get totalsYouOwe;

  /// No description provided for @reportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportsTitle;

  /// No description provided for @openReports.
  ///
  /// In en, this message translates to:
  /// **'Reports and charts'**
  String get openReports;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// No description provided for @searchEntries.
  ///
  /// In en, this message translates to:
  /// **'Search entries'**
  String get searchEntries;

  /// No description provided for @searchEntriesOf.
  ///
  /// In en, this message translates to:
  /// **'Search entries of {name}'**
  String searchEntriesOf(String name);

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Note, category, person or amount'**
  String get searchHint;

  /// No description provided for @searchClearText.
  ///
  /// In en, this message translates to:
  /// **'Clear text'**
  String get searchClearText;

  /// No description provided for @filterEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get filterEveryone;

  /// No description provided for @filterAnyCategory.
  ///
  /// In en, this message translates to:
  /// **'Any category'**
  String get filterAnyCategory;

  /// No description provided for @filterBothWays.
  ///
  /// In en, this message translates to:
  /// **'Sent and received'**
  String get filterBothWays;

  /// No description provided for @filterSentOnly.
  ///
  /// In en, this message translates to:
  /// **'You sent'**
  String get filterSentOnly;

  /// No description provided for @filterReceivedOnly.
  ///
  /// In en, this message translates to:
  /// **'You received'**
  String get filterReceivedOnly;

  /// No description provided for @filterAnyDate.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get filterAnyDate;

  /// No description provided for @filterClearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear dates'**
  String get filterClearDate;

  /// No description provided for @filterClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get filterClearAll;

  /// No description provided for @filterKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get filterKindLabel;

  /// No description provided for @filterDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get filterDateLabel;

  /// No description provided for @searchCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No entries} =1{1 entry} other{{count} entries}}'**
  String searchCount(int count);

  /// No description provided for @receivedAmount.
  ///
  /// In en, this message translates to:
  /// **'You received {amount}'**
  String receivedAmount(String amount);

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No entries match.'**
  String get searchNoResults;

  /// No description provided for @personLabel.
  ///
  /// In en, this message translates to:
  /// **'Person'**
  String get personLabel;

  /// No description provided for @personRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a person.'**
  String get personRequired;

  /// No description provided for @newPerson.
  ///
  /// In en, this message translates to:
  /// **'New person'**
  String get newPerson;

  /// No description provided for @kindSentGeneric.
  ///
  /// In en, this message translates to:
  /// **'I sent'**
  String get kindSentGeneric;

  /// No description provided for @kindReceivedGeneric.
  ///
  /// In en, this message translates to:
  /// **'They sent me'**
  String get kindReceivedGeneric;

  /// No description provided for @choosePersonFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose who this entry is with'**
  String get choosePersonFirst;

  /// No description provided for @entrySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved: {title}, {amount}.'**
  String entrySaved(String title, String amount);

  /// No description provided for @periodLastSixMonths.
  ///
  /// In en, this message translates to:
  /// **'Last 6 months'**
  String get periodLastSixMonths;

  /// No description provided for @periodLastTwelveMonths.
  ///
  /// In en, this message translates to:
  /// **'Last 12 months'**
  String get periodLastTwelveMonths;

  /// No description provided for @periodThisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get periodThisYear;

  /// No description provided for @periodLastYear.
  ///
  /// In en, this message translates to:
  /// **'Last year'**
  String get periodLastYear;

  /// No description provided for @periodAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get periodAllTime;

  /// No description provided for @reportUndatedLeftOut.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry with no date is not counted.} other{{count} entries with no date are not counted.}}'**
  String reportUndatedLeftOut(int count);

  /// No description provided for @reportUndatedNotCharted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry with no date is in the totals, but not in the month and balance charts.} other{{count} entries with no date are in the totals, but not in the month and balance charts.}}'**
  String reportUndatedNotCharted(int count);

  /// No description provided for @chartByMonth.
  ///
  /// In en, this message translates to:
  /// **'Sent and received by month'**
  String get chartByMonth;

  /// No description provided for @chartByPerson.
  ///
  /// In en, this message translates to:
  /// **'By person'**
  String get chartByPerson;

  /// No description provided for @chartBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance over time'**
  String get chartBalance;

  /// No description provided for @chartNetBalance.
  ///
  /// In en, this message translates to:
  /// **'Net balance over time'**
  String get chartNetBalance;

  /// No description provided for @chartNetBalanceHint.
  ///
  /// In en, this message translates to:
  /// **'What people owe you minus what you owe'**
  String get chartNetBalanceHint;

  /// No description provided for @chartNoData.
  ///
  /// In en, this message translates to:
  /// **'No entries in this period.'**
  String get chartNoData;

  /// No description provided for @chartTapBars.
  ///
  /// In en, this message translates to:
  /// **'Tap a month to see its amounts'**
  String get chartTapBars;

  /// No description provided for @chartTapLine.
  ///
  /// In en, this message translates to:
  /// **'Tap the chart to see the balance on a day'**
  String get chartTapLine;

  /// No description provided for @netOwedToYou.
  ///
  /// In en, this message translates to:
  /// **'Net: owed to you {amount}'**
  String netOwedToYou(String amount);

  /// No description provided for @netYouOwe.
  ///
  /// In en, this message translates to:
  /// **'Net: you owe {amount}'**
  String netYouOwe(String amount);

  /// No description provided for @netSettled.
  ///
  /// In en, this message translates to:
  /// **'Net: settled'**
  String get netSettled;

  /// No description provided for @googleSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Google Sheet'**
  String get googleSheetTitle;

  /// No description provided for @googleSheetIntro.
  ///
  /// In en, this message translates to:
  /// **'The app copies every change to your own Google Sheet, and can load your data from it on a new device. The Sheet is a copy: the next sync writes over changes you make there, unless you use Restore from Sheet first. Anyone with the link and the key can read and change your data, so keep both private.'**
  String get googleSheetIntro;

  /// No description provided for @googleSheetLinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Apps Script link'**
  String get googleSheetLinkLabel;

  /// No description provided for @googleSheetLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Like https://script.google.com/macros/s/…/exec'**
  String get googleSheetLinkHint;

  /// No description provided for @googleSheetLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'The link must start with https://script.google.com/ and end with /exec.'**
  String get googleSheetLinkInvalid;

  /// No description provided for @googleSheetKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'Secret key'**
  String get googleSheetKeyLabel;

  /// No description provided for @googleSheetKeyRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the secret key.'**
  String get googleSheetKeyRequired;

  /// No description provided for @googleSheetSaveLink.
  ///
  /// In en, this message translates to:
  /// **'Save link'**
  String get googleSheetSaveLink;

  /// No description provided for @googleSheetRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove link'**
  String get googleSheetRemove;

  /// No description provided for @googleSheetRemoved.
  ///
  /// In en, this message translates to:
  /// **'Link removed.'**
  String get googleSheetRemoved;

  /// No description provided for @googleSheetStatusNone.
  ///
  /// In en, this message translates to:
  /// **'No link saved.'**
  String get googleSheetStatusNone;

  /// No description provided for @googleSheetStatusSaved.
  ///
  /// In en, this message translates to:
  /// **'Link saved. Not connected yet.'**
  String get googleSheetStatusSaved;

  /// No description provided for @googleSheetSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get googleSheetSyncNow;

  /// No description provided for @googleSheetRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from Sheet'**
  String get googleSheetRestore;

  /// No description provided for @syncStatusRunning.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncStatusRunning;

  /// No description provided for @syncStatusDone.
  ///
  /// In en, this message translates to:
  /// **'All changes are in the Sheet. Last checked: {time}.'**
  String syncStatusDone(String time);

  /// No description provided for @syncStatusWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change is waiting to be sent.} other{{count} changes are waiting to be sent.}}'**
  String syncStatusWaiting(int count);

  /// No description provided for @syncStatusConflict.
  ///
  /// In en, this message translates to:
  /// **'The Sheet was changed on another device. Tap Sync now to choose which data to keep.'**
  String get syncStatusConflict;

  /// No description provided for @syncProblemNoReply.
  ///
  /// In en, this message translates to:
  /// **'No answer from the Sheet. Check your internet connection, and that the script\'s access is set to Anyone.'**
  String get syncProblemNoReply;

  /// No description provided for @syncProblemBadKey.
  ///
  /// In en, this message translates to:
  /// **'The secret key does not match the key in the script. Correct it and save the link again.'**
  String get syncProblemBadKey;

  /// No description provided for @syncProblemBusy.
  ///
  /// In en, this message translates to:
  /// **'Another sync is running. Try again in a moment.'**
  String get syncProblemBusy;

  /// No description provided for @syncProblemSetup.
  ///
  /// In en, this message translates to:
  /// **'This link does not lead to a finished MyExpenses script. Do the script\'s setup steps again.'**
  String get syncProblemSetup;

  /// No description provided for @syncProblemIncomplete.
  ///
  /// In en, this message translates to:
  /// **'The last save to the Sheet stopped halfway. Sync from the device that has your data first.'**
  String get syncProblemIncomplete;

  /// No description provided for @syncProblemEmptySheet.
  ///
  /// In en, this message translates to:
  /// **'The Sheet is empty, so there is nothing to restore.'**
  String get syncProblemEmptySheet;

  /// No description provided for @syncProblemOldScript.
  ///
  /// In en, this message translates to:
  /// **'The script in your Sheet is older than this app. Paste the new Code.gs and deploy a new version.'**
  String get syncProblemOldScript;

  /// No description provided for @syncProblemNewerData.
  ///
  /// In en, this message translates to:
  /// **'The Sheet was written by a newer version of this app. Update this app first.'**
  String get syncProblemNewerData;

  /// No description provided for @syncProblemBadValue.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed. The value in tab {tab}, row {row}, column {column} is not valid.'**
  String syncProblemBadValue(String tab, int row, String column);

  /// No description provided for @syncProblemUnexpected.
  ///
  /// In en, this message translates to:
  /// **'The sync did not work. Try again.'**
  String get syncProblemUnexpected;

  /// No description provided for @syncCounts.
  ///
  /// In en, this message translates to:
  /// **'{people, plural, =1{1 person} other{{people} people}} and {entries, plural, =1{1 entry} other{{entries} entries}}'**
  String syncCounts(int people, int entries);

  /// No description provided for @syncCopyTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy this device\'s data to the Sheet?'**
  String get syncCopyTitle;

  /// No description provided for @syncCopyBody.
  ///
  /// In en, this message translates to:
  /// **'The Sheet is empty. This device has {counts}. After this, every change is copied by itself.'**
  String syncCopyBody(String counts);

  /// No description provided for @syncCopyConfirm.
  ///
  /// In en, this message translates to:
  /// **'Copy to Sheet'**
  String get syncCopyConfirm;

  /// No description provided for @syncChooseTitle.
  ///
  /// In en, this message translates to:
  /// **'Which data do you want to keep?'**
  String get syncChooseTitle;

  /// No description provided for @syncChooseBody.
  ///
  /// In en, this message translates to:
  /// **'The Sheet has {sheet}. This device has {device}. They are not merged: the data you do not keep is replaced.'**
  String syncChooseBody(String sheet, String device);

  /// No description provided for @syncChooseLoad.
  ///
  /// In en, this message translates to:
  /// **'Load from Sheet'**
  String get syncChooseLoad;

  /// No description provided for @syncChooseReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace the Sheet'**
  String get syncChooseReplace;

  /// No description provided for @syncChooseLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get syncChooseLater;

  /// No description provided for @syncReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace the Sheet?'**
  String get syncReplaceTitle;

  /// No description provided for @syncReplaceBody.
  ///
  /// In en, this message translates to:
  /// **'The Sheet\'s {sheet} are replaced by {device} from this device.'**
  String syncReplaceBody(String sheet, String device);

  /// No description provided for @syncRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore from Sheet?'**
  String get syncRestoreTitle;

  /// No description provided for @syncRestoreBody.
  ///
  /// In en, this message translates to:
  /// **'All data on this device ({device}) is replaced with the data from the Sheet.'**
  String syncRestoreBody(String device);

  /// No description provided for @syncRestoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get syncRestoreConfirm;

  /// No description provided for @syncRestored.
  ///
  /// In en, this message translates to:
  /// **'Loaded from the Sheet: {counts}.'**
  String syncRestored(String counts);

  /// No description provided for @syncDone.
  ///
  /// In en, this message translates to:
  /// **'All changes are in the Sheet.'**
  String get syncDone;

  /// No description provided for @chartScaleTop.
  ///
  /// In en, this message translates to:
  /// **'Top: {amount}'**
  String chartScaleTop(String amount);

  /// No description provided for @showSecretKey.
  ///
  /// In en, this message translates to:
  /// **'Show key'**
  String get showSecretKey;

  /// No description provided for @hideSecretKey.
  ///
  /// In en, this message translates to:
  /// **'Hide key'**
  String get hideSecretKey;

  /// No description provided for @personNameTaken.
  ///
  /// In en, this message translates to:
  /// **'There is already a person called {name}.'**
  String personNameTaken(String name);

  /// No description provided for @personRestoreNameTaken.
  ///
  /// In en, this message translates to:
  /// **'There is already a person called {name}. Rename or remove that person first.'**
  String personRestoreNameTaken(String name);

  /// No description provided for @amountTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The largest amount is {amount}.'**
  String amountTooLarge(String amount);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
