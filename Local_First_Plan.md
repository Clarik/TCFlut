# Local-First Plan

Build the Family Expense app on your computer first. No Supabase, Google Sheets, or Firebase yet.
The app keeps its data on the device and uses fake test logins.
Later, you swap the local parts for the real services. The screens and ViewModels stay the same.

## 1. What "local" means here

| Real service (later) | Local stand-in (now) |
|---|---|
| Supabase Auth | `LocalAuthRepository` with three test users: owner, member, no access |
| `ACCOUNT_ACCESS_JSON` secret | A Dart map with the same shape, in `local/sample_data.dart` |
| `ledger` Edge Function | `LocalLedgerRepository`. It checks access, applies the balance rules, and handles request IDs, like the server will |
| Google Sheets `Accounts` and `Transactions` tabs | JSON saved with `shared_preferences` (works on web and Android) |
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
        tracked_account.dart      id, display_name, kind (personal or party)
        entry_kind.dart           paid_for_party, advance_to_party, ... void
        ledger_entry.dart         one Transactions row
        account_summary.dart      account plus balance and spending
      repositories/
        auth_repository.dart      interface
        ledger_repository.dart    interface: the five API actions
        local/
          local_auth_repository.dart
          local_ledger_repository.dart
          local_store.dart        load and save JSON
          balance_rules.dart      the signed-change table
          sample_data.dart        test users, access map, sample accounts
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
4. **Local repositories.** Build `LocalAuthRepository` and `LocalLedgerRepository` with the five actions:
   `list_accounts`, `create_account`, `list_transactions`, `create_transaction`, `void_transaction`.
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
| Sign in as the no-access test user. | Access-denied screen. |
| As owner, add **Travel group** and record an expense. | It appears with its own balance and history. |
| Repeat the add with the same request ID. | Still one **Travel group**. |
| Balance 300, record **Paid me back** 400 with no date. | **You owe them 100**. History shows **Date not recorded**. |
| Then record a 150 expense. | **They owe you 50**. |
| Void the 150 expense twice. | Back to **You owe them 100**. The voided expense is not in spending. |
| As member, ask for another account or Personal. | Permission error. No records. |
| As member, record spending from an advance. Then try a repayment or add an account. | Spending saves. The other two fail. |
| Close and reopen the app. | Data is still there (saved by `shared_preferences`). |
| Sign out. | Screen clears and returns to sign-in. |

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
