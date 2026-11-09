# System patterns

## MVVM layout (`lib/`)

- `models/`: `TrackedAccount` (id, display_name: one person), `EntryKind` (`sent`, `received`; `fromWire` throws `FormatException` on anything else), `LedgerEntry` (one Transactions row, snake_case JSON, `updated_at`/`updated_by`), `Category` (name, last_used_at; `categoryKey(name)` = trimmed lower case), `CategoryGroup` (named, none, deleted), `CategoryTotal`, `AccountSummary`.
- `repositories/auth_repository.dart`, `repositories/ledger_repository.dart`: interfaces. Response types (`AccountList`, `AccountHistory` with `categoryTotals`, `HistoryItem` with `categoryName`/`categoryDeleted`, `DeletedEntry`, `SavedEntry`) and `LedgerException` (codes notSignedIn=401, forbidden=403, invalidInput=400, noReply=timeout) live in `ledger_repository.dart`. Also `maxAmountMinor`, `maxCategoryLength` (50), `deletedEntryLifetime` (24 h).
- `repositories/local/`: `LocalStore` (shared_preferences JSON, keys `local.accounts`, `local.transactions`, `local.categories`, `local.deleted`, `local.deleted_accounts`, `local.session_user_id`, `local.schema`; missing key = sample data), `LocalAuthRepository`, `LocalLedgerRepository` (plays the server), `balance_rules.dart`, `sample_data.dart`, `local_test_tools.dart`.
- `repositories/remote/`: empty, for Supabase later.
- `view_models/`: `AuthViewModel`, `LedgerViewModel`, `SettingsViewModel` (ChangeNotifier); `entry_order.dart` (`EntryOrder`, `sortEntries`).
- `app_themes.dart`: `lightTheme`, `darkTheme` (error = `0xFFFF6B6B`, a clear red), `oceanTheme` (light, seed `0xFF0277BD`, blue surfaces), `themesFor(AppTheme)` → theme, darkTheme, mode.
- `views/`: sign-in, access denied, dashboard (the report, Add person dialog, local test menu), account (one person), entry form (new and edit), history, categories, recently deleted; `views/widgets/`.
- `app.dart`: root widget. Signed-in → `ledger.loadAccounts()`. Signed-out → `ledger.clear()` and pop to the first route.
- `main.dart`: picks local or remote by `AppConfig.mode` (`--dart-define=MODE=remote`; remote shows "not built yet").
- `Category` name clash: `package:flutter/foundation.dart` also exports `Category`. Import it with `hide Category`.

## Server rules (only in `LocalLedgerRepository` + `balance_rules.dart`)

- Owner only: no session → 401; a login that is not `ownerUserId` → 403 on every action. No members, no access map.
- Kinds: `sent` → +amount ("they owe you" grows), `received` → −amount. Balance = sum of `balance_delta_minor` of the person's entries, each ID once.
- Amount: whole number of **cents** > 0, max 99,999,999,999,999 (999,999,999,999.99). Date: real `YYYY-MM-DD` or null. Period filter: a month `YYYY-MM`, or `from` + `to` (`YYYY-MM-DD`, both included). 400 when only one of from/to is given, when it comes with a month, when a date is not real, or when from is after to.
- Stable IDs: `Uuid().v5(idNamespace, '<scope>:<userId>:<requestId>')`, scope `account` | `entry`. Namespace `2f6b1c9e-6a7d-4f0e-9b8a-3c5d7e1f4a62` (server must reuse it). Same request ID returns the saved record. Create checks for an existing ID before it checks the category, so a retry after the category was deleted still returns the saved entry.
- Edit (`updateTransaction`): replaces every row with that ID; keeps `recorded_at`/`recorded_by` and `source_ref`; sets `updated_at`/`updated_by`. Repeating it has the same effect, so no request ID. A removed entry cannot be edited (400).
- People: `updateAccount` (trim, 1–100 characters, `maxPersonNameLength`; same name = no write). `deleteAccount` moves the row to `local.deleted_accounts` (`DeletedAccountRecord`: account, deleted_at, deleted_by) and leaves the entries in `local.transactions`; a removed person is "not in the list" for every other action, and their entries in the entry bin are hidden from `listDeletedTransactions`. `listDeletedAccounts` gives balance + entry count. `restoreAccount` moves the row back. `_openBin()` returns `(entries, accounts)` and, after 24 hours, deletes the person's entries (both tabs), then the person. `createAccount` with the request ID of a removed person gives 400. All repeatable, no request ID.
- `renameCategory(name, newName)`: 400 when the new key belongs to another category or the old name is missing (unless the new one exists: a repeat returns it). Rewrites every entry with the old key (Transactions and the entry bin) with `withCategory`, keeps `updated_at`, then saves the list with the same `last_used_at`. Entries first, so a crash in between is finished by a retry.
- Categories: entries store the name. `resolveCategory` matches by `categoryKey` and shows the list's spelling; a name not in the list is "deleted". A new entry must pick a name from the list (or none); an edit may keep its old deleted name unchanged. Saving with a category, or adding it, sets `last_used_at` to now. `listCategories` sorts newest first. `createCategory` keeps an existing spelling; `deleteCategory` of a missing name is not an error.
- Category totals (`categoryTotals`): named groups first, biggest (sent + received) first, then by name; then "No category"; then "Deleted category". Sent and received apart. With a period (month or range), the totals count only that period's dated entries; with all months they also count undated ones. Undated entries are always listed apart.
- `test/fixtures/balance_cases.json` holds the shared cases (deltas, balances, category totals); the TypeScript server must pass them later.
- `loseNextReply` (local test aid): saves the write, then throws `noReply`.
- Remove / restore (`deleteTransaction`, `listDeletedTransactions`, `restoreTransaction`). No request ID: repeating has the same effect. A removed entry moves to `local.deleted` as a `DeletedRecord` (`entry`, `deleted_at`, `deleted_by`). Delete saves the bin first, then the entries; restore adds the entry if it is missing, then removes it from the bin, so a crash never loses a row. `_openBin()` drops records older than 24 hours on every bin call. Expired → restore gives 400. Reset sample data empties the bin.
- `LocalStore.open()` runs `upgrade()`: if `local.schema` is not `2`, it runs `resetData()` (sample data back), removes the old `local.amount_unit` key, and sets the schema. The session is kept. Tests that build `LocalStore(prefs)` directly skip it, so repository tests use `LocalStore.open()`.

## ViewModel rules

- Never calculates balances or totals. After a save it shows `balanceMinor` from the reply, then reloads the list and the history.
- One `PendingWrite` (request + request ID). Requests: `AddAccountRequest`, `RenameAccountRequest`, `DeleteAccountRequest`, `RestoreAccountRequest`, `SaveEntryRequest`, `EditEntryRequest`, `DeleteEntryRequest`, `RestoreEntryRequest`. Same request again or `retry()` reuses the ID. `noReply` keeps it (Retry button). 400/403 drop it (next try gets a new ID). 401 clears and signs out.
- `clear()` bumps a generation counter so late replies after sign-out are ignored. It also empties categories and the bin.
- Errors are codes, never text: `LedgerProblem {forbidden, invalidInput, noReply, unexpected}` and `AuthProblem {missingFields, wrongLogin, failed}`. Views turn them into text with `l10n.ledgerProblem()` / `l10n.authProblem()` (`views/widgets/l10n.dart`). Server messages are not shown.
- Categories: `loadCategories()`, `addCategory(name)` (returns the saved `Category`), `deleteCategory(name)`. Errors in `categoryError`, apart from the write errors. A category change reloads the list and the history. Any successful write reloads categories when they were loaded (saving moves one to the top).
- `loadDeleted()` fills `deleted` and `deletedPeople` (both calls at once with `Future.wait`; null until loaded); a successful write reloads them when they were loaded. A removed person is taken out of `accountList` at once; if it was the open person, the history and period are cleared (`_closeAccount`).
- `renameCategory(name, newName)` goes through `_changeCategories`, like add and delete; a category change also reloads Recently deleted when it was loaded.
- Period: `month` or `range` (`DateRange = ({String from, String to})`), never both. `setMonth` clears the range, `setRange` clears the month, `showAllPeriods()`. Opening another person or `clear()` resets both.
- `saveEntry(draft, onSaved:)` and `retry(onSaved:)` hand back the saved `LedgerEntry` (only for the current generation). Settle uses it for Undo.

## Views

- `SettingsButton` (gear, key `settings`) is on sign-in, dashboard, and access denied. With a ledger (dashboard only) it also shows "Your data": **Categories** (key `open-categories`) and **Recently deleted** (key `recently-deleted`).
- Entry form: `SegmentedButton<EntryKind>` key `kind`; `amount`; `date` + `clear-date`; `DropdownButton<String>` key `category` (value `''` = none; a value not in the list shows as "Deleted category"); `new-category` button (opens `showNewCategoryDialog`, keys `category-name`, `add-category`); `note`; `save`; `retry`. On open it calls `discardPending` and `loadCategories`. A new entry's date defaults to today.
- Account screen: keys `balance`, `send`, `receive`, `settle` (only when the balance is not 0), `person-menu` with `edit-person` and `remove-person`. If the person is not in a loaded list, it says "This person is not in the list any more."
- Person dialogs (`widgets/person_dialog.dart`): `showAddPersonDialog` and `showRenamePersonDialog` share one dialog (field `account-name`, button `save-person`, max 100 characters). Remove flow (`widgets/person_actions.dart`): confirm, `popUntil(isFirst)`, then `runWithFeedback` with Undo (`restoreAccount`). `runWithFeedback` in `entry_actions.dart` is public for this. Latest 5 = dated + undated, sorted by the entry order. Section header has the sort button and Full history.
- Settle (`SettleButton` + `settleBalance` in `entry_actions.dart`): saves `received` when the balance is positive, else `sent`, full amount, today, no category. Snackbar "Recorded: … Settled." with Undo (`deleteEntry` of the saved entry, then "Settle undone."). A lost reply shows Retry (`ledger.retry(onSaved:)`). It does not call `discardPending`, so the same draft keeps its request ID. Disabled while `ledger.saving`. Dashboard key `settle-<accountId>`; a settled line shows the chevron.
- Entry tile (`entry_tile.dart`): title "You sent Kim · Category", subtitle "date · note", trailing amount + ⋮ (tooltip "More") with **Edit this entry** and **Remove this entry**.
- Entry actions in `views/widgets/entry_actions.dart`: `confirmDialog`, `confirmAndRemove` (red confirm button, snackbar with Undo, `persist: false` + 8 s, because a SnackBar with an action stays open by default in material_ui), `restoreRemovedEntry`.
- History: period dropdown key `month` (values `''` = all, `YYYY-MM`, `range` with item key `date-range`); `change-range` button when a range is set. The range picker starts at the chosen range, else the chosen month, else the 1st of this month to today. "By category" tiles key `total-<group>-<name>`. Dated entries follow the entry order; undated ones are newest added first.
- Sort button (`EntryOrderButton`, key `sort`, items `sort-<order>`): hidden when there is no `SettingsScope`.
- Date pickers use `pickerLimits(dates)` (2000-01-01 to 5 years ahead, widened to include the given dates), so an old or far entry date never trips the picker's assertion.
- `BalanceLabel` shows the short text (no name): "Owes you N" / "You owe N" / "Settled"; colors: > 0 `onSurface`, < 0 `error`, 0 `onSurfaceVariant`. `balanceText(..., name:)` with a name gives the full sentence for dialogs.
- Categories page: FAB key `new-category`; tiles `category-<name>` (tap = rename) with `rename-category-<name>` and `delete-category-<name>`. The category dialog adds or renames (button `add-category` or `save-category`); it checks a taken name against the loaded list first and says "There is already a category called …".
- Recently deleted: "People" section (tiles `deleted-person-<id>`: short balance · N entries, time left, Restore), then entries.
- `recently_deleted_view.dart`: time left = `expiresAt - now`, "N hours left" (rounded up) or "Less than 1 hour left"; hides items already past `expiresAt`.

## Language and amounts

- `SettingsViewModel` + `SettingsStore` (keys `settings.language`, `en` or `id`; `settings.show_cents`, bool, default false; `settings.theme`, `AppTheme` name, default `system`; `settings.entry_order`, `EntryOrder` name, default `newestDate`; unknown names fall back to the default). Switch key `show-cents`; theme tiles `theme-<name>`. `SettingsScope` (InheritedWidget in `MaterialApp.builder`, around `AmountSettings`) gives screens `context.entryOrder`. Null = follow the device (other languages get English). Reset sample data does not touch it.
- Amounts on screen: `context.amounts` (`AmountFormat` in `views/widgets/amount_format.dart`): `format` (cents or floor, by setting), `formatTyped` (preview), `toInput` (field text, locale decimal separator, no grouping), `AmountFormat.parse` (static). The setting reaches every screen through the `AmountSettings` InheritedWidget in `MaterialApp.builder`.
- Text helpers: `context.l10n`, `l10n.formatDate/formatMonth` (intl, follow the language), `balanceText(l10n, amounts, balance, name:)`, `entryTitle`, `kindChoice`, `entryEffect`, `l10n.categoryOf(item)`.
- Indonesian word choices: entry = "transaksi", balance = "saldo", settle = "Lunasi", settled = "Lunas", theme = "Tema", ocean = "Samudra", sort = "Urutkan", remove = "Hapus", recently deleted = "Baru dihapus", restore = "Pulihkan", undo = "Urungkan". "Saya kirim ke {name}" / "{name} kirim ke saya"; "{name} berutang {amount} kepada Anda" / "Anda berutang {amount} kepada {name}".

## Labels

- Under a name (main screen, person screen): "Owes you N" (>0, normal color), "You owe N" (<0, red), "Settled" (gray). Alone (dialogs): "Mom owes you N", "You owe Mom N".
- Amounts: thousands separators by language, no currency symbol (currency not confirmed yet). Cents shown only when "Show cents" is on.
- "Date not recorded" when the date is blank.

## Test users (`sample_data.dart`)

owner@test.local / owner123 (Rik, the owner, `user-owner`); other@test.local / other123 (Alex, not the owner, `user-other`). Sample people: Mom, Dad, Rina, Sam. Sample categories (newest first): Pay back, Groceries, Bills, Transport. Balances: Mom +400,000, Dad +250,000, Rina −200,000, Sam 0.
