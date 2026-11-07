# System patterns

## MVVM layout (`lib/`)

- `models/`: `TrackedAccount` (id, display_name, kind personal|party), `EntryKind` (wire names like `paid_for_party`, `void`), `LedgerEntry` (one Transactions row, snake_case JSON), `AccountSummary`.
- `repositories/auth_repository.dart`, `repositories/ledger_repository.dart`: interfaces. Response types (`AccountList`, `AccountHistory`, `HistoryItem`, `SavedEntry`) and `LedgerException` (codes notSignedIn=401, forbidden=403, invalidInput=400, noReply=timeout) live in `ledger_repository.dart`.
- `repositories/local/`: `LocalStore` (shared_preferences JSON, keys `local.accounts`, `local.transactions`, `local.session_user_id`; missing key = sample data), `LocalAuthRepository`, `LocalLedgerRepository` (plays the server), `balance_rules.dart`, `sample_data.dart`, `local_test_tools.dart`.
- `repositories/remote/`: empty, for Supabase later.
- `view_models/`: `AuthViewModel`, `LedgerViewModel` (ChangeNotifier).
- `views/`: sign-in, access denied, dashboard (with Add account dialog and local test menu), account, entry form, history; `views/widgets/`.
- `app.dart`: root widget. Signed-in → `ledger.loadAccounts()`. Signed-out → `ledger.clear()` and pop to the first route.
- `main.dart`: picks local or remote by `AppConfig.mode` (`--dart-define=MODE=remote`; remote shows "not built yet").

## Server rules (only in `LocalLedgerRepository` + `balance_rules.dart`)

- Access map has the same shape as `ACCOUNT_ACCESS_JSON`. Owner: all accounts. Member: listed accounts of kind party only. No entry: 403.
- Members: check the access list before the account exists, so 403 never leaks other accounts.
- Member may only create `spent_from_advance`. Owner only: create_account, void.
- Kind must fit the account: `personal_expense` only in Personal; party kinds only in party accounts; `opening_balance`, `legacy_entry`, `void` never through create_transaction.
- Amount: whole number of **cents** > 0, max 99,999,999,999,999 (999,999,999,999.99). Date: real `YYYY-MM-DD` or null. Month filter `YYYY-MM`.
- Stable IDs: `Uuid().v5(idNamespace, '<scope>:<userId>:<requestId>')`, scope `account` | `entry` | `void`. Namespace `2f6b1c9e-6a7d-4f0e-9b8a-3c5d7e1f4a62` (server must reuse it). Same request ID returns the saved record.
- Void: row with kind `void`, amount 0, delta 0, `linked_id`. If the entry is already voided, return the first void row (no new row). Void rows are hidden in history; the original shows "Voided".
- Balance = sum of `balance_delta_minor` of counted entries (each ID once, no void rows, no voided entries) in that account. Personal balance is always 0.
- Spending: party = `paid_for_party` + `spent_from_advance` in that account. Personal = `personal_expense` in Personal + `party_paid_for_me` in any account. Personal history also lists those `party_paid_for_me` entries.
- `test/fixtures/balance_cases.json` holds the shared cases; the TypeScript server must pass them later.
- `loseNextReply` (local test aid): saves the write, then throws `noReply`.
- Remove / restore (`deleteTransaction`, `listDeletedTransactions`, `restoreTransaction`, owner only, 403 for members). No request ID: repeating has the same effect. Removed rows (the entry, its copies, its void row) move to `local.deleted` as a `DeletedRecord` (`entry_id`, `account_id`, `deleted_at`, `deleted_by`, `rows`). Delete saves the bin first, then the entries; restore saves the entries first, then the bin, so a crash never loses a row (and restore skips rows already back). `_openBin()` drops records older than 24 hours on every bin call and on `listAccounts`. Restored entries keep their ID and `recorded_at`. Expired → restore gives 400. Reset sample data empties the bin.

## ViewModel rules

- Never calculates balances. After a save it shows `balanceMinor` from the reply, then reloads list and history.
- One `PendingWrite` (request + request ID). Same request again or `retry()` reuses the ID. `noReply` keeps it (Retry button). 400/403 drop it (next try gets a new ID). 401 clears and signs out.
- `clear()` bumps a generation counter so late replies after sign-out are ignored.
- Errors are codes, never text: `LedgerProblem {forbidden, invalidInput, noReply, unexpected}` and `AuthProblem {missingFields, wrongLogin, failed}`. Views turn them into text with `l10n.ledgerProblem()` / `l10n.authProblem()` (`views/widgets/l10n.dart`). Server messages are not shown.
- Fix = `FixEntryRequest`: void first (`PendingWrite.voidRequestId`), then create (`requestId`). Retry repeats both with the same IDs. Void first so a half-done fix never counts both entries.
- `DeleteEntryRequest` / `RestoreEntryRequest` use the same `PendingWrite` + Retry path (their request ID is not sent). `loadDeleted()` fills `deleted` (null until loaded); a successful write reloads it when it was loaded. `clear()` empties it.
- `knownCategories`: learned from loaded entries (recent list + open history), first spelling wins, cleared on sign-out. `knownSpelling()` maps "food" to a known "Food" on save. No server action needed.

## Language

- `SettingsViewModel` + `SettingsStore` (keys `settings.language`, `en` or `id`; `settings.show_cents`, bool, default false). Switch key `show-cents`. Null = follow the device (other languages get English). Reset sample data does not touch it.
- Entry actions live in `views/widgets/entry_actions.dart` (was `void_entry.dart`): `confirmAndVoid`, `confirmAndRemove` (red confirm button, snackbar with Undo, `persist: false` + 8 s, because a SnackBar with an action stays open by default in material_ui), `restoreRemovedEntry`. The ⋮ menu shows Fix/Void only for entries that are not voided, Remove for all (owner).
- `recently_deleted_view.dart`: time left = `expiresAt - now`, "N hours left" (rounded up) or "Less than 1 hour left"; hides items already past `expiresAt`.
- Amounts on screen: `context.amounts` (`AmountFormat` in `views/widgets/amount_format.dart`): `format` (cents or floor, by setting), `formatTyped` (preview), `toInput` (field text, locale decimal separator, no grouping), `AmountFormat.parse` (static). The setting reaches every screen through the `AmountSettings` InheritedWidget in `MaterialApp.builder`. `balanceText(l10n, amounts, ...)`. `l10n.formatAmount` no longer exists.
- `LocalStore.open()` runs `upgrade()`: if `local.amount_unit` is not `cent`, multiplies `amount_minor` and `balance_delta_minor` by 100 in `local.transactions` and in `local.deleted` rows, then sets the key (also on a fresh install, so new data is never multiplied). Tests that build `LocalStore(prefs)` directly skip it. Sample data is in cents.
- `SettingsButton` (gear, key `settings`) is on sign-in, dashboard, and access denied only, not on inner screens.
- Text helpers: `context.l10n`, `l10n.formatAmount/formatDate/formatMonth` (intl, follow the language), `l10n.accountName(account)` (Personal account shows "Personal"/"Pribadi"; other names as stored).
- Indonesian word choices: entry = "transaksi", account = "akun", balance = "saldo", void = "batalkan"/"Dibatalkan", settle up = "Lunasi", settled = "Lunas", remove = "Hapus", recently deleted = "Baru dihapus", restore = "Pulihkan", undo = "Urungkan". The void dialog uses "Tidak" / "Ya, batalkan" so it does not clash with "Batal" (Cancel).

## Labels

- Owner: "They owe you N" (>0), "You owe them N" (<0), "Settled". Member: "You owe Rik N", "Rik owes you N".
- Amounts: thousands separators by language, no currency symbol (currency not confirmed yet). Cents shown only when "Show cents" is on.
- New purchases default to today's date; money movements (advance, repayments) default to no date. "Date not recorded" when blank.

## Test users (`sample_data.dart`)

owner@test.local / owner123 (Rik, owner); member@test.local / member123 (Sam, member of `acc-sam`); noaccess@test.local / noaccess123 (Alex, no access). Sample accounts: `personal`, `acc-sam` (Sam), `acc-book-club` (Book club).
