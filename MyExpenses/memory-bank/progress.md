# Progress

## Plan steps (Local_First_Plan.md section 3)

- [x] 1. Install Flutter (3.50.1 in `~/development/flutter`).
- [x] 2. Create the project (`PJ/MyExpenses`, web + android, shared_preferences, uuid).
- [x] 3. Models and balance rules. `balance_rules_test.dart`: 20 tests pass.
- [x] 4. Local repositories. `local_ledger_repository_test.dart`: 18 tests pass.
- [x] 5. ViewModels. `ledger_view_model_test.dart`: 13 tests pass.
- [x] 6. Views. `app_flow_test.dart` walks section 4 through the real screens: passes.
- [x] 7. Web: `flutter build web` works. Checked in headless Windows Chrome with puppeteer (phone width): sign-in, dashboard, add account, entry form, account, history all render; no JS errors. Android: needs the SDK (user).
- [x] 8. Section 4 checks: all covered by tests (table below).
- [x] Git: 6 commits pushed to `origin/main` (2026-11-26). Desktop-width browser check also passed.

Total after the first round: 52 tests.

## Second round (2026-11-26, commit `9f05a61`)

- [x] Indonesian language + settings button (gear): `l10n_test.dart` (2), app flow "language" test.
- [x] Settle up, Fix this entry, category suggestions, amount preview: app flow test + view model tests (fix order and retry IDs, categories).
- [x] Sign-in: Enter moves on / signs in, eye button: app flow test.
- [x] Browser check in Indonesian at phone width (`scripts/check2.js`, shots in `shots-v2/`).

Total: 60 tests, `flutter analyze` clean.

## Third round (2026-11-26): remove one entry, restore within 24 hours

- [x] User asked: "remove a list from the data, and make a backup if I want to get it back in 1 days limit". Asked what "a list" means; user chose **one entry**.
- [x] Repository: `deleteTransaction`, `listDeletedTransactions`, `restoreTransaction` (6 repo tests + 3 in the "no session" test).
- [x] View model: `deleteEntry`, `restoreEntry`, `loadDeleted` (3 tests).
- [x] Views: "Remove this entry" in the ⋮ menu, confirm dialog, snackbar with Undo, "Recently deleted" screen (app flow test).
- [x] Browser check in Indonesian at phone width (`scripts/check3.js`, shots in `shots-v3/`): no JS errors.

Total: 70 tests, `flutter analyze` clean.

## Fourth round (2026-11-26): tools, cents, setup guide

- [x] Android SDK + JDK 21 installed in the home folder, PATH in `~/.bashrc` (user: "You can install the android sdk and the flutter").
- [x] Cents: amounts are whole cents now; "Show cents" switch in the settings (off = rounded down on screen, user's words: ".floor that value on the show if the settings is off"). One-time upgrade of old saved data (x100). Tests: `amount_format_test.dart` (5), repo cents group (3), app flow cents test.
- [x] `PJ/README.md`: setup guide for a new PC (user asked for it).

Total: 79 tests, `flutter analyze` clean.

## Fifth round (2026-11-26): the redesign

- [x] Plans updated first (both plan files), then built (user: "Have you update the plan? If so you can start build").
- [x] Two kinds only (`sent`, `received`), owner only, one account per person, edit in place, categories (one list, recent first, add and delete, "Deleted category"), history totals by category, one-time replace of old test data (`local.schema` = `2`).
- [x] Tests rewritten: `balance_rules_test.dart` + fixture (deltas, balances, category totals), `local_ledger_repository_test.dart`, `ledger_view_model_test.dart`, `app_flow_test.dart` (6 flows).

Total: 81 tests, `flutter analyze` clean.

## Sixth round (2026-11-27): sort, themes, date range, Settle

- [x] Sort order setting (`entry_order.dart`, `EntryOrderButton`), themes (`app_themes.dart`, Theme section in the gear), date range in history (`listTransactions` from/to, view model `setRange`), balance colors, one-tap Settle with Undo and Retry.
- [x] Tests: `entry_order_test.dart`, `settings_view_model_test.dart` (9 together), repo date range group (3), view model period group (3) + saved entry handed back, app flow: Settle (colors, lost reply, Undo), sort + date range, 360 px phone (long names, largest amounts, Indonesian), theme setting.
- [x] Web build with the memory guard.

Total: 101 tests, `flutter analyze` clean.

## Seventh round (2026-11-27): people and category changes

- [x] Server actions `updateAccount`, `deleteAccount`, `listDeletedAccounts`, `restoreAccount`, `renameCategory` (plans updated). Local store key `local.deleted_accounts`.
- [x] Views: person ⋮ menu (Edit name, Remove person), shared person name dialog, People in Recently deleted, rename in Categories, short balance text.
- [x] Tests: repo (rename person 2, remove person group 5, rename category 4), view model (people group 5, category rename 2), app flow (categories rename, people flow, phone width person menu in Indonesian).
- [x] Web build with the memory guard.

Total: 121 tests, `flutter analyze` clean.

## Eighth round (2026-11-30): totals, quick add, search, reports, Google Sheet page

- [x] Server actions `searchTransactions`, `getReport` (both plans updated); `report_rules.dart` (months, month and person totals, balance line, word match).
- [x] View models: `ReportViewModel`, `SearchViewModel` (owned by `LedgerViewModel`); Google Sheet link in `SettingsViewModel`.
- [x] Views: totals card, quick add, search, reports with 4 charts (`widgets/charts.dart`), Google Sheet page.
- [x] Tests: repo (search 6, reports 5, totals), `report_rules_test.dart` (4), view model (reports and search 6), settings (2), app flow (totals + quick add + search, reports, Google Sheet page, 360 px phone in Indonesian). The test app uses 30 Nov 2026 as today.
- [x] Web build with the memory guard; release APK rebuilt (arm64).

Total: 148 tests, `flutter analyze` clean.

## Round 10 (2026-12-08): hold and drag inside one day

- [x] Plan agreed in chat first (the user asked for the plan, then answered the open questions).
- [x] `LedgerEntry.position` (place inside its day, left out of JSON when null), `compareInDay`, `reorderDay` server action, `ReorderDayRequest`, History grouped by day with drag (`_DayList`), "Recently added" removed, `position` column added to `Google_Sheet_Sync_Plan.md`.
- [x] Tests: `entry_order_test.dart` (day order, groups, old `recentlyAdded` name), repo "order of a day" group (7 + access list), view model "order of a day" group (3), app flow "hold and drag an entry within its day".
- [x] Web build.

Total: 170 tests, `flutter analyze` clean.

## Round 11 (2026-12-14): Full history merged into the person screen

- [x] Person screen: period filter, totals by category, entries by day with drag, more days on scroll. `history_view.dart` → `widgets/history_sections.dart`.
- [x] Tests: app flow "entries: whole days fill the page, more show on scroll" (40 extra days for Mom, seeded through `local.transactions` + `local.schema`); flow tests no longer open Full history.
- [x] Web build. Old APK deleted (user's request).

Total: 171 tests, `flutter analyze` clean.

## Round 12 (2026-12-15): overnight check, 2 fixes, UI polish

- [x] Baseline on the new PC: analyze clean, 171 tests pass.
- [x] Browser walk of every feature (412 px, English and Indonesian, light/dark/ocean): all work, no JS errors.
- [x] Fix: note length (and UTF-16 limits on names, categories, search). Tests: `text_limit_test.dart` (6), app flow "a long note stops at what the server takes, and saves".
- [x] Fix: "Enter a name." in the person and category dialogs. Test: app flow "an empty name says …".
- [x] UI polish (themes, avatars, day headers, field borders from the theme).

Total: 179 tests, `flutter analyze` clean. Branch `overnight-review-2026-12-15`, not merged.

## Round 21 (2026-12-16): one branch, typeface, equal buttons

- [x] `overnight-review-2026-12-15` fast-forwarded to the QA branch (rounds 17/20 in)
- [x] IBM Plex Sans bundled (400, 500), OFL
- [x] "I sent X" / "X sent me" the same style and width
- [x] 226 tests, analyzer clean, browser walk OK at 412, 360, 1280 dark

## Round 20 (2026-12-16): three builds and the layout checker

- [x] Storage full message, Retry keeps the request ID. Tests: repo "storage" group (throws, refuses), view model, app flow "a full storage says so".
- [x] Start empty (flask menu). Tests: repo "start empty", app flow "start empty: every person, entry and category is deleted".
- [x] Settle above the largest entry: clear message. Test: app flow "settle a balance above the largest entry"; the 360 px test updated.
- [x] Touch targets 48 dp (dense menu fields, Dates field).
- [x] Layout checker: 8 screens × 2 languages, every screen and popup, keyboard open on phones.
- [x] Real Chrome at 7 sizes, no JS errors. Merged round 18.
- [x] Merged round 18 part 2; date dialog overflow and day size fixed (found by the layout checker). 225 tests.

Total: 225 tests, `flutter analyze` clean.
## Round 19 (2026-12-16): third unslop pass (polish)

- [x] Welcome names the situation, not a greeting
- [x] Date chips drawn like the I sent / sent me choice
- [x] Reports bar lists leave out a side that is 0
- [x] Chart labels in full figures
- [x] Balance line: only the chosen day's dot
- 196 tests pass, analyzer clean, checked at 412 light and dark

## Round 18 (2026-12-16): UX pass

- [x] Tap an entry to edit it (person screen, Search)
- [x] Entry form: Amount focused when the person is known or just picked; Enter / Done saves
- [x] Sign out moved into Settings ("Account", the email), asks first
- [x] Search box focused on open
- 185 tests pass, analyzer clean, checked in Chrome at 412
- [x] Date: Today / Yesterday / Other date; No date only in the calendar
- [x] Closing a changed entry form asks first
- [x] Undo after saving an edit
- [x] Amount shortcuts (50k, 200rb, 1,5jt) and a 000 button
- [x] Welcome card on an empty main screen
- [x] Checked dark (412) and wide (1280, light and dark)
- 196 tests pass, analyzer clean

## Round 17 (2026-12-16): QA review, 4 fixes

- [x] Baseline in a separate worktree (`TCFlut-qa`, branch `qa-review-2026-12-16`): analyze clean, 184 tests pass.
- [x] `PJ/QA_Test_Suite.md` (modules, 140 cases, validation, access, UI states, risks).
- [x] Fix: newer saved data is never wiped by an older build. Test: repo "data from a newer version is kept, not replaced".
- [x] Amounts with thousands groups; a fixed amount drops its error. Tests: `amount_format_test.dart` (1 new), app flow "amounts: thousands separators are read when they are clear".
- [x] Late, older list replies are dropped. Test: view model "an older reply that arrives last does not hide a newer one".
- [x] Sign-out in another tab ends this tab's session, with a message. Tests: repo "a sign-out in another tab ends the session in this tab", app flow "a sign-out in another tab: the next action asks to sign in".
- [x] Plans updated (both files), web release build.

Total: 190 tests, `flutter analyze` clean. Branch `qa-review-2026-12-16`, not merged.

## Section 4 checks (round 5 plan)

| Check | Covered by |
|---|---|
| No login → sign-in, no data | app_flow_test |
| Not the owner → access denied | app_flow_test, repo test |
| Add Kim (Rina in the plan) + I sent → "owes you" | app_flow_test, repo test |
| Same request ID → one person | app_flow_test (lost reply + Retry), repo test |
| 300, they send 400 no date → You owe them 100, Date not recorded | app_flow_test, repo test, fixture |
| Then I send 150 → They owe you 50 | app_flow_test, repo test, fixture |
| Edit 150 to 100, twice → Settled | app_flow_test (lost reply + Retry), repo test, view model test |
| Save with Food, then Transport → Transport first | app_flow_test, repo test |
| Delete Food, add food → Deleted category, then food | app_flow_test, repo test |
| History for a month → totals by category, sent and received apart | app_flow_test, repo test, fixture |
| History for a date range → only entries in it, both days included | app_flow_test, repo test |
| Settle, then Undo → Settled, then the old balance; entry in Recently deleted | app_flow_test |
| Rename a person; remove one, restore → same balance and entries | app_flow_test, repo test |
| Rename a category → entries follow; a taken name is refused | app_flow_test, repo test |
| Old data (7 kinds) → replaced once by the sample data | repo test |
| Reopen → data still there | app_flow_test, repo test |
| Sign out → clears, back to sign-in | app_flow_test, view model test |
| Totals, quick add, search, reports, Google Sheet page (round 8) | app_flow_test, repo test, view model test |
| One name, one person (add, quick add, rename, restore); lost reply then Cancel; removed person in search/reports (round 9) | app_flow_test, repo test, view model test |
| Hold and drag inside a day: stops at the day's edge, saved, new entry on top; wrong ID lists refused (round 10) | app_flow_test, repo test, view model test |
| Person screen: whole days fill the page, more days on scroll (round 11) | app_flow_test |
| Entry form popup, red/green amounts, Show menu width, range calendar year → month → day (rounds 13–14) | app_flow_test |
| Settled mark: stored, kept on edit, remove and restore; shown on the person page and in Recently deleted (round 14) | app_flow_test, repo test |
| Menus as wide as their field; Categories / Recently deleted / Google Sheet as popups, messages inside them (round 15) | app_flow_test |
| Newer saved data kept by an older build; thousands separators in amounts; late list replies dropped; sign-out in another tab (round 17) | app_flow_test, repo test, view model test, amount_format_test |
| Storage full, Start empty, Settle above the largest entry (round 20) | app_flow_test, repo test, view model test |
| Every screen fits: QHD full/half at 100/125%, Galaxy A56, vivo V19/V20, 360 dp, both languages, keyboard open, 48 dp targets (round 20) | layout_check_test |
| Google Sheet sync: connect, send, offline, lost reply, conflict, two tabs, restore, bad cell (round 22) | sheet_sync_service_test, sheet_client_test, sheet_snapshot_test, app_flow_test |

## Browser check tools (scratchpad, may be gone)

- Serve: a Python server with `Cache-Control: no-store` on port 8080 in `build/web` (`serve_nocache.py`). A plain `http.server` lets the browser keep an old build.
- Chrome: Windows `chrome.exe --headless=new --remote-debugging-port=9333 --user-data-dir=C:\Users\c.linadi\AppData\Local\Temp\myexpenses-check`. WSL uses mirrored networking, so 127.0.0.1 is shared.
- Driver: puppeteer-core in the session scratchpad; click Flutter widgets through the semantics tree (`flt-semantics-placeholder` click first).

## Round 9 (2026-11-30)

Unique person names, the person card, 6-month report default, corner case fixes (see activeContext). Total: 157 tests, `flutter analyze` clean. Browser walk at 412 px, 360 px Indonesian and 1280 px. APK rebuilt.
