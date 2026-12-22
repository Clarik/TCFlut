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

- **Main screen = the report.** At the top, two totals: **People owe you** (all the people who owe you, added up) and **You owe** (red). Then one line per person: the name, and under it the balance, "Owes you …", "You owe …", or "Settled". **Add person** adds a new one. A person does not need a login. Each name is used once: a name that another person already has (upper or lower case does not matter) is refused with "There is already a person called …". This is checked in **Add person**, **New person** in quick add, **Edit name**, and **Restore** (rename or remove the other person first).
- **Quick add.** The **New entry** button at the bottom right of the main screen opens the entry form with a **Person** list, so you do not need to open the person first. **New person** next to the list adds one and picks them. After saving, a message says what was saved, like "Saved: You sent Dad, 50,000."
- **Search.** The search bar at the top of the main screen searches the entries of every person. The one on the person screen starts with only that person, and does not change the search of the main screen. Type words: each word must be in the person's name, the note, or the category. A number finds amounts that contain it (`500` finds 500,000). A number with cents finds amounts that end with it: `12.50`, `12,5`, and `1.500,50` all work, in either language. Filters: person, category (also "No category" and "Deleted category"), sent or received, and a date range. The line above the results shows how many entries match and what was sent and received in them. Each result has the usual ⋮ menu (edit, remove).
- **Reports and charts.** **Reports and charts** under the totals opens the reports. Pick a period (last 6 months (the default), last 12 months, this year, last year, all time) and everyone or one person. You get the totals and four charts:
  - **Sent and received by month**: two bars per month. Tap a month to see its amounts.
  - **By category**: what you sent and received per category.
  - **By person** (only for everyone): what you sent to and received from each person, largest first.
  - **Balance over time**: for one person, their balance after each day with entries. For everyone, the **net balance**: what people owe you minus what you owe. Tap or drag on the line to see a day.

  With a period, entries with no date are not counted (a note says how many). With **All time** they are in the totals, but not in the month and balance charts. The charts are drawn by the app itself, with no chart package.
- **Google Sheet.** **Settings → Google Sheet** keeps a copy of your data in your own Google Sheet. First set up the script: [sheet_script/README.md](../sheet_script/README.md). Then paste the link and the secret key and click **Save link**. The app asks which data to keep: nothing is sent or replaced before you choose. After that, every change is sent about 3 seconds later. The cloud at the top right shows how it is going: a tick means everything is in the Sheet, red means you need to look. **Restore from Sheet** replaces the data on this device with the Sheet's. Two devices are not merged: when both changed, you choose which data to keep. **Reset sample data** and **Start empty** end the connection, so they never change the Sheet.
- **Colors.** "Owes you …" uses the normal text color, "You owe …" is red, and "Settled" is gray. The same on the main screen and the person screen.
- **Settle.** A line that is not settled has a **Settle** button on the right (main screen and person screen). One tap records the payment that makes the balance zero: "Mom sent me" when Mom owes you, "I sent Rina" when you owe Rina. It uses the full balance, today's date, and no category. The message says what was saved and has **Undo**: Undo removes that entry, so it goes to **Recently deleted**. If the reply is lost, **Retry** sends the same request ID, so the payment is counted once.
- **Person screen.** A card at the top with the person's first letter and their name, with a pencil (**Edit name**) and a trash can (**Remove person**) at the right end of the name. Under the name, the balance, with **Settle** at the right end. Then **I sent Mom** and **Mom sent me**. The latest 5 entries are below, then **Full history**.
- **Edit or remove a person.** Use the pencil or the trash can next to the name on the person screen. Remove asks first (and says so when the balance is not settled), goes back to the main screen, and moves the person and all their entries to **Recently deleted**. The message has **Undo**. **Restore** there brings back the person with every entry, for 24 hours. An entry that was removed before its person is not listed alone while the person is removed; it comes back to the list when the person is restored. If an old list or an old **Undo** still tries to restore it, the app says "This person is not in the list" and loads everything again.
- **Entry form.** Direction, amount, date (today by default; the ✕ clears it, shown as "Date not recorded"), category (optional), and a note. **New category** next to the category list adds one without leaving the form.
- **Edit an entry.** The ⋮ menu of an entry has **Edit this entry**. You can change everything: direction, amount, date, category, note. The entry keeps its ID.
- **Remove an entry.** The ⋮ menu has **Remove this entry**. The message after it has **Undo**. Removed entries stay in **Recently deleted** (in the settings) for 24 hours, then they are deleted for good.
- **History.** Pick all months, one month, or **Date range…** (from and to, both days included). The pencil-calendar button changes the range. **By category** shows one total per category, with what you sent and what they sent apart: the five largest first, and **Show all** for the rest when there are more. A thin line separates the categories, and the entries of a day. More than two screens down, a small round **Back to top** button shows at the bottom right. Entries with no date are always listed apart.
- **Sort and choose categories.** The sort button next to the entries on the person screen has **Newest date first** (the default) and **Oldest date first**; entries with no date come last. That choice is saved on the device. **Choose categories…** in the same menu shows only the entries of the categories you tick, one or more. Each one gets a bubble above the entries: tap it to turn it off, tap again to turn it on. With every bubble off, all entries show and a note says that no filter is on. **Clear filters** takes the bubbles away. It works together with the period and the order, is not saved, and does not change the balance or **By category**. While a bubble is on, entries cannot be dragged, because part of the day is hidden.
- **Sign in**: Enter in the email field moves to the password; Enter in the password signs in. The eye shows or hides the password.

## Categories

- Each category has an icon, chosen by the words in its name, English or Indonesian ("Listrik" is a bolt, "Makan" a fork and knife). A name with no known word, such as a person's, shows its first letter. Nothing is saved for it. The words are in `lib/views/widgets/category_icon.dart`.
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

Amounts can have cents: type `12.50` or `12,50` (both work in either language, at most 2 digits after the point). The largest amount is 999,999,999,999.99; a larger one is refused with "The largest amount is …". Under the amount, the form shows "You entered 12.50", so a missing or extra zero is easy to see.

Thousands separators work when their meaning is clear: `1.500.000`, `1,500,000`, `1.500.000,50` and `1,500.50` are all read. `1.500` or `1,500` alone is refused, because it could be 1500 or 1.50 with a typo: type `1500` instead. After a save finds a mistake, the error under the field goes away as soon as the value is right.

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

The flask icon on the main screen has three tools:

- **Lose the next reply**: the next save is stored, but the app gets no answer, as after a timeout. Use **Retry**: it sends the same request ID, so the record is counted once.
- **Reset sample data**: deletes the local people, entries, categories, and recently deleted people and entries, and puts the sample data back.
- **Start empty: delete all data**: asks first, then deletes every person, entry, and category and empties Recently deleted. Nothing is put back, also after a restart: use it to start real use without the sample people. Settings and the login stay.

If the device cannot store a change (on the web the browser's storage for the site is full, about 5 MB), the app says "This device could not save the change. Its storage for this app may be full." Retry sends the same request.

Data saved by an older version of the app (with the seven old entry types) is replaced once by the new sample data, when the app starts (`LocalStore.upgrade`, marked by `local.schema` = `2`). The login stays.

## Test

```
flutter analyze
flutter test
```

- `test/balance_rules_test.dart` runs the shared cases in `test/fixtures/balance_cases.json` (balances and category totals). The server version must pass the same file later.
- `test/local_ledger_repository_test.dart`: owner-only access, people (add, rename, remove and restore, 24 hours, the two totals), entries (the plan example, request IDs, edit, input checks, months, date ranges), categories (order, case, rename, delete and add again), remove and restore (with a test clock for the 24 hours), search (words, amounts, filters, totals, order), reports (periods, months, categories, people, balance, entries with no date), saved data and the one-time upgrade.
- `test/report_rules_test.dart`: the months of a period, month and person totals, the balance line, and the word match of the search.
- `test/ledger_view_model_test.dart`: retry keeps the request ID; the shown balance comes from the repository; categories; remove and restore; the saved entry is handed back (for Settle's Undo); month and date range; rename and remove a person; rename a category; reports and search reload after a change only while they are open, and forget a removed person.
- `test/entry_order_test.dart`: the three sort orders, same-day entries, entries with no date.
- `test/settings_view_model_test.dart`: theme and sort order are saved, unknown saved values fall back to the defaults, and the Google Sheet link is checked, saved, and removed.
- `test/app_flow_test.dart`: the checks of section 4 through the real screens, plus categories (also rename), people (edit name, remove with Undo, restore), remove with Undo and Recently deleted, cents, Settle with colors, lost reply and Undo, sort and date range, only the chosen categories, a 360 px wide phone with long names and the largest amounts, the theme and language settings, sign-in with Enter, the main screen totals, quick add, search with filters, reports with the charts, the Google Sheet page, and the new screens on a 360 px phone in Indonesian. The test app uses 30 Nov 2026 as today, so the reports do not depend on the real date.
- `test/l10n_test.dart`: both languages have the same texts and placeholders; dates follow the language.
- `test/amount_format_test.dart`: amounts with and without cents in both languages, rounding down, and reading typed amounts (also with thousands separators).
- `test/layout_check_test.dart`: **the layout checker**. Opens every screen and popup with the longest names and the largest amounts, in English and Indonesian, on 8 screens: a QHD monitor's browser at full and half width at 100% and 125% Windows scale, a Galaxy A56 (412 dp, app and Chrome), a vivo V19 / V20 (393 dp), and a zoomed phone (360 dp). It fails on an overflow, a text past the screen edge, a button that cannot be tapped, or (phones) a touch target under 48 dp; phones are also checked with the keyboard open. Run it alone: `flutter test test/layout_check_test.dart`. To add your own screen, add a line to `profiles`.
- `test/full_storage.dart`: a helper for the tests, storage whose writes fail like a full storage.

## Layout

- `lib/models/`: people (`TrackedAccount`), entry kinds (`sent`, `received`), entries, categories, summaries.
- `lib/repositories/`: the `AuthRepository` and `LedgerRepository` interfaces. `local/` holds the local versions; `LocalLedgerRepository` plays the server and owns the balance rules and the category totals. `remote/` is for the Supabase versions later.
- Server actions: `listAccounts`, `createAccount`, `updateAccount`, `deleteAccount`, `listDeletedAccounts`, `restoreAccount`, `listTransactions`, `createTransaction`, `updateTransaction`, `deleteTransaction`, `listDeletedTransactions`, `restoreTransaction`, `listCategories`, `createCategory`, `renameCategory`, `deleteCategory`, `searchTransactions`, `getReport`. All are owner only. The repository does all the sums (totals, search totals, report charts); the app only shows them. Adding a person or an entry takes a request ID; the other actions have the same effect when repeated, so they need none.
- `lib/view_models/`: `AuthViewModel`, `LedgerViewModel` (it owns `ReportViewModel` and `SearchViewModel` and tells them when data changes), `SettingsViewModel` (language, cents, theme, sort order, the Google Sheet link), `entry_order.dart` (the sort). They report errors as codes; the views show the text in the app language.
- `lib/views/`: the screens.
- `lib/l10n/`: the English and Indonesian texts.
- `lib/main.dart`: picks local or remote with `--dart-define=MODE=remote` (remote is not built yet).
