# MyExpenses

A personal app to track money between you and other people. You record "I sent Mom" or "Mom sent me", and the app shows who owes whom: "Mom owes you 400,000", "You owe Rina 200,000". One Flutter app for web and Android, built with MVVM.

This is the **local mode** from [`../Local_First_Plan.md`](../Local_First_Plan.md). Data stays on the device (`shared_preferences`) and the logins are test logins. The full design is in [`../Family_Expense_App_Plan.md`](../Family_Expense_App_Plan.md).

## Run

Needs Flutter 3.50 or later. To install Flutter and run the app on another PC (Windows, Linux, WSL or Mac), see the [Quick start](../README.md#quick-start-run-the-app-in-a-browser). For the full setup with Java and the Android SDK, see [`../README.md`](../README.md).

```
flutter pub get
flutter run -d chrome --web-port 8080         # or -d edge; or:
flutter run -d web-server --web-port 8080     # then open http://localhost:8080
flutter run                                   # Android phone or emulator
```

Keep the same port between runs. The web version saves data per address.

## How it works

- **Main screen = the report.** One line per person: the name, and under it the balance, "Owes you …", "You owe …", or "Settled". **Add person** adds a new one. A person does not need a login.
- **Colors.** "Owes you …" uses the normal text color, "You owe …" is red, and "Settled" is gray. The same on the main screen and the person screen.
- **Settle.** A line that is not settled has a **Settle** button on the right (main screen and person screen). One tap records the payment that makes the balance zero: "Mom sent me" when Mom owes you, "I sent Rina" when you owe Rina. It uses the full balance, today's date, and no category. The message says what was saved and has **Undo**: Undo removes that entry, so it goes to **Recently deleted**. If the reply is lost, **Retry** sends the same request ID, so the payment is counted once.
- **Person screen.** The balance with **Settle**, then **I sent Mom** and **Mom sent me**. The latest 5 entries are below, then **Full history**. The name is in the top bar, so the balance does not repeat it.
- **Edit or remove a person.** The ⋮ menu at the top of the person screen has **Edit name** and **Remove person**. Remove asks first (and says so when the balance is not settled), goes back to the main screen, and moves the person and all their entries to **Recently deleted**. The message has **Undo**. **Restore** there brings back the person with every entry, for 24 hours.
- **Entry form.** Direction, amount, date (today by default; the ✕ clears it, shown as "Date not recorded"), category (optional), and a note. **New category** next to the category list adds one without leaving the form.
- **Edit an entry.** The ⋮ menu of an entry has **Edit this entry**. You can change everything: direction, amount, date, category, note. The entry keeps its ID.
- **Remove an entry.** The ⋮ menu has **Remove this entry**. The message after it has **Undo**. Removed entries stay in **Recently deleted** (in the settings) for 24 hours, then they are deleted for good.
- **History.** Pick all months, one month, or **Date range…** (from and to, both days included). The pencil-calendar button changes the range. **By category** shows one total per category, with what you sent and what they sent apart. Entries with no date are always listed apart.
- **Sort.** The sort button next to the entry lists (person screen and history) has **Newest date first** (the default), **Oldest date first**, and **Recently added first**. Entries on the same day go by the time they were added, newest first. Entries with no date stay in their own list, newest added first. The choice is saved on the device.
- **Sign in**: Enter in the email field moves to the password; Enter in the password signs in. The eye shows or hides the password.

## Categories

- One list for all people. It is sorted by recent use: adding a category, or saving an entry with it, moves it to the top.
- Add, rename, and delete them in **Settings → Categories**, or add one from the entry form. A name has at most 50 characters. Names match without upper or lower case: `food` and `Food` are the same category.
- An entry does not need a category ("No category").
- **Delete a category:** its entries stay, and show **Deleted category**. An edit of such an entry can keep it, but a new entry cannot pick it.
- **Add the same name again:** those entries show the category again, with the new spelling.
- **Rename a category** (the pencil, or tap its name): every entry with it gets the new name, also the ones in Recently deleted. It keeps its place in the list. A name that another category has is refused ("There is already a category called …"). Only upper or lower case may change on the same name.

## Language

The app is in English and Indonesian (Bahasa Indonesia). Use the gear at the top right of the sign-in screen or the main screen to change it. The choice is saved on the device. Until you pick one, the app follows the device language, and any other device language gets English. Numbers and dates follow the language too: `1,500,000` in English, `1.500.000` in Indonesian.

The texts are in `lib/l10n/app_en.arb` and `lib/l10n/app_id.arb`. After you change them, `flutter pub get` (or any `flutter run`, `flutter build`, or `flutter test`) makes `lib/l10n/app_localizations*.dart` again. Add every new text to both files: `test/l10n_test.dart` fails when one is missing.

## Theme

The gear has **Theme**: **Same as device** (the default), **Light**, **Dark**, or **Ocean** (light, with soft blue colors). The app changes at once, and the choice is saved on the device. The themes are in `lib/app_themes.dart`.

## Amounts and cents

Amounts can have cents: type `12.50` or `12,50` (both work in either language, at most 2 digits after the point). Under the amount, the form shows "You entered 12.50", so a missing or extra zero is easy to see.

The gear has a **Show cents** switch (off by default):

- **On:** every amount shows its cents, like `1,500.50` (English) or `1.500,50` (Indonesian).
- **Off:** amounts are rounded down to whole numbers on screen, like `1,500`. The saved amount keeps its cents, and balances still count them. Only the display changes. The "You entered" preview still shows typed cents.

Amounts are saved as whole cents (`amount_minor`: `1250` means 12.50).

## Test logins

| Email | Password | Role |
|---|---|---|
| `owner@test.local` | `owner123` | The owner: sees and changes everything |
| `other@test.local` | `other123` | A valid login that is not the owner: sees the access-denied screen |

The sign-in screen lists them. Tap one to fill in the form.

Sample people: Mom, Dad, Rina, and Sam, with a few entries. Sample categories: Pay back, Groceries, Bills, Transport.

The flask icon on the main screen has two test tools:

- **Lose the next reply**: the next save is stored, but the app gets no answer, as after a timeout. Use **Retry**: it sends the same request ID, so the record is counted once.
- **Reset sample data**: deletes the local people, entries, categories, and recently deleted people and entries, and puts the sample data back.

Data saved by an older version of the app (with the seven old entry types) is replaced once by the new sample data, when the app starts (`LocalStore.upgrade`, marked by `local.schema` = `2`). The login stays.

## Test

```
flutter analyze
flutter test
```

- `test/balance_rules_test.dart` runs the shared cases in `test/fixtures/balance_cases.json` (balances and category totals). The server version must pass the same file later.
- `test/local_ledger_repository_test.dart`: owner-only access, people (add, rename, remove and restore, 24 hours), entries (the plan example, request IDs, edit, input checks, months, date ranges), categories (order, case, rename, delete and add again), remove and restore (with a test clock for the 24 hours), saved data and the one-time upgrade.
- `test/ledger_view_model_test.dart`: retry keeps the request ID; the shown balance comes from the repository; categories; remove and restore; the saved entry is handed back (for Settle's Undo); month and date range; rename and remove a person; rename a category.
- `test/entry_order_test.dart`: the three sort orders, same-day entries, entries with no date.
- `test/settings_view_model_test.dart`: theme and sort order are saved, and unknown saved values fall back to the defaults.
- `test/app_flow_test.dart`: the checks of section 4 through the real screens, plus categories (also rename), people (edit name, remove with Undo, restore), remove with Undo and Recently deleted, cents, Settle with colors, lost reply and Undo, sort and date range, a 360 px wide phone with long names and the largest amounts, the theme and language settings, and sign-in with Enter.
- `test/l10n_test.dart`: both languages have the same texts and placeholders; dates follow the language.
- `test/amount_format_test.dart`: amounts with and without cents in both languages, rounding down, and reading typed amounts.

## Layout

- `lib/models/`: people (`TrackedAccount`), entry kinds (`sent`, `received`), entries, categories, summaries.
- `lib/repositories/`: the `AuthRepository` and `LedgerRepository` interfaces. `local/` holds the local versions; `LocalLedgerRepository` plays the server and owns the balance rules and the category totals. `remote/` is for the Supabase versions later.
- Server actions: `listAccounts`, `createAccount`, `updateAccount`, `deleteAccount`, `listDeletedAccounts`, `restoreAccount`, `listTransactions`, `createTransaction`, `updateTransaction`, `deleteTransaction`, `listDeletedTransactions`, `restoreTransaction`, `listCategories`, `createCategory`, `renameCategory`, `deleteCategory`. All are owner only. Adding a person or an entry takes a request ID; the other actions have the same effect when repeated, so they need none.
- `lib/view_models/`: `AuthViewModel`, `LedgerViewModel`, `SettingsViewModel` (language, cents, theme, sort order), `entry_order.dart` (the sort). They report errors as codes; the views show the text in the app language.
- `lib/views/`: the screens.
- `lib/l10n/`: the English and Indonesian texts.
- `lib/main.dart`: picks local or remote with `--dart-define=MODE=remote` (remote is not built yet).
