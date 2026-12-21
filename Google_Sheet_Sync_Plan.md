# Google Sheet Sync Plan

A plan for a new session: connect MyExpenses to the user's own Google Sheet.
The app copies every change to the Sheet (**mirror**) and can load all data back from it on a new device (**restore**).

Read this whole file first. Then read `MyExpenses/memory-bank/` (mainly `activeContext.md` and `systemPatterns.md`) and `Local_First_Plan.md`.

---

## 0. Start here: ask the user first

**Do not write code that needs the Sheet, and do not guess its values.** The first thing to do in the new session is to ask the user the questions below (use `AskUserQuestion` where it fits, plain text for links). The user prepared these items before the session (see section 12).

1. **Google account type.** A personal Gmail account, or a work / Google Workspace account?
   A Workspace admin can block "Anyone" access for web apps. Then the app cannot reach the script. If it is a Workspace account, ask whether "Anyone" shows up in the deploy dialog.
2. **The Sheet.** Did they make a new empty Sheet? Its name and its link (`https://docs.google.com/spreadsheets/d/<id>/edit`). Is **General access** set to **Restricted**?
3. **Test Sheet or live Sheet.** Start with a test Sheet (recommended), or go straight to the real one?
4. **Currency.** Amounts are stored in cents (`amount_minor`). Which currency is it (for example IDR)? The plan uses it only for the readable `amount` column.
5. **Time zone** for the readable columns in the Sheet (for example `Asia/Jakarta`). Saved data stays in UTC either way.
6. **Which devices** will sync: the web app on this PC, the Android phone (Samsung Galaxy A56), or both?
7. **Data on the first connect.** Which data is the "real" data now: the data on the phone, in the browser, or none yet (start empty)? This decides the first push (see section 5.4).
8. **Hand edits.** Will they ever edit the Sheet by hand? (The plan says: the Sheet is a copy. Hand edits are overwritten on the next push, unless they **Restore from Sheet** first. Confirm this is fine.)

Steps that only the user can do (in their browser, signed in to Google) are in section 4. Write them as clear, numbered steps and wait for the user to say "done". Ask the user for the web app link and the secret key only after section 4 is done. They type them into the app themselves; the session needs them only for the `curl` checks in section 8.2, and only if the user agrees to share them.

---

### Answers (2026-12-20)

- **Sheet:** a new, empty Sheet is ready. Start with it as the test Sheet.
- **Currency and time zone:** IDR, `Asia/Jakarta`.
- **Devices:** only the browser on the PC. The phone comes later, so the Android parts (section 7 step 2, the APK) are not needed for the first version.
- **Real data:** in another Sheet on the user's Google Drive, not in the app. It must be imported; the sync does not read that Sheet. Never put the script in it.
- **Hand edits:** the Sheet is only a copy. Confirmed.
- **Not asked yet:** the account type (personal Gmail or work).

**Status (2026-12-22):** steps 1 to 7 of section 9 are done on the branch `google-sheet-sync` (no APK yet). Next: section 8.3 with the user, then the import of `Yolo.xlsx`.

**Built differently from this plan:**

- After a lost reply the app asks with `ping` what was saved, and then sends a new push. Sending the same `pushId` again (section 5.3) would drop changes made in the meantime.
- `reorderDay` also counts as a change (missing in section 2.3).
- **Start empty** ends the connection too, not only **Reset sample data**.
- The app never uses `force`. A replace sends the revision the user just saw, so a change in between gives a conflict and is not lost.
- An empty Sheet is never loaded over the device's data.
- The sync state is one JSON text, `sync.state`. `LocalStore` runs its writes and reloads one after another.

---

## 1. Decisions already made (do not ask again)

From `memory-bank/activeContext.md`, round 8:

- Connect with an **Apps Script web app link** plus a **secret key**. Not with a service account, not with Supabase, not with Google Sign-In in the app.
- Sync means **mirror + restore**.
- The UI is already there: **Settings → Google Sheet** (`lib/views/google_sheet_view.dart`) with the link field, the secret key field, **Save link**, **Remove link**, **Sync now**, and **Restore from Sheet**. Today the buttons only say "not available yet". The link check `isSheetLink()` in `lib/view_models/settings_view_model.dart` is done and tested.
- The link and key are saved on the device by `SettingsStore` (`settings.sheet_link`, `settings.sheet_key`).
- The user said: "please ask first if there's uncertainty". Follow that.

The later Supabase plan (`Family_Expense_App_Plan.md`, service account and `ledger` Edge Function) is **not** part of this work. Keep the local repository as the app's server.

---

## 2. How sync works (the design)

### 2.1 The main idea: a full copy with a revision number

The device stays the place where the app works. It does not wait for Google. After a change, the app sends a **full copy** (snapshot) of all its data to the script. The script replaces the rows in each tab.

Why a full copy and not each single change:

- The data is small (one person's family expenses: hundreds or a few thousand rows). A full copy of 5,000 entries is about 1.5 MB of JSON. Apps Script accepts that.
- It is simple. The Sheet is always the same as the device. There is no list of changes that can go wrong or get out of order.
- Every rule (balances, categories, 24 hours delete) stays in `LocalLedgerRepository`. The script does not copy the rules. It only stores rows and checks their shape.

**Revision number:** The Sheet keeps a number in a `Meta` tab. Each successful push adds 1. The device remembers the revision it last pushed or pulled. A push says "I start from revision N". If the Sheet is not at N (another device pushed meanwhile), the script refuses with `conflict`. Then the user chooses: **Restore from Sheet** (take the Sheet's data) or **Replace the Sheet** (keep this device's data). Nothing is merged. This is a known limit (section 10).

### 2.2 The parts

```
Views ──► LedgerViewModel ──► SyncedLedgerRepository (new, wraps the local one)
                                   │         │
                                   │         └─► after each successful write: SheetSyncService.changed()
                                   ▼
                         LocalLedgerRepository (unchanged rules) ──► LocalStore (shared_preferences)
                                                                          ▲
SheetSyncService (new) ── exportSnapshot / replaceAll ────────────────────┘
      │
      └─► SheetClient (new, HTTP) ──► Apps Script web app (doPost) ──► the Google Sheet
SyncViewModel (new) ◄── state for the Google Sheet page and a small status icon
```

- `SyncedLedgerRepository` implements `LedgerRepository`. It passes every call to the local repository. After a **write** action succeeds, it tells the sync service. Read actions (`list*`, `search*`, `getReport`) pass through only. This keeps the rules and the ViewModels unchanged.
- `SheetSyncService` waits a short time (debounce: about 3 seconds after the last change), then pushes once. Many quick changes give one push.
- If there is no link saved, or the device has not done its first connect yet (section 5.4), nothing is sent.

### 2.3 What counts as a write

`createAccount`, `updateAccount`, `deleteAccount`, `restoreAccount`, `createTransaction`, `updateTransaction`, `deleteTransaction`, `restoreTransaction`, `createCategory`, `renameCategory`, `deleteCategory`.

Also: the cleanup that deletes "recently deleted" rows after 24 hours (inside `LocalLedgerRepository`, around line 839-883) changes the store during a **read**. Simple answer: the snapshot always reads the store fresh, so the next push carries it. Do not push only because of the cleanup.

A write that throws (`LedgerException`) is not a change. A write with a lost reply (`noReply`, the test tool `loseNextReply`) **is** saved locally, so mark it as a change too: on `noReply`, still call `changed()`.

---

## 3. The Google Sheet layout

Tabs, made by the script on the first push if they are missing (the user only makes an empty Sheet). Row 1 is the header. The column names match `Family_Expense_App_Plan.md` section 4 and the JSON keys in the models.

| Tab | Columns (in this order) | From |
|---|---|---|
| `Accounts` | `id`, `display_name` | `TrackedAccount.toJson()` |
| `Transactions` | `id`, `account_id`, `kind`, `amount_minor`, `balance_delta_minor`, `occurred_on`, `recorded_at`, `recorded_by`, `updated_at`, `updated_by`, `category`, `detail`, `source_ref`, `position`, `settlement`, `amount` | `LedgerEntry.toJson()` |
| `Categories` | `name`, `last_used_at` | `Category.toJson()` |
| `Deleted` | the `Transactions` columns (without `amount`), then `deleted_at`, `deleted_by`, `amount` | `DeletedRecord.toJson()` (flatten `entry`) |
| `Deleted accounts` | `id`, `display_name`, `deleted_at`, `deleted_by` | `DeletedAccountRecord.toJson()` (flatten `account`) |
| `Meta` | `key`, `value` rows: `schema` (`1`), `revision`, `pushed_at` (UTC), `pushed_by_device`, `last_push_id`, `app_schema` (`2`, as `LocalStore._schema`), `state` (`writing` during a push, then `ok`) | the script |

Rules for the script when it writes:

- **Format text columns as plain text** (`setNumberFormat('@')`) before writing. Otherwise Sheets turns `2026-11-30` into a date, an ID such as `0012` into a number, and a note like `=1+1` into a formula. Only `amount_minor`, `balance_delta_minor`, `position` and `amount` are numbers. `position` (the place of an entry inside its day, set by drag and drop) is a whole number or empty; `toJson()` leaves it out when it is empty, so write an empty cell for a missing key. `settlement` (the entry was made with **Settle**) works the same way: `true` or empty.
- A text that starts with `=`, `+` or `'` gets an invisible character (U+200B) in front, so Sheets cannot read it as a formula. `pull` takes it away again.
- `amount` is **read-only help for people**: `amount_minor / 100`, with the currency format from section 0. The app never reads it. Restore ignores it, and also ignores any extra column the user adds at the right end.
- Write each tab with **one** `getRange(...).setValues(rows)` call, after `clearContents()` below the header. One call per tab is fast and keeps the quota low. Do not write cell by cell.
- Empty values (`null`) are written as an empty cell, and an empty cell is read back as `null`.
- Freeze row 1. Do not touch other tabs the user may add (for example their own summary with formulas).

---

## 4. Steps only the user can do (write these for the user, wait for "done")

Give the user these steps as a short numbered list, in B2-level English. You cannot do them: they need the user's Google account.

1. Open the Sheet from section 0. Click **Extensions → Apps Script**. A script editor opens; it is bound to this Sheet.
2. Delete what is in `Code.gs`. Paste the content of `PJ/sheet_script/Code.gs` (you write it, section 6). Click **Save**.
3. Click **Project Settings** (gear icon). Turn on **Show "appsscript.json" manifest file**. Paste `PJ/sheet_script/appsscript.json`. Set the time zone from section 0.
4. Still in **Project Settings → Script Properties**: add the property `SYNC_KEY`. As the value, make a long random key (at least 32 characters). Give them a way to make one, for example `openssl rand -base64 32` in WSL. They keep it; they type it into the app later.
5. Run the function `setup` once from the editor (choose it in the list at the top, then **Run**). Google asks for permission: the account must allow the script to see and change **this** spreadsheet. On "Google hasn't verified this app", click **Advanced → Go to (project name)**. This is normal for your own script.
6. Click **Deploy → New deployment**. Type: **Web app**. **Execute as: Me**. **Who has access: Anyone**. Click **Deploy** and copy the **Web app URL** (ends with `/exec`).
   - "Anyone" is needed because the app does not sign in to Google. The secret key protects the data. Explain this to the user.
7. In MyExpenses: **Settings → Google Sheet**. Paste the URL and the key. Click **Save link**. Then follow the first-connect question (section 5.4).

Later changes to `Code.gs` need **Deploy → Manage deployments → Edit (pencil) → Version: New version → Deploy**. This keeps the same URL. A **New deployment** would make a new URL. Tell the user this whenever you change the script.

---

## 5. The API between the app and the script

### 5.1 Transport rules (important, easy to get wrong)

- One endpoint: `POST <web app URL>` with the body as JSON text.
- **Header: `Content-Type: text/plain;charset=utf-8`. No other custom headers.** With `application/json` or any custom header, the browser first sends an `OPTIONS` request (CORS preflight). Apps Script cannot answer it, and the web app fails with a CORS error. `text/plain` is a "simple request" and has no preflight.
- The secret key goes **in the body**, never in the URL (URLs end up in logs and browser history).
- Apps Script answers a POST with a **302 redirect** to `script.googleusercontent.com`. The real JSON is there.
  - **Web:** the browser follows it by itself. Nothing to do.
  - **Android (dart:io):** a POST does not follow redirects by itself. Send the POST with `followRedirects = false` (use `http.Request`), read the `location` header of the 302, then send a **GET** to that URL. Put this in `SheetClient`, behind `kIsWeb`. Test it with `MockClient`.
- Apps Script always answers with HTTP 200 (it cannot set other codes). Errors come in the JSON: `{"ok": false, "error": {"code": "...", "message": "..."}}`.
- If the reply is HTML and not JSON (for example a Google sign-in page, or "Script function not found"), treat it as `setup` error: "The link does not point to the MyExpenses script, or the deployment is not set to Anyone."
- Timeout: 30 seconds per request (the script can be slow on its first call, a "cold start").

### 5.2 Requests and replies

Every request: `{"key": "<secret>", "action": "<name>", "deviceId": "<uuid>", ...}`.

| Action | Extra fields | Reply when ok |
|---|---|---|
| `ping` | none | `{ok, revision, pushedAt, lastPushId, counts: {accounts, transactions, categories, deleted, deletedAccounts}, complete, scriptVersion}` (`revision` is `0` for an empty Sheet) |
| `pull` | none | `{ok, revision, snapshot}` |
| `push` | `baseRevision`, `pushId` (uuid), `force` (bool), `snapshot` | `{ok, revision}` (the new revision) |

`snapshot` is:

```json
{
  "appSchema": "2",
  "accounts": [ {"id": "...", "display_name": "..."} ],
  "transactions": [ { ...LedgerEntry.toJson() } ],
  "categories": [ {"name": "...", "last_used_at": "..."} ],
  "deleted": [ { ...DeletedRecord.toJson() } ],
  "deletedAccounts": [ { ...DeletedAccountRecord.toJson() } ]
}
```

Error codes, and how the app maps them:

| Code | When | App |
|---|---|---|
| `bad_key` | the key is wrong or missing | "The secret key does not match the script." Stop auto sync until the user saves the link again. |
| `conflict` | `baseRevision` is not the Sheet's revision, and `force` is false | Conflict dialog (section 5.5) |
| `invalid` | the snapshot shape is wrong (the script checks it) | Show the message. This is a bug in the app: log it. |
| `incomplete` | `pull` only: the last push stopped halfway (`state` is `writing`) | Change nothing. Say: sync again from the device that has the data |
| `internal` | an unexpected error in the script (details only in the script's own log) | Show the message; try again later (back-off) |
| `busy` | the lock was not free in 20 s (shorter than the app's 30 s timeout) | Try again later (back-off) |
| `setup` | tabs or `SYNC_KEY` missing, or the reply is not JSON | "Finish the script setup" + the message |
| no reply | timeout, offline | Keep "changes waiting"; try again later |

### 5.3 Safe retry of a push (the lost reply)

A push can be saved in the Sheet while the reply is lost (the phone goes offline). The next push would then get `conflict`, which is wrong. To avoid that:

- Each push has a new `pushId`. The script saves it as `last_push_id` in `Meta`.
- When the reply is lost, the app keeps the same `pushId` and the same `baseRevision` and sends again (same as the request ID rule in the rest of the app).
- The script: if `pushId == last_push_id`, it does not write again and returns `{ok, revision}` (the current one).
- After a restart with a waiting push, the app first calls `ping`: if `lastPushId` is its own waiting `pushId`, the push was saved; take that revision.

### 5.4 The first connect on a device (protects real data)

A new device (or a new browser) starts with the **sample data** (`sample_data.dart`). If it pushed by itself, it would replace the real data in the Sheet with sample data. So:

- The device has a saved revision (`sync.revision`) only after a successful pull or push. While it has none, **auto sync is off**.
- After **Save link**, the app calls `ping`.
  - **Sheet empty** (`revision` 0 and no rows): ask "Copy this device's data to the Sheet?" → push with `baseRevision: 0`.
  - **Sheet has data:** ask with two choices. **Load from Sheet (recommended)**: pull and replace the device data. **Replace the Sheet with this device's data**: a second confirm that names the counts ("The Sheet has 3 people and 120 entries. They will be replaced."), then push with `force: true`.
  - Cancel: link saved, auto sync stays off. The page says so.
- **Reset sample data** (local test tool) must clear `sync.revision` and the waiting state. Otherwise the next change would push sample data over the real data.
- **Remove link** clears the sync state too (keeps the device data).

### 5.5 Conflict

The dialog: "The Sheet was changed on another device since this device last synced." Choices:

1. **Load from Sheet**: pull. The changes on this device since the last sync are lost. Say this.
2. **Replace the Sheet**: push with `force: true`. The changes from the other device are lost. Say this.
3. **Not now**: auto sync stays paused, the page shows "Conflict". Ask again on **Sync now**.

Before a pull replaces the data, save the old data once in `sync.backup` (one JSON text) so a mistake can be undone by hand later. No UI for it in this plan (ask the user if they want an **Undo restore**).

### 5.6 Restore (pull) checks

Before `replaceAll`, check the whole snapshot. If one check fails, change nothing and show the tab and row ("Transactions row 14: amount_minor is not a whole number."):

- Each row parses with the existing `fromJson` (types, ISO dates, `kind` is `sent` or `received`).
- IDs are unique in each tab. Every `account_id` exists in `Accounts` or `Deleted accounts`.
- `amount_minor` is a positive whole number up to `maxAmountMinor`. `balance_delta_minor` is `+amount_minor` for `sent` and `-amount_minor` for `received` (use `balance_rules.dart`).
- `occurred_on` is empty or `isValidIsoDate`. Names follow `maxPersonNameLength`, `maxCategoryLength`, unique person names (`personNameKey`), unique category names (`categoryKey`).
- `appSchema` is `2`. A newer schema: "This Sheet was written by a newer app version."

Numbers come back from Sheets as JS numbers (doubles). They are exact up to 2^53, and `maxAmountMinor` is below that. On restore, accept `12.0` as `12`, refuse `12.5`.

---

## 6. The Apps Script (`PJ/sheet_script/`)

Files to add to the repo:

- `PJ/sheet_script/Code.gs`: the script.
- `PJ/sheet_script/appsscript.json`: `{"timeZone": "<from section 0>", "runtimeVersion": "V8", "exceptionLogging": "STACKDRIVER", "oauthScopes": ["https://www.googleapis.com/auth/spreadsheets.currentonly"], "webapp": {"executeAs": "USER_DEPLOYING", "access": "ANYONE_ANONYMOUS"}}`. The scope `spreadsheets.currentonly` gives the script access to **only this Sheet**, not to all the user's files. Check that the script needs no other scope (no `UrlFetchApp`, no `DriveApp`).
- `PJ/sheet_script/README.md`: the steps from section 4, for the user.

What `Code.gs` must do:

- `doPost(e)`: parse `e.postData.contents`. Check `key` against `PropertiesService.getScriptProperties().getProperty('SYNC_KEY')`. Compare with a loop over all characters (do not stop at the first wrong one). Empty `SYNC_KEY` → `setup` error.
- `doGet(e)`: return `{ok: false, error: {code: "setup", message: "Use POST"}}`. Never return data on GET.
- Take `LockService.getScriptLock()` with `tryLock(20000)` for every action (so a pull never reads half a push). Release it in `finally`.
- `push`: check the snapshot shape (arrays, required keys, types). Refuse a field the script does not know (`invalid`), so a new app field is never lost without a word. Check the revision and `pushId` (section 5.3). Write all tabs (section 3). Then write `Meta` last (`revision + 1`, `pushed_at`, `pushed_by_device`, `last_push_id`). Call `SpreadsheetApp.flush()` before you release the lock.
- `pull`: read each tab with one `getDataRange().getValues()` call. Map the header names to keys (by name, not by position, so a moved column still works). Ignore unknown columns. Turn empty cells into `null`. Rebuild `deleted` (`entry` object + `deleted_at`, `deleted_by`) and `deletedAccounts`.
- `setup()`: run by hand once. Makes the tabs and headers if missing, `Meta` with `revision` 0. Checks `SYNC_KEY` is set.
- Reply with `ContentService.createTextOutput(JSON.stringify(obj)).setMimeType(ContentService.MimeType.JSON)`.
- Catch every error. Reply `{ok: false, error: {code, message}}`. Never put the key or row data in the message.
- A constant `SCRIPT_VERSION` (for example `1`), returned by `ping`. The app shows a hint when the script is older than it expects.

Limits to know (check the current numbers on <https://developers.google.com/apps-script/guides/services/quotas> when you build): a run may take up to 6 minutes, and there is a daily total of script run time. With a 3 s debounce and one call per push, normal use is far below this. A Sheet holds up to 10 million cells: also far away.

---

## 7. The Flutter changes

Run everything from `PJ/MyExpenses`. Keep the code style of the project (see `memory-bank/systemPatterns.md`): `ChangeNotifier` ViewModels, views with `ListenableBuilder`, rules in the repository, short doc comments, strings in both ARB files.

1. **Package:** `flutter pub add http`. (Only `http`. No Google packages.)
2. **Android:** add `<uses-permission android:name="android.permission.INTERNET"/>` to `android/app/src/main/AndroidManifest.xml`. **Today only the debug and profile manifests have it**, so a release APK could not reach the internet at all.
3. **`lib/repositories/sync/sheet_snapshot.dart`:** the `SheetSnapshot` class (the five lists + `appSchema`), `toJson()`, `fromJson()` with the checks in section 5.6, and a `SnapshotException` with tab and row.
4. **`LocalStore`** (`lib/repositories/local/local_store.dart`):
   - `SheetSnapshot exportSnapshot()`: reads all five lists. Call `reload()` first (the two-tab fix from round 9).
   - `Future<void> replaceAll(SheetSnapshot s)`: writes the five lists. Keeps the session and `local.schema`.
   - Sync state keys, per device: `sync.device_id` (uuid, made once), `sync.revision` (int or none), `sync.pending` (bool), `sync.pending_push_id`, `sync.pending_base_revision`, `sync.last_ok_at`, `sync.last_error`, `sync.paused_reason` (`none`, `first_connect`, `conflict`, `bad_key`), `sync.backup`.
   - `resetData()` also clears `sync.revision` and the pending keys (section 5.4).
5. **`lib/repositories/sync/sheet_client.dart`:** `SheetClient` with `ping`, `pull`, `push`. Takes an `http.Client` (so tests pass a `MockClient`) and the link + key. Handles section 5.1 (text/plain, the 302 on Android, timeout, HTML reply). Throws `SheetSyncException(code, message)`.
6. **`lib/repositories/sync/sheet_sync_service.dart`:** `SheetSyncService`:
   - `changed()`: sets `sync.pending`, starts the 3 s timer.
   - `syncNow()`: push now, if allowed.
   - `connect()`: the first-connect flow (section 5.4). Returns what the UI must ask.
   - `restore()`: pull, check, save `sync.backup`, `replaceAll`, set `sync.revision`, clear pending.
   - `replaceSheet()`: push with `force: true`.
   - Only one request at a time. A change during a push starts one more push after it.
   - Retry after a failure with back-off: 10 s, 30 s, 2 min, 5 min, then stay at 5 min. Also try when the app comes back to the front (`AppLifecycleListener`, `resumed`) and when it starts with `sync.pending` set.
   - No push while `paused_reason` is not `none`.
7. **`lib/repositories/sync/synced_ledger_repository.dart`:** `SyncedLedgerRepository implements LedgerRepository` (section 2.2 and 2.3).
8. **`lib/view_models/sync_view_model.dart`:** `SyncViewModel extends ChangeNotifier`. State: `off` (no link), `needsConnect`, `idle` (all saved), `waiting` (changes not sent yet), `syncing`, `error` (with a message), `conflict`. Plus `lastOkAt`. Methods call the service. After a restore, call the ledger ViewModel to reload everything (it has `_reloadAll`; add a public `reloadAll()` if needed).
9. **`main.dart`:** in local mode, wrap: `ledgerRepository = SyncedLedgerRepository(localLedger, sync)`. Make the service with the store and the settings. When the user saves or removes the link in `SettingsViewModel`, the service must know (pass a callback, or let `SyncViewModel` listen to `SettingsViewModel`).
10. **`GoogleSheetView`:** turn the buttons on:
    - Status line: "Not connected", "All changes saved to the Sheet · 14:05", "3 changes waiting", "Syncing…", the error message, "Conflict".
    - **Save link** runs `connect()` and shows the dialogs from section 5.4.
    - **Sync now** pushes. **Restore from Sheet** asks first ("This replaces all data on this device with the data from the Sheet."), then pulls.
    - New text for `googleSheetIntro`: say that the Sheet is a copy, hand edits are overwritten unless restored first, and the link plus key let anyone with them read the data, so keep them private.
    - Remove the "not available yet" strings that are no longer used.
11. **Small status icon** on the main screen app bar (a cloud: done / waiting / error). Tap opens the Google Sheet page. Only when a link is saved. Ask the user if they want it; if they do not answer, build it, because without it an error stays unseen.
12. **Strings:** every new text in `lib/l10n/app_en.arb` **and** `lib/l10n/app_id.arb` (English and Indonesian only), then `flutter gen-l10n` (or the build does it). Keep messages short; the app's style is "Saved: You sent Dad, 50,000.".

Do not change `LocalLedgerRepository` rules, and do not change `LedgerRepository` for sync.

---

## 8. Tests

### 8.1 Automated (must pass before you say "done")

Keep the old 157 tests passing and `flutter analyze` clean. New tests:

- `test/sheet_snapshot_test.dart`: round trip `toJson` → `fromJson`; every refusal in section 5.6 with its tab and row; `12.0` accepted, `12.5` refused; extra unknown keys ignored.
- `test/sheet_client_test.dart` with `MockClient` (`package:http/testing.dart`): sends `text/plain` and no other header; key in body, not in URL; follows a 302 with a GET (the Android path); maps every error code; HTML reply → `setup`; timeout → no reply.
- `test/sheet_sync_service_test.dart` with a **fake script** (a small Dart class that keeps tabs, revision and `last_push_id` like `Code.gs`): push then pull gives the same data; debounce (5 quick changes → 1 push; use `fakeAsync`); conflict; lost reply then retry with the same `pushId` → no conflict and one revision step; restart with a waiting push → `ping` finds it; first connect on an empty Sheet and on a full Sheet; no auto push before the first connect; **Reset sample data** clears the revision; `bad_key` pauses; back-off timings.
- `test/synced_ledger_repository_test.dart`: every write action in section 2.3 calls `changed()`, reads do not, a refused write does not, a `noReply` write does.
- `test/app_flow_test.dart`: add a flow through the real Google Sheet page with the fake script: save link → first-connect dialog → change an entry → status shows waiting then saved; conflict dialog; restore replaces the data on the screen. Also at 360 px in Indonesian, as the other flows do.

### 8.2 Script checks with `curl` (only with the user's link and key, and only if they agree)

`curl -L` follows the 302 with a GET, which is what Apps Script needs:

```bash
curl -sL -H 'Content-Type: text/plain;charset=utf-8' \
  --data '{"key":"<KEY>","action":"ping","deviceId":"curl-test"}' '<WEB_APP_URL>'
```

Check: wrong key → `bad_key`; `ping` on the empty test Sheet → revision 0; a small push → revision 1 and the rows look right in the Sheet (dates as text, `amount` readable); the same push again with the same `pushId` → still revision 1; a push with an old `baseRevision` → `conflict`; `pull` → the same data.

Put the key in a file in the session scratchpad (not in the repo, not in the shell history). Delete it at the end.

### 8.3 By hand in the real app (with the user)

| Check | Expected |
|---|---|
| Save the link on the browser, empty test Sheet. | "Copy this device's data?" → yes. The tabs fill. Status "All changes saved". |
| Add an entry. | About 3 s later it is a new row in `Transactions`. `Meta.revision` goes up by 1. |
| Five quick changes. | One push (revision +1). |
| Remove an entry, then Undo. | It moves to `Deleted`, then back. |
| Turn off the network (DevTools → Offline), add an entry. | "1 change waiting". Network back on: it is sent. |
| Phone: install the new APK, save the same link. | "The Sheet has data" → **Load from Sheet**. The phone shows the same people and balances. |
| Change on the phone, then change on the browser without restore. | Browser gets the conflict dialog. Both choices work as described. |
| Edit a cell by hand in the Sheet, then **Restore from Sheet**. | The app shows the hand edit. A broken value (for example text in `amount_minor`) is refused with tab and row, and nothing changes. |
| Wrong key in the app. | "The secret key does not match the script." Auto sync stops. |
| **Reset sample data**, then add an entry. | No push. The page asks to connect again. |
| Release APK (`flutter build apk --release --target-platform android-arm64`). | Sync works (proves the INTERNET permission). |

---

## 9. Order of work

1. Section 0: ask the user. Wait for the answers.
2. Write `sheet_script/` (section 6) and its README. Run the fake-script tests' shape against it in your head: the fake and `Code.gs` must answer the same way.
3. Give the user section 4. Wait for "done" and the link.
4. With the user's OK, run the `curl` checks (section 8.2) on the **test** Sheet.
5. Flutter: steps 1-9 of section 7, with the tests of section 8.1 (test first where it fits, as in the earlier rounds).
6. UI: steps 10-12, then the app flow tests.
7. `flutter analyze`, `flutter test`, `flutter build web`, release APK (arm64, with the memory limits in `android/gradle.properties`).
8. Run the web app on port 8080 and do section 8.3 with the user.
9. Update `README.md` (MyExpenses and PJ) and the memory bank (`progress.md`, `activeContext.md`, `systemPatterns.md`, `techContext.md`). Ask the user before you commit or push.
10. When the user is happy with the test Sheet: repeat section 4 for the live Sheet (or point the same script at it), first connect from the device with the real data.

---

## 10. Known limits (tell the user)

- **No merge.** Two devices that change data while apart give a conflict, and one side's changes are lost by the user's choice. For one person this is rare. A later step could merge by row ID and `updated_at`.
- **The Sheet is a copy.** Hand edits are overwritten on the next push unless the user restores first.
- **The key is stored as plain text** on the device (shared_preferences), like the link. Anyone with the link **and** the key can read and replace the data. If one leaks: change `SYNC_KEY` in Script Properties and save the new key in the app.
- **Speed.** Each push sends all data. With many thousands of entries it gets slow (a few seconds). Then switch to sending only changed rows.
- **Old workbook import** (`Yolo.xlsx`) is still a separate later step.

## 11. Out of scope

Supabase, Firebase Hosting, Google Sign-In, a service account, the `server/` folder, real-time updates from the Sheet to the app (the app reads the Sheet only on restore), repeating entries, sharing a summary.

## 12. What the user prepares before the session

The user was given this list. Check each item in section 0.

1. A Google account where they may deploy an Apps Script web app with access **Anyone** (a personal Gmail is safest).
2. A new, empty Google Sheet (for example **MyExpenses Test**), with General access **Restricted**, and its link.
3. A decision: test Sheet first, or the live Sheet.
4. The currency and the time zone.
5. Which devices will sync (browser, phone, or both), and which device has the real data now.
6. The phone, with the current APK, and a way to install a new APK (USB cable or cloud drive).
7. About 15 minutes in the browser, signed in to Google, for section 4 (paste the script, set the key, deploy).
8. A way to make and keep a long secret key (a password manager, or `openssl rand -base64 32` in WSL).
