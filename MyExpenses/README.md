# MyExpenses

Record your own expenses and track a balance for each person or group you add. One Flutter app for web and Android, built with MVVM.

This is the **local mode** from [`../Local_First_Plan.md`](../Local_First_Plan.md). Data stays on the device (`shared_preferences`) and the logins are test logins. The full design is in [`../Family_Expense_App_Plan.md`](../Family_Expense_App_Plan.md).

## Run

Needs Flutter 3.50 or later.

```
flutter pub get
flutter run -d chrome                         # or:
flutter run -d web-server --web-port 8080     # then open http://localhost:8080
flutter run                                   # Android phone or emulator
```

Keep the same port between runs. The web version saves data per address.

## Test logins

| Email | Password | Role |
|---|---|---|
| `owner@test.local` | `owner123` | Owner: all accounts, all entry kinds, add accounts, void entries |
| `member@test.local` | `member123` | Member of **Sam** only: can add spending from an advance |
| `noaccess@test.local` | `noaccess123` | Valid login with no access: sees the access-denied screen |

The sign-in screen lists them. Tap one to fill in the form.

The flask icon on the dashboard has two test tools:

- **Lose the next reply**: the next save is stored, but the app gets no answer, as after a timeout. Use **Retry**: it sends the same request ID, so the record is counted once.
- **Reset sample data**: deletes the local accounts and entries and puts the sample data back.

## Test

```
flutter analyze
flutter test
```

- `test/balance_rules_test.dart` runs the shared cases in `test/fixtures/balance_cases.json`. The server version must pass the same file later.
- `test/local_ledger_repository_test.dart`: access, input checks, request IDs, voids, saved data.
- `test/ledger_view_model_test.dart`: retry keeps the request ID; the shown balance comes from the repository.
- `test/app_flow_test.dart`: the checks of section 4 through the real screens.

## Layout

- `lib/models/`: accounts, entry kinds, entries, summaries.
- `lib/repositories/`: the `AuthRepository` and `LedgerRepository` interfaces. `local/` holds the local versions; `LocalLedgerRepository` plays the server and owns the balance rules. `remote/` is for the Supabase versions later.
- `lib/view_models/`: `AuthViewModel`, `LedgerViewModel`.
- `lib/views/`: the screens.
- `lib/main.dart`: picks local or remote with `--dart-define=MODE=remote` (remote is not built yet).
