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
  /// **'When off, amounts are rounded down to whole numbers.'**
  String get settingsShowCentsHint;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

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

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your records.'**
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

  /// No description provided for @roleMember.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get roleMember;

  /// No description provided for @roleNoAccess.
  ///
  /// In en, this message translates to:
  /// **'No access'**
  String get roleNoAccess;

  /// No description provided for @noAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'No access'**
  String get noAccessTitle;

  /// No description provided for @noAccessBody.
  ///
  /// In en, this message translates to:
  /// **'You are signed in as {email}, but this login has no access to any expense records. Ask the owner to give you access.'**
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

  /// No description provided for @greeting.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}'**
  String greeting(String name);

  /// No description provided for @personalAccountName.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get personalAccountName;

  /// No description provided for @personalSpending.
  ///
  /// In en, this message translates to:
  /// **'Personal spending'**
  String get personalSpending;

  /// No description provided for @personalSpendingHint.
  ///
  /// In en, this message translates to:
  /// **'Your expenses and bills others paid for you'**
  String get personalSpendingHint;

  /// No description provided for @trackedAccounts.
  ///
  /// In en, this message translates to:
  /// **'Tracked accounts'**
  String get trackedAccounts;

  /// No description provided for @yourAccounts.
  ///
  /// In en, this message translates to:
  /// **'Your accounts'**
  String get yourAccounts;

  /// No description provided for @noTrackedAccounts.
  ///
  /// In en, this message translates to:
  /// **'No tracked accounts yet. Use Add account to track a person or group.'**
  String get noTrackedAccounts;

  /// No description provided for @noAccounts.
  ///
  /// In en, this message translates to:
  /// **'No accounts yet.'**
  String get noAccounts;

  /// No description provided for @recentEntries.
  ///
  /// In en, this message translates to:
  /// **'Recent entries'**
  String get recentEntries;

  /// No description provided for @noEntries.
  ///
  /// In en, this message translates to:
  /// **'No entries yet.'**
  String get noEntries;

  /// No description provided for @addAccount.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get addAccount;

  /// No description provided for @addAccountHint.
  ///
  /// In en, this message translates to:
  /// **'A person or group to track, such as Travel group.'**
  String get addAccountHint;

  /// No description provided for @accountNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get accountNameLabel;

  /// No description provided for @addAccountRetryNote.
  ///
  /// In en, this message translates to:
  /// **'Retry sends the same request. The account is added only once.'**
  String get addAccountRetryNote;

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
  /// **'This deletes every local account and entry on this device and puts the sample data back.'**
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

  /// No description provided for @fullHistory.
  ///
  /// In en, this message translates to:
  /// **'Full history'**
  String get fullHistory;

  /// No description provided for @latestEntries.
  ///
  /// In en, this message translates to:
  /// **'Latest entries'**
  String get latestEntries;

  /// No description provided for @addEntry.
  ///
  /// In en, this message translates to:
  /// **'Add entry'**
  String get addEntry;

  /// No description provided for @addSpending.
  ///
  /// In en, this message translates to:
  /// **'Add spending'**
  String get addSpending;

  /// No description provided for @addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get addExpense;

  /// No description provided for @settleUp.
  ///
  /// In en, this message translates to:
  /// **'Settle up'**
  String get settleUp;

  /// No description provided for @yourSpending.
  ///
  /// In en, this message translates to:
  /// **'Your spending'**
  String get yourSpending;

  /// No description provided for @yourSpendingHint.
  ///
  /// In en, this message translates to:
  /// **'Your expenses, plus bills others paid for you.'**
  String get yourSpendingHint;

  /// No description provided for @balanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balanceTitle;

  /// No description provided for @spendingLine.
  ///
  /// In en, this message translates to:
  /// **'Spending: {amount}'**
  String spendingLine(String amount);

  /// No description provided for @balanceSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get balanceSettled;

  /// No description provided for @balanceTheyOweYou.
  ///
  /// In en, this message translates to:
  /// **'They owe you {amount}'**
  String balanceTheyOweYou(String amount);

  /// No description provided for @balanceYouOweThem.
  ///
  /// In en, this message translates to:
  /// **'You owe them {amount}'**
  String balanceYouOweThem(String amount);

  /// No description provided for @balanceYouOweOwner.
  ///
  /// In en, this message translates to:
  /// **'You owe {owner} {amount}'**
  String balanceYouOweOwner(String owner, String amount);

  /// No description provided for @balanceOwnerOwesYou.
  ///
  /// In en, this message translates to:
  /// **'{owner} owes you {amount}'**
  String balanceOwnerOwesYou(String owner, String amount);

  /// No description provided for @kindPaidForParty.
  ///
  /// In en, this message translates to:
  /// **'I paid for them'**
  String get kindPaidForParty;

  /// No description provided for @kindAdvanceToParty.
  ///
  /// In en, this message translates to:
  /// **'I advanced money'**
  String get kindAdvanceToParty;

  /// No description provided for @kindRepaymentReceived.
  ///
  /// In en, this message translates to:
  /// **'Paid me back'**
  String get kindRepaymentReceived;

  /// No description provided for @kindPartyPaidForMe.
  ///
  /// In en, this message translates to:
  /// **'They paid for me'**
  String get kindPartyPaidForMe;

  /// No description provided for @kindRepaymentSent.
  ///
  /// In en, this message translates to:
  /// **'I paid them back'**
  String get kindRepaymentSent;

  /// No description provided for @kindSpentFromAdvance.
  ///
  /// In en, this message translates to:
  /// **'Spent from an advance'**
  String get kindSpentFromAdvance;

  /// No description provided for @kindPersonalExpense.
  ///
  /// In en, this message translates to:
  /// **'Personal expense'**
  String get kindPersonalExpense;

  /// No description provided for @kindOpeningBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get kindOpeningBalance;

  /// No description provided for @kindLegacyEntry.
  ///
  /// In en, this message translates to:
  /// **'Old record'**
  String get kindLegacyEntry;

  /// No description provided for @kindVoidEntry.
  ///
  /// In en, this message translates to:
  /// **'Correction'**
  String get kindVoidEntry;

  /// No description provided for @memberKindPaidForParty.
  ///
  /// In en, this message translates to:
  /// **'{owner} paid for you'**
  String memberKindPaidForParty(String owner);

  /// No description provided for @memberKindAdvanceToParty.
  ///
  /// In en, this message translates to:
  /// **'Advance from {owner}'**
  String memberKindAdvanceToParty(String owner);

  /// No description provided for @memberKindRepaymentReceived.
  ///
  /// In en, this message translates to:
  /// **'You paid {owner} back'**
  String memberKindRepaymentReceived(String owner);

  /// No description provided for @memberKindPartyPaidForMe.
  ///
  /// In en, this message translates to:
  /// **'You paid for {owner}'**
  String memberKindPartyPaidForMe(String owner);

  /// No description provided for @memberKindRepaymentSent.
  ///
  /// In en, this message translates to:
  /// **'{owner} paid you back'**
  String memberKindRepaymentSent(String owner);

  /// No description provided for @effectPaidForParty.
  ///
  /// In en, this message translates to:
  /// **'You paid an expense for them. They owe you this amount more.'**
  String get effectPaidForParty;

  /// No description provided for @effectAdvanceToParty.
  ///
  /// In en, this message translates to:
  /// **'You gave them money to spend later. They owe you this amount more.'**
  String get effectAdvanceToParty;

  /// No description provided for @effectRepaymentReceived.
  ///
  /// In en, this message translates to:
  /// **'They gave money back. They owe you this amount less. It can cover several expenses or leave a credit.'**
  String get effectRepaymentReceived;

  /// No description provided for @effectPartyPaidForMe.
  ///
  /// In en, this message translates to:
  /// **'They paid a bill for you. They owe you this amount less. It counts as your own spending.'**
  String get effectPartyPaidForMe;

  /// No description provided for @effectRepaymentSent.
  ///
  /// In en, this message translates to:
  /// **'You gave money back to them. You owe them this amount less.'**
  String get effectRepaymentSent;

  /// No description provided for @effectSpentFromAdvance.
  ///
  /// In en, this message translates to:
  /// **'A purchase made with money you advanced. The balance does not change, because the advance already counted.'**
  String get effectSpentFromAdvance;

  /// No description provided for @effectPersonalExpense.
  ///
  /// In en, this message translates to:
  /// **'Your own spending. It does not change any tracked balance.'**
  String get effectPersonalExpense;

  /// No description provided for @effectMemberSpentFromAdvance.
  ///
  /// In en, this message translates to:
  /// **'Records a purchase made with money you got earlier. The balance does not change.'**
  String get effectMemberSpentFromAdvance;

  /// No description provided for @fixEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Fix entry'**
  String get fixEntryTitle;

  /// No description provided for @fixEntryNote.
  ///
  /// In en, this message translates to:
  /// **'Saving voids the old entry and saves this one. The old entry stays in history, marked as voided.'**
  String get fixEntryNote;

  /// No description provided for @whatHappened.
  ///
  /// In en, this message translates to:
  /// **'What happened'**
  String get whatHappened;

  /// No description provided for @amountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountLabel;

  /// No description provided for @amountHelper.
  ///
  /// In en, this message translates to:
  /// **'Whole number, or with cents like 12.50'**
  String get amountHelper;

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

  /// No description provided for @dateOptional.
  ///
  /// In en, this message translates to:
  /// **'Date (optional)'**
  String get dateOptional;

  /// No description provided for @dateNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Date not recorded'**
  String get dateNotRecorded;

  /// No description provided for @setDate.
  ///
  /// In en, this message translates to:
  /// **'Set date'**
  String get setDate;

  /// No description provided for @changeDate.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get changeDate;

  /// No description provided for @clearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get clearDate;

  /// No description provided for @categoryOptional.
  ///
  /// In en, this message translates to:
  /// **'Category (optional)'**
  String get categoryOptional;

  /// No description provided for @categoryHint.
  ///
  /// In en, this message translates to:
  /// **'Food, Travel, Books…'**
  String get categoryHint;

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

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History · {name}'**
  String historyTitle(String name);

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

  /// No description provided for @spendingByMonth.
  ///
  /// In en, this message translates to:
  /// **'Spending by month'**
  String get spendingByMonth;

  /// No description provided for @noSpending.
  ///
  /// In en, this message translates to:
  /// **'No spending yet.'**
  String get noSpending;

  /// No description provided for @notInMonthlyTotals.
  ///
  /// In en, this message translates to:
  /// **'Not in the monthly totals'**
  String get notInMonthlyTotals;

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

  /// No description provided for @entryVoided.
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get entryVoided;

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreActions;

  /// No description provided for @fixThisEntry.
  ///
  /// In en, this message translates to:
  /// **'Fix this entry'**
  String get fixThisEntry;

  /// No description provided for @voidThisEntry.
  ///
  /// In en, this message translates to:
  /// **'Void this entry'**
  String get voidThisEntry;

  /// No description provided for @voidDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Void this entry?'**
  String get voidDialogTitle;

  /// No description provided for @voidDialogBody.
  ///
  /// In en, this message translates to:
  /// **'It stays in history marked as voided, and is left out of the balance and spending. You can then record the correct entry.'**
  String get voidDialogBody;

  /// No description provided for @voidDialogCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get voidDialogCancel;

  /// No description provided for @voidDialogConfirm.
  ///
  /// In en, this message translates to:
  /// **'Void'**
  String get voidDialogConfirm;

  /// No description provided for @voidDone.
  ///
  /// In en, this message translates to:
  /// **'Entry voided.'**
  String get voidDone;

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
  /// **'It leaves the history, the balance, and spending. For 24 hours you can get it back from Recently deleted on the main screen. After that it is deleted for good.'**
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
  /// **'Removed entries stay here for 24 hours. After that they are deleted for good.'**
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
