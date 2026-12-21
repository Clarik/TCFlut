# Local-First Plan

Build the Family Expense app on your computer first. No Supabase, Google Sheets, or Firebase yet.
The app keeps its data on the device and uses fake test logins.
Later, you swap the local parts for the real services. The screens and ViewModels stay the same.

## 1. What "local" means here

| Real service (later) | Local stand-in (now) |
|---|---|
| Supabase Auth | `LocalAuthRepository` with two test users: the owner, and one login that is not the owner. Like Supabase, a sign-out in one browser tab ends the session in the others: the local ledger serves a user only while the saved session names them |
| `OWNER_USER_ID` secret | A constant in `local/sample_data.dart` |
| `ledger` Edge Function | `LocalLedgerRepository`. It checks for the owner, applies the balance rules, and handles request IDs, like the server will |
| Google Sheets `Accounts`, `Transactions`, `Categories`, and `Deleted` tabs | JSON saved with `shared_preferences` (works on web and Android) |
| Firebase Hosting | `flutter run -d chrome` or `-d web-server` on your computer |

The local repository plays the role of the server. Keep the server rules in it, not in the ViewModels or views.

## 2. Folder layout

```
PJ/
  Family_Expense_App_Plan.md      the full plan
  Local_First_Plan.md             this file
  MyExpenses/                     the Flutter project (Dart package my_expenses)
    pubspec.yaml
    lib/
      main.dart                   creates repositories and ViewModels
      app_config.dart             reads MODE (local or remote), default local
      models/
        tracked_account.dart      id, display_name (one person)
        entry_kind.dart           sent, received
        category.dart             name, last_used_at
        ledger_entry.dart         one Transactions row
        account_summary.dart      account plus balance
      repositories/
        auth_repository.dart      interface
        ledger_repository.dart    interface: the API actions
        local/
          local_auth_repository.dart
          local_ledger_repository.dart
          local_store.dart        load and save JSON
          balance_rules.dart      the signed-change table
          sample_data.dart        test users, owner ID, sample people and categories
        remote/                   empty for now; Supabase code goes here later
      view_models/
        auth_view_model.dart
        ledger_view_model.dart
      views/
        sign_in_view.dart
        access_denied_view.dart
        dashboard_view.dart
        account_view.dart
        entry_form_view.dart
        history_view.dart
        widgets/                  balance label, entry tile, and so on
    test/
      fixtures/
        balance_cases.json        input entries and expected balances
      balance_rules_test.dart
      local_ledger_repository_test.dart
      ledger_view_model_test.dart
  server/                         later: the Supabase project and ledger function
```

The interfaces in `repositories/` are the key point. Views and ViewModels only use the interfaces.
To go online, you add `remote/` classes and change one line in `main.dart`.

## 3. Steps

1. **Install Flutter.** Use Windows (as in the full plan) or WSL. Run `flutter doctor -v`.
   In WSL without Chrome, use `flutter run -d web-server --web-port 8080` and open the link in your Windows browser.
2. **Create the project** inside `PJ/`:
   ```
   flutter create --platforms=web,android --project-name my_expenses MyExpenses
   cd MyExpenses
   flutter pub add shared_preferences uuid
   ```
   Add `supabase_flutter` later, when you start the remote part.
3. **Models and balance rules first.** Write `entry_kind.dart`, `ledger_entry.dart`, and `balance_rules.dart`.
   Write `balance_cases.json` with the plan's examples. Make `balance_rules_test.dart` pass before you build screens.
4. **Local repositories.** Build `LocalAuthRepository` and `LocalLedgerRepository` with the actions from section 3 of the full plan:
   accounts (`list_accounts`, `create_account`, `update_account`, `delete_account`, `list_deleted_accounts`,
   `restore_account`), entries (`list_transactions`, `create_transaction`, `update_transaction`,
   `delete_transaction`, `list_deleted_transactions`, `restore_transaction`), and categories (`list_categories`,
   `create_category`, `rename_category`, `delete_category`), plus `search_transactions` and `get_report` for
   search and the charts.
   Return the same errors the server will: not signed in, no permission, invalid input.
5. **ViewModels.** Build `AuthViewModel` and `LedgerViewModel` with `ChangeNotifier`.
   Test that a retry keeps the same request ID and that the shown balance comes from the repository.
6. **Views.** Build the screens with `ListenableBuilder`. Start with sign-in, dashboard, and account. Then entry form and history.
7. **Run it.** On Chrome (or web-server) and on an Android emulator or phone.
8. **Check it** with the list in section 4.

## 4. Checks you can do locally

| Test | Expected result |
|---|---|
| Open the app with no login. | Sign-in screen. No expense data. |
| Sign in as the test user that is not the owner. | Access-denied screen. |
| Add **Rina** and record **I sent Rina**. | The dashboard lists **Rina** with **Owes you** and the amount. |
| Repeat the add with the same request ID. | Still one **Rina**. |
| Balance 300, record **Rina sent me** 400 with no date. | Rina's balance: **You owe 100**. History shows **Date not recorded**. |
| Then record **I sent Rina** 150. | Rina's balance: **Owes you 50**. |
| Edit the 150 entry to 100, twice. | **Settled** both times. |
| Save with **Food**, then with **Transport**. | The category list starts with **Transport**. |
| Delete **Food**. Then add **food**. | Its entries show **Deleted category**, then **food**. |
| History for one month. | One total per category, with **You sent** and **Rina sent** apart. |
| History for a date range. | Only entries from the first to the last day, both included. |
| **Settle**, then **Undo**. | **Settled**, then the old balance. The entry is in **Recently deleted**. |
| Rename a person; remove one, then restore them. | The new name with the same balance; the person comes back with every entry. |
| Rename a category; then try a name that another category has. | Its entries show the new name; the taken name is refused. |
| Look at the top of the main screen. | **People owe you** and **You owe** add up the balances. |
| **New entry** on the main screen, pick **Dad**, save. | A message says what was saved; Dad's balance and the totals change. |
| Search **groceries**, then only **You received**. | Only the matching entries, with their count and totals. |
| **Reports and charts**, tap a month, pick one person. | The month's amounts; the charts and balance of that person only. |
| **Settings → Google Sheet**: save a link that is not `script.google.com/…/exec`. | Refused. A right link and key ask which data to keep, then sync by themselves. |
| Open the app with data saved by an older version (the seven old entry types). | The old test data is replaced once by the new sample data. |
| Close and reopen the app. | Data is still there (saved by `shared_preferences`). |
| Sign out. | Screen clears and returns to sign-in. |
| Sign out in one browser tab, then use another open tab. | The other tab returns to sign-in and says **You were signed out. Please sign in again.** |
| Type **1.500.000** and **1,500,000.50** as amounts; then **1.500**. | Read as 1,500,000 and 1,500,000.50. **1.500** is refused (it could be 1500 or 1.50). |
| Open data saved by a newer version of the app with an older build. | The data is kept. Only data older than version 2 is replaced by the sample data. |
| Test tools → **Start empty: delete all data**, then reopen. | No people, entries, or categories; the sample data does not come back. |
| Save when the browser's storage is full. | "This device could not save the change. Its storage for this app may be full." Retry after freeing space saves it once. |
| **Settle** a balance above 999,999,999,999.99. | Nothing is saved; the message says to record the payment in parts. |
| `flutter test test/layout_check_test.dart` | Every screen fits on a QHD monitor (full and half), a Galaxy A56, a vivo V19 / V20, and a 360 dp phone, in both languages. |

## 5. What local mode cannot test

- Real Supabase logins, JWT checks, and CORS.
- Google Sheets writes, quotas, and the service account.
- Data shared between two devices. Local data lives on one device only.
- Firebase Hosting.

Test these when you move to the cloud, using phases 2 to 7 of the full plan.

## 6. Moving to the real services later

1. Add `remote/supabase_auth_repository.dart` and `remote/api_ledger_repository.dart`.
2. Switch with `--dart-define=MODE=remote` and `config.production.json`.
3. Write the `ledger` Edge Function in `server/`. Copy the rules from `balance_rules.dart` to TypeScript.
   Run the same `balance_cases.json` in the server tests, so both versions agree.
4. After that, the server is the only place that calculates balances. Keep the local repository for offline tests.

The workbook import (`Yolo.xlsx`) waits until the live Sheet exists.
