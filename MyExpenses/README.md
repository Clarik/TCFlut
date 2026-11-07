# MyExpenses

Record your own expenses and track a balance for each person or group you add. One Flutter app for web and Android, built with MVVM.

This is the **local mode** from [`../Local_First_Plan.md`](../Local_First_Plan.md). Data stays on the device (`shared_preferences`) and the logins are test logins. The full design is in [`../Family_Expense_App_Plan.md`](../Family_Expense_App_Plan.md).

## Run

Needs Flutter 3.50 or later. To set up a new PC from scratch (Flutter, Java, Android SDK), see [`../README.md`](../README.md).

```
flutter pub get
flutter run -d chrome                         # or:
flutter run -d web-server --web-port 8080     # then open http://localhost:8080
flutter run                                   # Android phone or emulator
```

Keep the same port between runs. The web version saves data per address.

## Language

The app is in English and Indonesian (Bahasa Indonesia). Use the gear at the top right of the sign-in screen or the dashboard to change it. The choice is saved on the device. Until you pick one, the app follows the device language, and any other device language gets English. Numbers and dates follow the language too: `1,500,000` in English, `1.500.000` in Indonesian.

The texts are in `lib/l10n/app_en.arb` and `lib/l10n/app_id.arb`. After you change them, `flutter pub get` (or any `flutter run`, `flutter build`, or `flutter test`) makes `lib/l10n/app_localizations*.dart` again. Add every new text to both files: `test/l10n_test.dart` fails when one is missing.

## Amounts and cents

Amounts can have cents: type `12.50` or `12,50` (both work in either language, at most 2 digits after the point). The form shows "You entered 12.50" so you can check it.

The gear has a **Show cents** switch (off by default):

- **On:** every amount shows its cents, like `1,500.50` (English) or `1.500,50` (Indonesian).
- **Off:** amounts are rounded down to whole numbers on screen, like `1,500`. The saved amount keeps its cents, and balances still count them. Only the display changes. The "You entered" preview still shows typed cents.

Amounts are saved as whole cents (`amount_minor`: `1250` means 12.50). Data saved before cents were added (whole units) is multiplied by 100 once, when the app starts (`LocalStore.upgrade`, marked by the `local.amount_unit` key). An import of old records later must also save cents.

## Handy actions

- **Settle up** (tracked account, when the balance is not zero): opens **Paid me back** or **I paid them back** with the full balance filled in.
- **Fix this entry** (the ⋮ menu of an entry, owner only): opens the form with the old values. Saving voids the old entry and saves the new one, in that order, each with its own request ID. A retry repeats both steps safely.
- **Remove this entry** (the ⋮ menu of an entry, owner only, also for a voided entry): takes the entry out of the history, the balance, and spending. Its void row goes with it. The message after it has **Undo**.
- **Recently deleted** (main screen, next to "Recent entries", owner only): removed entries stay here for 24 hours, with the time left and **Restore**. Restore puts the entry back as it was, in its old place. After 24 hours it is deleted for good.
- **Category suggestions**: the category field lists categories used before. A category typed in other capitals, such as `food`, is saved with the spelling used before, such as `Food`.
- **Amount preview**: under the amount, "You entered 1,500,000", so a missing or extra zero is easy to see.
- **Sign in**: Enter in the email field moves to the password; Enter in the password signs in. The eye shows or hides the password.

## Test logins

| Email | Password | Role |
|---|---|---|
| `owner@test.local` | `owner123` | Owner: all accounts, all entry kinds, add accounts, void, remove, and restore entries |
| `member@test.local` | `member123` | Member of **Sam** only: can add spending from an advance |
| `noaccess@test.local` | `noaccess123` | Valid login with no access: sees the access-denied screen |

The sign-in screen lists them. Tap one to fill in the form.

The flask icon on the dashboard has two test tools:

- **Lose the next reply**: the next save is stored, but the app gets no answer, as after a timeout. Use **Retry**: it sends the same request ID, so the record is counted once.
- **Reset sample data**: deletes the local accounts, entries, and recently deleted entries, and puts the sample data back.

## Test

```
flutter analyze
flutter test
```

- `test/balance_rules_test.dart` runs the shared cases in `test/fixtures/balance_cases.json`. The server version must pass the same file later.
- `test/local_ledger_repository_test.dart`: access, input checks, request IDs, voids, remove and restore (with a test clock for the 24 hours), cents and the one-time upgrade of old data, saved data.
- `test/ledger_view_model_test.dart`: retry keeps the request ID; the shown balance comes from the repository; remove and restore.
- `test/app_flow_test.dart`: the checks of section 4 through the real screens, plus the language setting, Show cents, Settle up, Fix this entry, remove with Undo and Recently deleted, category suggestions, the amount preview, and sign-in with Enter.
- `test/l10n_test.dart`: both languages have the same texts and placeholders; dates follow the language.
- `test/amount_format_test.dart`: amounts with and without cents in both languages, rounding down, and reading typed amounts.

## Layout

- `lib/models/`: accounts, entry kinds, entries, summaries.
- `lib/repositories/`: the `AuthRepository` and `LedgerRepository` interfaces. `local/` holds the local versions; `LocalLedgerRepository` plays the server and owns the balance rules. `remote/` is for the Supabase versions later.
- Server actions: besides the five of the plan, `LedgerRepository` has `deleteTransaction`, `listDeletedTransactions`, and `restoreTransaction` (owner only). Removing or restoring again has the same effect, so they need no request ID. The local version keeps removed rows under the `local.deleted` key and deletes them for good 24 hours later, on the next call. The server needs the same actions later (for example a `Deleted` tab in the Sheet).
- `lib/view_models/`: `AuthViewModel`, `LedgerViewModel`, `SettingsViewModel` (the language). They report errors as codes; the views show the text in the app language.
- `lib/views/`: the screens.
- `lib/l10n/`: the English and Indonesian texts.
- `lib/main.dart`: picks local or remote with `--dart-define=MODE=remote` (remote is not built yet).
