# Active context

Last update: 2026-12-23 (round 23).

## Now

Local-first plan done, plus rounds the user asked for (2026-11-26):
- Round 2 (commit `9f05a61`): Indonesian language with a settings button, and small changes (Settle up, amount preview, sign-in polish).
- Round 3 (commit `efe49b0`): remove one entry, with "Recently deleted" for 24 hours.
- Round 4 (commit `f079600`): Android SDK + JDK, cents with a "Show cents" setting, `PJ/README.md` setup guide, lower memory for Android builds.
- Round 5 (commit `d887b7d`): the redesign below. 81 tests.
- Round 6 (commit `1f35fbe`, 2026-11-27): sort, themes, date range, colors, one-tap Settle with Undo. The user then said "It's already good enough". The open questions below were not answered yet.
- Round 7 (commit `bde5f39`, 2026-11-27): rename and remove a person, rename a category, short balance text. 121 tests.
- Round 8 (commit `d099723`, 2026-11-30): main screen totals, quick add, search with filters, reports with 4 charts, a Google Sheet placeholder page, APK rebuilt. 148 tests.
- Round 9 (2026-11-30): one name per person, the name on the person card, reports default to 6 months, an overnight test and corner case pass. 157 tests pass, analyzer clean, APK rebuilt.
- Round 10 (2026-12-08, commit `080f7b4`): hold and drag to order entries inside one day; "Recently added" sort removed. 170 tests.
- Round 21 (2026-12-16, `overnight-review-2026-12-15`): fast-forwarded to the QA branch (`7eb5c69`), then IBM Plex Sans (`a679db4`) and equal entry buttons (`88d9856`). 226 tests. See below.
- Round 20 (2026-12-16, QA branch `qa-review-2026-12-16`): storage-full message, Start empty, Settle above the largest entry, 48 dp touch targets, the layout checker (8 screens × 2 languages). Round 16 and 18 (both parts) UI work merged in. See "Round 20" below.
- Round 19 (2026-12-16, same branch): third unslop pass, polish mode, 5 commits (`927b1e0`..`4c9bbba`). 196 tests. See below.
- Round 18 (2026-12-16, branch `overnight-review-2026-12-15`): UX pass. Part 1 (`b871ce9`..`8335ed5`): tap an entry to edit, entry form ready to type + Enter saves, Sign out in Settings with a question, Search box focused. Part 2 (`ca7a4b3`..`0344619`): date chips, discard question, Undo after edit, amount shortcuts + 000, welcome card; dark and 1280 check. 196 tests. See below.
- Round 17 (2026-12-16, QA review, branch `qa-review-2026-12-16` from `f4ee2e7`, in its own worktree `/home/clarik/workspace/TCFlut-qa`, not merged): `PJ/QA_Test_Suite.md`, 4 fixes. 190 tests. See "Round 17" below.
- Round 16 (2026-12-16, same branch): second unslop pass, 5 commits (`3c5ffdf`..`0978724`). 184 tests. See below.
- Round 13–15 (2026-12-16, same branch): popups, entry colors, Show menu, year/month calendar, Settled mark, one menu field for all dropdowns, settings panels as popups. 184 tests. See below.
- Round 12 (2026-12-15, overnight, branch `overnight-review-2026-12-15`, not merged): full check on a new PC, 2 bug fixes, UI polish. 179 tests. See "Round 12" below.
- Round 11 (2026-12-14, commit `d843661`): Full history merged into the person screen (filter, totals by category, entries by day with drag, more days on scroll). 171 tests pass, analyzer clean. The old round 9 APK was deleted at the user's request (no APK in the project now).

The release build is served at `http://localhost:8080` for the user's check, by a small Python server that sends `Cache-Control: no-store`. The plain `python3 -m http.server` let the browser keep an old `main.dart.js`, so in round 9 the user saw no totals, no quick add and no reports (an old build). If that happens: Ctrl+Shift+R. The server stops when the session ends.

## Round 22: Google Sheet sync (built, branch `google-sheet-sync`, not merged)

The user's answers and what differs from the plan: `PJ/Google_Sheet_Sync_Plan.md` section 0. The user deployed `sheet_script/Code.gs` (version 1) in a test Sheet; the link answers, and refuses a wrong key. The session never sees the real key.

- `repositories/sync/`: `SheetSnapshot` (all data + checks), `SheetClient` (HTTP), `SheetSyncService` (when to send, conflicts, retries), `SyncState` (saved as `sync.state`), `SyncedLedgerRepository` (tells the service after each write). `SyncViewModel`, `widgets/sync_button.dart` (keys `sync-status`, `sync-load`, `sync-replace`, `sync-later`).
- A new field in `LedgerEntry.toJson` must also go into `sheet_script/Code.gs`: the script refuses unknown fields. Then the user pastes the script again and deploys a **new version**.
- `test/fake_sheet_script.dart` plays Code.gs. Keep the two the same.
- `LocalStore._alone`: writes and reloads run one after another. A `SharedPreferences.reload()` that overlaps a write puts the old value back into the memory copy.
- 253 tests. Real Chrome walk (release build, Code.gs behind an intercepted link): copy, send, offline, reload, restore; no page errors.
- Next: the user connects with the real key (plan section 8.3), then the import of `Yolo.xlsx` (it is in `/home/clarik/workspace`, outside the repo: keep it out of git).

## Round 21: one branch again, a chosen typeface, equal entry buttons (built)

The user's words: "You can make those two you recommend" (a chosen typeface; "I sent Mom" solid green vs "Mom sent me" grey) and "In the end please fast-forward overnight-review-2026-12-15 and test if something broke".

- Fast-forward first, on purpose: committing first would have made a fast-forward impossible. `overnight-review-2026-12-15` was an ancestor of `qa-review-2026-12-16` (the QA session had merged rounds 18–19), so `git merge --ff-only` moved it to `7eb5c69` (18 commits: rounds 17/20, the layout checker, the date dialog fix `a028835`). Baseline 225 tests pass. The user's uncommitted `cupertino_icons` change and the Google Sheet files were not touched (no overlap).
- `a679db4` IBM Plex Sans (calm, exact, a little warm; tabular figures). `assets/fonts/IBMPlexSans-Regular.ttf`, `-Medium.ttf` (weight 500), license `IBMPlexSans-OFL.txt`; `pubspec.yaml` `fonts:` (committed alone, via a partial patch, without the user's cupertino line); `ThemeData(fontFamily: 'IBMPlexSans')` in `_ledgerTheme`. ~420 KB. Plex is a little wider than Roboto: at 412, "Mom sent you · Pay back" now wraps. Widget tests use the test font, so only the browser shows the real look.
- `88d9856` person screen: both entry buttons `FilledButton.tonalIcon`, same width via `_EqualButtons` (account_view.dart): equal halves when both labels fit (measured with labelLarge + text scale), else stacked full width. Test "person screen: the two entry buttons look equal".
- Final check: analyze clean, 226 tests (incl. the layout checker). Browser walk `ux11.js` (13 steps: sign in, equal buttons, 000, Yesterday, calendar, discard question, tap to edit + Enter + Undo, Settle + Undo, search typed at once, Top: 675,000, sign-out Cancel, Start empty → welcome, first person, sign out) at 412 light, 360 light, 1280 dark: all OK, no JS errors. Indonesian date dialog at 360: buttons fit.
- Test script note: a Flutter dialog's title is not in the browser's semantics tree, so a walk must check a field or button (like Save), not the title.

## Round 20: three builds and the layout checker (built, QA branch)

The user's words: "Build these: A "Start empty" option … A "storage full" message instead of "Something went wrong". A clear message when someone tries to Settle a balance above 999,999,999,999.99."; then "I want to the checker to check when the user is on the web app (browser qhd or half of qhd) so the ui wont broke, also please consider if using on the phone a56, or vivo 19 or vivo v20. It'll be the main phone version for that".

- `c3fb253` storage full: `LedgerErrorCode.storageFull` / `LedgerProblem.storageFull` ("This device could not save the change. Its storage for this app may be full." / "Perangkat ini tidak dapat menyimpan perubahan. Penyimpanan untuk aplikasi ini mungkin penuh."). `LocalStore._writeList` turns a throwing write (web QuotaExceededError) or a `false` write (Android) into it, after `reload()` (SharedPreferences keeps the unsaved value in memory). The view model keeps the request ID (like noReply) and reloads everything. Test helper `test/full_storage.dart` (`FullStoragePrefs`, `FullMode.throws/refuses`).
- `6864c6a` Start empty: flask menu item key `start-empty` ("Start empty: delete all data" / "Mulai kosong: hapus semua data"), red confirm "Delete all". `LocalStore.clearData()` saves empty lists (a missing list = sample data). `LocalTestTools.startEmpty()`. Reset sample data now also uses `confirmDialog`. A new install still starts with the sample data (not asked to change).
- `20d2906` Settle above `maxAmountMinor`: `settleBalance` saves nothing and shows `settleTooLarge` (8 s). The 360 px flow test expects it and waits 9 s for it to close.
- `f63a221` touch targets: dense `MenuField` and the Search Dates field have `constraints: BoxConstraints(minHeight: 48)` (were 44); the Dates clear button is a standard 48 dp IconButton.
- `b71b095` layout checker `test/layout_check_test.dart` (see systemPatterns). Device sizes: web search found no published viewport for the A56, V19 or V20; 1080 x 2340/2400 phones are 360–412 dp by the display size setting, so the checker covers 412 (A56 default), 393 (vivo V19/V20 estimate), 360 (zoomed). Ask the user for their phone's real viewport (a "what is my viewport" page in Chrome) and add it to `profiles`.
- Real Chrome check (release build on port 8093, `qa-layout.js`): 7 sizes (QHD 100/125, half QHD 100/125, 412, 393, 360), no JS errors, screenshots look right. Puppeteer note: set the device scale factor and then reload; changing it after load drew the app in part of the window (an emulation effect). Not tested: browser zoom (Ctrl +/−) while open: listed as a manual check.
- Merged the round 18 UX pass (`27dd36d`): only the memory bank conflicted.
- Merged round 18 part 2 (`234e268`, merge `82d0ba2`): generated l10n regenerated. The layout checker now also opens the date dialog, the discard question and the welcome card. It found the date dialog's button row overflowing (Indonesian at every size, English at 360): fixed with a `Wrap` ("No date" on its own line) and a 16 dp side margin, so the days are 48 dp on the A56 and vivo. At 360 dp the days are 43 dp (like Flutter's own picker): the checker skips the tap rule for that dialog below 390 dp only. 225 tests.
- After round 21 (IBM Plex Sans, fast-forwarded to `24bf3c0`): the layout checker loads the real font, so widths are real; all 16 pass. Chrome at 7 sizes: no JS errors, the font is served and drawn. 226 tests.
## Round 19: third unslop pass, polish mode (built, same branch)

The user's words: "/unslop", then "Ye, make the change" to all five audit fixes. Direction kept from round 16 (paper cash book; calm, exact, a little warm; moments: the totals and the month chart; signature: amounts in a right column, − red / + green). The code scan was clean (no weights above 500, no letter spacing, emoji, exclamation marks or looping motion).

- `927b1e0` welcome copy: "No one in your book yet" / "Belum ada orang di buku Anda" (was a greeting), line "MyExpenses keeps a running balance with each person you lend to or borrow from.", step 1 "Add a person" / "Tambahkan orang".
- `01303f5` date chips: not chosen = no fill, `outline` border (like the segmented choice); chosen unchanged. Set on the chips (`color`, `side`), not in `app_themes.dart`.
- `ae56348` `PairBarList`: a side that is 0 is left out (no lone "0").
- `8dd7b36` chart labels in full figures (`amounts.format`): "Top: 675,000", balance axis "825,000". The balance plot's left edge is measured from its widest label (`_Scale.left` is now a field). `AmountFormat.compact` is unused but left in (QA branch edits that file).
- `4c9bbba` the balance line has only the chosen day's dot (5 px) and guide line.
- Not done, suggested: a chosen typeface instead of Roboto (needs bundled fonts); "I sent X" filled vs "X sent me" grey though they are equal actions.
- Checked in Chrome at 412, light and dark. 196 tests.

## Round 18: UX pass (built, on `overnight-review-2026-12-15`)

The user's words: "I want to improve the ui ux of TCFlut for the best user experience, since I dont have time to setup the google sheet sync"; then "I think there're already branch for it, please use that branch instead" (the UI branch `overnight-review-2026-12-15` in the main folder, not a new branch or worktree). The look (rounds 12–16) was kept; this pass fixed flow and friction. The QA branch `qa-review-2026-12-16` (round 17) is not merged into this one.

- `b871ce9`: a tap on an entry opens Edit (person screen, Search); ⋮ stays. `EntryTile` uses `onTap: onEdit`, so Recently deleted (no `onEdit`) stays untappable. Hold and drag still work.
- `63ee7df`: entry form: Amount has `autofocus` for a new entry with a known person; a quick add focuses Amount after a person is picked (post-frame, so the closing menu does not take the focus back; not if an amount is typed). `TextInputAction.done` + `onFieldSubmitted` saves. An edit focuses nothing. Test "entry form: the amount is ready to type, Enter saves", helper `_amountHasFocus`.
- `ebf57f4`: Sign out left the top bar (it sat next to the gear, one tap, no question). `SettingsButton` takes `signedInAs` and `onSignOut`; Settings ends with "Account" / "Akun": the email, then Sign out (key `sign-out`) → "Sign out?" with Cancel / Sign out (`confirm-sign-out`). Only the main screen passes them; sign-in and no-access are unchanged. Test helper `_openSignOut`.
- `8335ed5`: Search box `autofocus`.
- Checked in Chrome at 412 (release build, port 8097): Settings bottom, the question, tap-to-edit, type then Enter saves.

Part 2. The user picked from a list of 9 suggestions: "1 2 3 4 7 8" (not chosen: 5 settled people at the bottom, 6 hide the drag tip after first use, 9 screen reader label of the main rows; also still open: one-tap Settle on every main row).

- `ca7a4b3` date: chips Today / Yesterday / Other date (`date-today`, `date-yesterday`, `date-other`), the day written out as helper text. Other date opens `_DateDialog` (CalendarDatePicker, `date-chosen`, `date-none` "No date", Cancel, `date-ok`). The one-tap ✕ (`clear-date`) is gone. Strings dateOptional/setDate/changeDate/clearDate replaced by dateLabel, dateToday, dateYesterday, dateOther, dateNone, ok. Test helper `_noDate`.
- `86f38d5` discard question: snapshot of the fields at open (`_start`); `PopScope.canPop` = not saving and not `_changed` (new entry: amount or note typed; edit: any field differs). Otherwise "Discard this entry?" / "Discard your changes?" (`keep-editing`, `discard-form`). The form's builder also listens to the amount and note controllers. `Navigator.pop` (save, Retry's Discard) is not stopped by PopScope.
- `66c7d6b` Undo after edit: "Changes saved." + Undo (`undo-edit`, 8 s) → `editEntry(original, EntryDraft.fromEntry(original))`, "Change undone.". `_finish(action, then:)`. Limit: a date change cleared the dragged place; Undo does not bring it back.
- `e832a36` amounts: `widgets/amount_shortcuts.dart` `parseAmountInput`: k/rb/ribu ×1,000, jt/juta ×1,000,000, number part by `AmountFormat.parse` (so "1.500rb" refused), huge → 2^53-1 (too large). `amountInputCharacters` lets the letters through. "000" suffix button (`amount-000`, label "Add three zeros") after whole digits only; `TextFieldTapRegion` + `ExcludeFocus` + `requestFocus` keep the number pad open (the first try lost the focus: found in Chrome). Hint "Like 50000, 12.50, 50k or 1.5jt". Note: the phone number pad has no letters, so typed shortcuts are for a computer; the 000 button is the phone way (2,000,000 = 2, 000, 000).
- `0344619` welcome: `widgets/welcome_card.dart` (`welcome`), title, line, 3 numbered steps, "Add your first person" (`add-person`). Replaces noPeople + the empty people card. Test seeds `local.accounts`/`local.transactions` = `[]`.
- Check 8: Chrome at 412 dark, 1280 light and dark: home, person, form (chips, 000), calendar, discard question, Undo message, search, reports, settings, welcome (dark). No layout problems, no JS errors.
- New code is in new files where it could be (amount_shortcuts, welcome_card), so the QA branch (which changed `AmountFormat.parse` and the dashboard test tools) still merges with no code conflict (`git merge-tree`).

## Round 17: QA review and fixes (built, own branch)

The user's words: "Act as a Senior QA Automation Engineer and Product Analyst … generate a detailed QA test suite"; "give the suggestion how to improve and improve it on new branch"; "Leave the google sheet for now"; "watch another session because right now it's changing the ui"; "Use different branch if you make some changes"; "update all the memory and the plan". The user was away overnight: no questions asked.

- Worked in a separate worktree (`/home/clarik/workspace/TCFlut-qa`, branch `qa-review-2026-12-16`), because two UI sessions (unslop, design-taste-frontend) worked in the main folder on `overnight-review-2026-12-15`. Stayed out of `app_themes.dart`, `dashboard_view.dart`, `history_sections.dart`, and `updateTransaction` (the unslop session plans a Settle-mark edit rule there).
- `PJ/QA_Test_Suite.md`: 11 modules, 140 test cases (130 functional + 10 security checks; P/N/B/E, which are automated), validation table, access checks, UI states, top 5 risks, the fixes, and suggestions not done.
- Fix `4058824`: `LocalStore.upgrade()` reset the data whenever `local.schema` was not exactly "2", so an older cached build would wipe data saved by a newer one. Now only a missing or lower schema resets.
- Fix `4f21720`: `AmountFormat.parse` reads clear thousands groups ("1.500.000", "1,500,000", "1.500.000,50", "1,500.50"); "1.500" alone stays refused. Amount field max 20 characters. The entry form switches to `AutovalidateMode.onUserInteraction` after a failed save (before, the old error stayed and hid the "You entered" preview). Closes the round 12 suggestion.
- Fix `7ace2d7`: `loadAccounts`, `loadCategories`, `loadDeleted` have tickets like `refreshHistory`, so an older reply that arrives last is dropped.
- Fix `979c608`: a sign-out in another tab left this tab with full access (the ledger trusted the in-memory user). `LocalAuthRepository.activeUserId` serves a user only while the saved session names them. A server-ended session signs out with `AuthProblem.sessionEnded`: "You were signed out. Please sign in again." / "Anda telah keluar. Silakan masuk lagi."
- Web release build works. The amount regex was checked in Windows Node (same results as Dart).
- Suggested, not done (ask the user): JSON export/import backup before the Sheet sync; a start-up check for corrupt saved data; one shared app setup for `main.dart` and the test apps. ("Start empty", the storage-full message and the Settle message were built in round 20.)
- Merged `overnight-review-2026-12-15` up to `c963fc3` (the round 16 UI pass) into this branch: only this file conflicted (both rounds kept). After the merge: `flutter gen-l10n` gave no change, analyze clean, 190 tests pass. So `qa-review-2026-12-16` = round 16 UI + round 17 fixes; merging it back into `overnight-review-2026-12-15` is a fast-forward while that branch gets no new commits.

## Round 16: second unslop pass (built, same branch)

The user asked for /design-taste-frontend on the app; that skill only builds HTML marketing sites, so the user chose an app UI pass with the unslop skill instead. Direction they approved: a paper cash book (calm, exact, a little warm); the totals are the head of the ledger; amounts line up in columns. Extras they chose: one floating button, reports hierarchy.

- `3c5ffdf` spacing: buttons (filled, outlined, text, segmented) at least 48 tall via the theme (a button squeezed by its parent, like a calendar day, keeps the parent's size). Totals card: 20 padding, Reports link as the card's last line (48 row, hairline, chevron, key `open-reports` on an InkWell). By category: dense rows, name left, totals right in a column (still keyed `total-<group>-<name>`), no tag icon.
- `8f7952f` colour: Settle is an outlined hairline button (40 tall), segmented selection is primary at 10% with primary text, totals card white.
- `54b183d` type and copy: totals at headlineMedium (28) with 14 muted labels, FittedBox for long amounts. No period on short hints in en and id: signInSubtitle, reorderTip, chartTapBars, chartTapLine, chartNetBalanceHint, settingsShowCentsHint, newCategoryHint, addPersonHint, choosePersonFirst. Messages and errors keep periods.
- `ea95b68` layout: one FAB (New entry, `quick-add`); Add person is the last ListTile of the people card (key `add-person`); people on one card with hairlines (indent 68); `_PageEndFloat` keeps the FAB at the right edge of the 720 page column on wide screens. List bottom padding 96. The 360 px test scrolls before tapping Add person (it starts under the FAB there).
- `0978724` reports: first card shows "You sent" / "You received" figures (keys `report-sent`, `report-received`, test helper `_figure`), month bars 200 tall (were 150).
- Kept on purpose: the "Owes you 400,000" sentence on the main rows (tests and both languages build on it), green, Roboto, Ocean, entry pills, all keys.
- Once, a full run failed "categories: add, sort by use" at a pageBack; it passed alone 3 times and in 2 more full runs. A QA session was running tests in another worktree at the same time.
- Suggested, not done: a chosen typeface instead of default Roboto (needs bundled font files).

## Round 15: all dropdowns, settings panels as popups (built, same branch)

The user's words: "Please check the other drop down too, also the pop up for categories, recently deleted, google sheet".

- `4fc4204`: `MenuField<T>` (`widgets/menu_field.dart`): outlined field, label on the border, menu right under it at exactly the field's width (`visualDensity: standard` on the items, or desktop takes 8 px off), check on the current choice, optional button inside the field (`trailing`). Used for: form Person and Category, Search filters (Person, Category, Direction, Dates; 2 × 2 grid; the date chip became a field), Reports (Show, Person), and the person page's "Show" (`PeriodPicker`). Tests tap menu choices as `find.widgetWithText(MenuItemButton, …)`: `.last` can hit chart text, because the menu sits in the tree before later page content.
- `7c73670`: Categories, Recently deleted and Google Sheet open from Settings as popups: `showPanel` + `PanelDialog` (`widgets/panel_dialog.dart`, `close-panel`, max 560 wide, as tall as its content: it measures header, body and action). Categories' "New category" is a button at the bottom. No pull-to-refresh there.
- `e105207`: `showPanel` wraps the view in its own ScaffoldMessenger (`_PanelMessenger`), so messages land in the popup; while one shows, the popup grows by 64 px so the message does not cover the buttons. A see-through Scaffold laid over the content was tried first: Material absorbs taps, so nothing under it worked.
- 184 tests pass. Checked in Chrome at 1280 and 412.

## Round 14: Show menu, year/month calendar, Settled mark (built, same branch)

The user's words: "please make the settle as the label since now it shows same as the other entries without description"; "fix the show all months again, the drop down seems overflow from the container"; "the user need to be can click the year to choose the year, then click on month to choose the month, the calendar below will be changed according to the year and month"; tests on half of a QHD screen (about 1280 px wide).

- `cc1f705`: "Show" is a `MenuAnchor` under an outlined field; the menu is exactly the field's width, with a check on the current choice (the old dropdown inside an `InputDecorator` stuck out past the border).
- `994ebda`: `showDateRangePopup` is now the app's own calendar (`_RangeDialog`, ≤ 360 wide): header with the chosen dates, month and year buttons (`range-month`, `range-year`) → a year grid (`year-YYYY`) → a month grid (`month-N`) → the days (`day-YYYY-MM-DD`), arrows ±1 month. Tap start, tap end; a tap before the start moves it; a third tap starts over. Cancel / Save (`range-cancel`, `range-save`). Tests use `_pickRange` in `app_flow_test.dart`.
- `b352491`: `LedgerEntry.settlement` (JSON `settlement`, only written when true). Settle sets it; edit, remove and restore keep it. `SettledTag` / `EntryTitleLine` in `entry_labels.dart` show a grey "Settled" / "Lunas" tag on the person page, search and Recently deleted. `source_ref` stays for imported sheet rows. `Family_Expense_App_Plan.md` has the new column; the user's own `Google_Sheet_Sync_Plan.md` (untracked) does not list it yet.
- 183 tests pass, analyzer clean. Checked in Chrome at 1280 and 412 wide.

## Round 13: popups and entry colors (built, same branch)

The user's words: "After I click all months on the person, the highlight wont dissapear. I dont like the calendar to choose show is not popup … please beautify the show"; "I sent AV and AV sent me, why dont make a pop up, if the user click outside, the popup will be dissapear"; "why there's no difference between + and - (AV sent you and you sent AV) … if you sent AV, it'll gives a red color maybe highlight, same with if AV sent you".

- `8652524`: the entry form (I sent / sent me, quick add, edit) is a popup (`showEntryForm`, a `Dialog`, max 520 wide). Tap outside, Back, or close (`close-form`) closes it, not while saving; closing calls `discardPending`.
- `045ec16`: "Show" is an outlined field (label on the border, calendar icon), `focusColor: Colors.transparent` (the stuck grey focus box on web). `showDateRangePopup` (`widgets/date_range_popup.dart`): the range calendar as a centered card ≤ 400 x 600, tap outside closes; person screen and search.
- `08cdc6b`: entry amounts: sent = "−" + red (error) on a light red pill, received = "+" + green (`moneyInColor`: #15803D light, #4CC38A dark) on a light green pill; the arrow icon takes the color. Balance colors unchanged.
- `b099d36`: dialogs use `surfaceContainerLow` (white in light).
- Settle question (answered in chat): Settle already records an entry ("Mom sent you", today, no category, full balance); Undo is in the message for 8 s, later ⋮ → Remove (Recently deleted 24 h). It is not marked as a settle. Offered: a "Settle" label on those entries. The user said yes (round 14).

## Round 12: overnight check, fixes, UI polish (built, on a branch)

The user's words: "please analyze and test all the function of the app is working or not, if there's something wrong, please make a fix, also if there's nothing to do please do something to improve the app … you could also improve the UI by using /unslop"; "put it in a commit each step". The user was asleep: no questions asked.

- New PC: the project is at `/home/clarik/workspace/TCFlut` (not `~/MiniProject/PJ`), Flutter 3.50.1 from snap. WSL uses NAT networking here (not mirrored). `git config core.fileMode false` was set in this repo: copying made every file 755, which showed every file as changed.
- Work is on the branch `overnight-review-2026-12-15`, one commit per step, not pushed and not merged. `main` is untouched.
- Left alone (not the session's): the uncommitted `cupertino_icons` 1.0.9 → 2.0.0 change in `pubspec.yaml`/`pubspec.lock`, and the untracked `Google_Sheet_Sync_Plan.md`, `Google_Sheet_Prep_Checklist.md`.
- Browser walk (release build, Windows Chrome headless driven from Windows Node with puppeteer-core, in `C:\Users\Clarik\AppData\Local\Temp\myexpenses-check`, served on port 8099): sign-in (wrong and right password), person screen, add, edit, remove + Undo, Settle + Undo, month and range filter, quick add with a new person, taken name, rename, remove + restore person, search (words and amount digits), reports, settings (themes, cents, language), categories, Google Sheet page, test tools, sign out, non-owner. All worked, no JavaScript errors.
- Fix 1 (`179f503`): the note field had no limit, the server refuses over 500 and the user saw only "The server did not accept this". New `maxNoteLength` (500) in `ledger_repository.dart`; new formatter `Utf16LengthLimit` (`widgets/text_limit.dart`) counts UTF-16 units like the server, keeps the text around the cursor, never cuts an emoji. On note, person name, category name, search. Closes the round 9 emoji note.
- Fix 2 (`452ae77`): Add/Save with an empty name in the person and category dialogs did nothing. Now "Enter a name." (`nameRequired`, id "Masukkan nama."). The button stays enabled on purpose (a disabled one does not say why; also many tests tap in the same frame as typing).
- UI polish (`d360584`, unslop skill, polish mode): neutral graphite surfaces in Light and Dark (the seed had tinted everything green); green only for the main action, the selection, links and charts; neutral avatars, Settle, entry icons, info box; day headers grey; "New entry" FAB solid primary; tabular figures in all text; balance weight 500; corners: buttons/fields 10, chips 8, cards 12 flat with hairline, dialogs 20. Field borders come from the theme (`inputDecorationTheme`), not each view. Ocean keeps its blue surfaces. Open question for the user: do they like it, or go back (revert `d360584`)?
- Suggested, not done (ask the user): accept "1.500.000" (several thousands groups) in the amount field, which Indonesian users type. Done in round 17.

## Round 11: one person screen, Full history removed (built)

The user's words: "Why the drag and drop only on full history, why dont on entries too? … on entries you could make similar to full history like there's a section break each day"; then "just put at first the last history entire day or until the page is fulled, but when user drag to down, the entries will be added again … load when needed"; then "I think we can remove the full history then move it to entries instead". Answers: move the **month / date-range filter** and the **By category totals** (not the separate "Date not recorded" section); paging: "gives a full day at first, then if the page is not full, add the other days until the page its full".

What was built:
- Person screen, top to bottom: card, the two entry buttons, `PeriodPicker` ("Show"), `CategoryTotals`, Entries header (title follows the period, sort button), the tip, then the days (`DayHeader` + `DayList`, same drag as round 10).
- Paging: `_shownDays` starts at 1. After each frame and on each scroll, one more day is added while `extentAfter < 400` (`_showMoreIfNeeded`), so whole days fill the page first, then more come as you scroll. Days are never cut, so every shown day can be dragged. All entries are loaded already; this only limits what is built.
- Undated entries: the last group (header "Date not recorded"), only for "All months"; a month or range hides them (they are in no period).
- The period stays when you leave and open the same person again (old rule `the same person keeps the period`); before, leaving Full history reset it. Not asked; ask the user if they want a reset.
- `history_view.dart` deleted; its parts are in `widgets/history_sections.dart`. Removed: strings `fullHistory`, `historyTitle`; `LedgerViewModel.showAllPeriods`.
- Test notes: the 360 px flow test goes back to "All months" before leaving, because the test font draws every letter as a full square and the range picker header with two years ("1 Jan 2000 – 31 Des 2030") overflows only in tests. The largest amount shows twice on the person screen (balance + By category).

## Round 10: hold and drag inside one day (built)

The user's words: "rather than using priority, why dont make it as hold then drag and drop to organize? … the drag and drop only can do on a same date, otherwise it'll stop". "Priority" meant the round 6 sort order. On new entries: "New entries going to the top of their day, why on the bottom? The history will be seeing is descending". Answers: "Each entry still show the date in its own line too. always under the "Entries" header" (the tip text).

What was built:
- History groups entries by day: a small date header per day (each entry keeps its own date line), and the tip "Hold an entry to move it within its day." (key `reorder-tip`) always under the Entries header when there are dated entries. "Date not recorded" is one more group.
- Long-press, then drag (`ReorderableDelayedDragStartListener`). One `ReorderableListView` per day inside a `DragBoundary`, so the drag stops at the day's first and last place. Vibration only at the start of the drag (Flutter has no simple "hit the edge" signal). Drag is off while a write saves. (Round 11 moved all of this to the person screen.)
- Order inside a day (`compareInDay` in `ledger_entry.dart`): entries without `position` first, newest recorded first (so a new entry is on top and old data looks as before), then by `position`. "Oldest date" flips only the days. Search uses the same rule.
- `reorderDay` sets positions 0..n-1 for the whole day in one save; refuses a list that is not exactly that day's entries of that person. A date change and a restore clear `position` (top of the day). Moving is not an edit (`updated_at` stays).
- View model `reorderDay` shows the new order at once, saves through `_write` (Retry works); on failure it reloads the history. Success shows no snackbar (`runWithFeedback(done: null)`).
- "Recently added" sort removed; a saved `recentlyAdded` falls back to `newestDate`.

## Round 9: unique names, person card, corner cases (built)

The user's words: "quick add can be use for adding multiple same person, could you make it so one person name only one entries?"; on the person screen "there's no showing who people I choose … On the top only show text balance"; "I cant find the report and chart" (it was the browser cache); default report period "last 6month better"; Everyone's balance chart = net balance: "Yes". Then "test all the functionality in detail" and "Check if there's a corner case" (overnight, no questions).

What was built:
- One name, one person (trimmed, upper or lower case does not matter): the server refuses it in add, rename and restore ("There is already a person called …"). The dialog checks the loaded list first and shows it under the field. Restore and Undo of a removed person check too and say "Rename or remove that person first".
- Person screen card: avatar letter, the name (key `person-name`), the balance (`balance`), Settle. The "Balance" title text is gone.
- Reports default: last 6 months (`ReportViewModel.defaultPeriod`).
- Corner cases fixed: the person dialog cannot close while saving, and a lost reply then Cancel reloads everything (`discardPending` → `_reloadAll`); a removed person chosen in search or reports is forgotten after a reload (`_forgetMissingPeople`); quick add Retry keeps the "Saved" message; the form refuses amounts above the largest ("The largest amount is …"); search with cents (`12,50`, `1.500,50`); the Sheet link check is strict (https, host, exact path, also the Workspace form `/a/macros/<domain>/s/<id>/exec`); the last date of the balance chart is right-aligned and cannot overflow; an empty month chart says "No data".
- After the overnight report the user asked: the person ⋮ menu became a pencil and a trash icon at the right end of the name (Settle moved to the right end of the balance line). Asked "restore a transaction of a deleted person, is it a bug?": the server already refuses it; the app now reloads after any refused write, so the stale row goes away. The two-tab test found an older bug: on the web each tab kept its own copy of the saved data (SharedPreferences cache), so two tabs could write over each other. Now every local server action calls `LocalStore.reload()` first. 157 tests.
- Not fixed (low risk): web number precision above 2^53 in huge totals; emoji can pass the field length but fail the server's UTF-16 length; synthetic number-pad keys in puppeteer cause a Flutter engine error (not the app).

## Round 8: totals, quick add, search, reports, Google Sheet page (built)

The user's words: "my target is using google sheet … what if you made some sync method to sync with the google sheet"; "add total on main screen, quick add, search and filter, share a summary, repeating entries"; reports "especially the charts I'll need that"; "please rebuild the apk in the end". Answers to the questions: connect with an **Apps Script link**; sync = mirror + restore, but "make a scratch button only without the real usage" → **Settings page + buttons**; repeating entries and share: **dropped** ("drop this first", "drop this too"); charts: all four (by month, by category, balance over time, by person). The user said "please ask first if there's uncertainty".

What was built (and the choices made):
- Totals card on top of the main screen: People owe you / You owe (red, gray at 0) and "Reports and charts". Sums come from `AccountList.owedToYouMinor` / `youOweMinor`.
- Quick add: FAB "New entry" (key `quick-add`) above "Add person". The entry form gets a Person dropdown (`person`) and "New person" (`new-person`); with one person, they are picked. Snackbar "Saved: You sent Dad, 50,000." on the main screen.
- Search: magnifier in the main app bar (`open-search`). Words (all must match: name, note, category, or digits of the whole amount), filters person / category (incl. none, deleted) / kind / date range, count and totals. Server action `searchTransactions`.
- Reports: period (last 6 (default since round 9) / 12 months, this year, last year, all time) and person. Totals, by month (tap a month), by category, by person (everyone only), balance over time (everyone = net balance; tap or drag). Charts are own widgets/CustomPainter, no package. Server action `getReport`.
- Google Sheet page (Settings → Google Sheet): link (must be `https://script.google.com/…/macros/…/exec`) and secret key saved on the device only; Sync now / Restore from Sheet only say "not available yet". Nothing is sent.

## Round 7: people and category changes

The user's words: "1. Modify categories name 2. Remove person 3. Edit person name 4. For the list name in main page, not "Person Name" owes you, but make it owes you, because seems repetitive, the on the top is the person name. Same with you owe person name, why dont you owe?"

What was built (and the choices made):
- Rename a category: Settings → Categories, pencil or tap the name. Every entry with it (also in Recently deleted) gets the new name; the place in the list stays; a name another category has is refused, said in the dialog. Choice: refuse, not merge (ask the user if they want merge).
- Remove a person: person screen ⋮ → Remove person. Confirm (says when not settled), back to the main screen, person + all entries to Recently deleted for 24 hours, Undo in the message, Restore in Recently deleted. Same model as removing one entry.
- Edit name: person screen ⋮ → Edit name. Same dialog as Add person. Duplicate names were allowed until round 9; now refused.
- Short balance: "Owes you 400,000" / "You owe 200,000" under the name on the main screen, and also on the person screen card (the name is in the top bar there). Dialogs and messages keep the name.

## Round 6: sort, themes, date range, Settle (to confirm)

The user's words: "make as the date priority can be changed … more the list more beauty"; "add the light theme and dark theme, another one is ocean theme (a bit blue)"; "for the history make also the date range"; "if someone owe me something, the color will be normal, and if not, red color. It applies to person entry balance too"; "I dont understand this settle up menu … Why dont just settle on the right side of the entry?"; "the settle can be undo if somehow accidently pressed"; "check the corner case, the memory (dont make crash)".

What was built (and the guess behind it):
- "Date priority" = sort order of entry lists: Newest date first (default), Oldest date first, Recently added first. Sort button on the person screen and in history. Saved on the device. Open question: maybe the user meant the date format.
- Themes: Same as device (default), Light, Dark, Ocean. Ocean is a light theme with soft blue surfaces. Open question: a dark blue Ocean instead?
- History: "Date range…" in the period dropdown (from–to, both included), plus a button to change it. Server action `listTransactions` takes `from`/`to`.
- Colors: owes you = normal text color, you owe = red (error color; a clearer red in dark mode), settled = gray. Open question: should Settled be gray or normal?
- Settle: the old "Settle up" (opened the form with the amount filled in) is gone. A **Settle** button sits on the right of the balance (dashboard lines and the person screen card). One tap saves the full balance, dated today, no category. The snackbar says what was saved and has Undo (removes the entry → Recently deleted). Open question: Settle per entry instead of per balance?
- Corner cases fixed: date pickers widen their limits to fit an entry's date; the month dropdown keeps the chosen month even when it has no entries left; the range picker always gets a start range (its empty header overflows on a 360 px phone); Settle is disabled while saving; a lost reply keeps the request ID.

## Round 5: the redesign

The user's words: entries are only "I sent them" / "They sent me", each with a category; "don't make the things too complicated"; no own lunch or bills; "I sent to they(single) and they(single) sent to me"; "personal app only for me myself" (no members); "the report I want is for example my mom owe me some money, my father owe me some money and my sister or friend owe me some money, that's it". Categories: one list, sorted by recent use, add and delete by the user; a deleted category shows "Deleted category"; adding the same name again shows it again. Entries can be edited (date, amount, category).

What was built:
- Kinds: only `sent` (+amount) and `received` (-amount). Labels use the person's name: "I sent Rina" / "Rina sent me", "Rina owes you" / "You owe Rina". The 7 old kinds, `void`, `linked_id`, the Personal account, members, and the access map are gone.
- Owner only: any other login gets access denied (local: `other@test.local`).
- Main screen = the report: one line per person with the balance. "Add person". Categories and Recently deleted open from the settings gear.
- Person screen: balance, "I sent X" / "X sent me", Settle up (replaced by Settle in round 6), latest 5 entries with ⋮ Edit / Remove, Full history (round 11: replaced by the full list on the person screen).
- Edit in place (`updateTransaction`): keeps the ID, sets `updated_at`/`updated_by`. Same form as a new entry, title "Edit entry".
- Categories: name only, trimmed, case-insensitive match, max 50 characters; entries store the name; optional ("No category"); no rename; sorted by `last_used_at` (set on add and on save with it). Settings → Categories page, and "New category" in the form. An edit may keep a deleted category, a new entry cannot pick one.
- History: month picker; "By category" totals with You sent / X sent apart (named by size, then No category, then Deleted category); undated entries apart.
- Old local test data is replaced once by new sample data (`local.schema` = `2`), the session is kept.

## Next steps (wait for the user)

1. The user checks round 11 (one person screen with drag and paging) in the browser (Ctrl+Shift+R once). There is no APK now (deleted 2026-12-14); build one only when the user asks. Open questions: round 6 list above; merge on a taken category name.
2. Google Sheet sync: built in round 22; the user tests it. The user's "fourth step" from the round 8 list is for later.
3. Dropped for now (the user may ask again): repeating entries, share a summary.
4. Later phases: remote mode (Supabase), `server/` with the `ledger` function.

## Decisions

- The user's phone is a Samsung Galaxy A56 (6.7 inch, 1080 x 2340). Main phones (2026-12-16): Galaxy A56, vivo V19, vivo V20; web on a QHD monitor at full or half width. `test/layout_check_test.dart` checks all of them (412, 393, 360 dp; 2560/2048/1280/1024 CSS px). Run it after any UI change.
- Folder renamed from `family_expenses` to `MyExpenses` at the user's request.
- `memory-bank/` is in git since 2026-11-26 (the user said "Commit the bank it's fine"). Keep it updated and commit it with each change.
- Android: the first full APK build crashed WSL (out of memory); the user asked to lower build memory. Gradle limits are in `android/gradle.properties`, and APKs are built for arm64 only (see techContext).
- Windows is in dark mode, so the app shows the dark theme there while the theme is "Same as device".
- Language: only English and Indonesian (user's words: "only english and indonesia only"). Gear at the top right of the main screens. Picking a language closes the dialog and changes the app at once.
- Remove ("one entry" was the user's choice): removed entries are restorable for 24 hours (`deletedEntryLifetime`), then deleted for good.
- Cents: `amount_minor` is cents (1250 = 12.50). "Show cents" is off by default; off shows amounts rounded down (floor, also below zero: -12.50 -> -13). Balances and totals always keep the cents. The "You entered" preview shows typed cents even when hidden. Input accepts "." or "," before at most 2 cent digits; "1.500" is refused (3 digits). Since round 17, clear thousands groups are read too ("1.500.000", "1,500,000.50"); one group alone ("1.500") is still refused. Max amount 999,999,999,999.99.
- Saving an edit with no change just closes the form.
- A new entry's date defaults to today, for both directions.

## Not done (later phases)

Remote mode (Supabase Auth, `ledger` Edge Function), Firebase Hosting, the `server/` folder, `Yolo.xlsx` import, conflict review for duplicate IDs with different values.

## Round 23 (2026-12-23): person screen tidier with real data

The user's words, after importing Yolo (one person has about 20 categories): "it show too much category shown and there's no separator between object". Done: By category shows the 5 largest, then "Show all N categories" / "Show fewer" (key `category-show-all`; a list of 6 shows whole). Hairlines (outlineVariant) between categories (indent 16 both sides) and between the entries of a day (indent 72, end 16), more room above each day. New flow test "by category: the largest five, then Show all". 254 tests pass, analyzer clean.
Then "add a floating button to move up if the page already really deep down": a small FAB `back-to-top` (arrow up, tooltip "Back to top" / "Kembali ke atas") shows when the person screen is scrolled more than 2 viewport heights, scales in and out, scrolls to the top in 400 ms. `PageEndFloat` moved from the dashboard to `widgets/section_header.dart` and is shared. List bottom padding 80. Checked in the "whole days fill the page" flow test.
Then "add the sort to not only newest and oldest, but choose to category too, so the list can be only the choosen category too, and make it can choose more than one category": the sort menu has a third line "Choose categories…" (key `sort-categories`), which opens `CategoryFilterPanel` (`widgets/entry_category_filter.dart`; ticks apply at once). `CategoryFilterLine` above the entries says "Only: …" with Clear filters. The choice lives in `AccountView`'s state (`Set<CategoryFilter>`, not saved). `CategoryFilter.matches` is shared with search. Dragging is off while filtered: `reorderDay` needs every entry of the day. Balance and By category are not filtered. 255 tests pass, analyzer clean.
Then "[two chosen categories] will be having a bubble activate, and if I want to remove it, I just click the bubble and the bubble deactivate, and vice versa": the "Only: …" line became `CategoryBubbles`, one FilterChip per chosen category (key `bubble-<group>-<name>`). A tap turns it off or on, it stays in place. `AccountView` keeps `_chosen` (has a bubble) and `_active` (is on) apart; none on shows every entry; a newly picked one starts on; Clear filters takes all bubbles away.
Then "If all bubble is deactivate … make something to alert user there's no filter on": with bubbles there but none on, a `NoteBox` (key `no-filter-note`) shows under them. `NoteBox` moved from the entry form to `widgets/note_box.dart`.
Then "There's search on the main page right, why dont person screen have too?": a search bar (key `search-person`) at the top of the person screen opens `SearchView(accountId:)`. "I barely know there's a search icon there": the main screen's magnifier became the same bar, `widgets/search_bar_button.dart` (key `open-search`, hidden while there are no people). It starts new with only that person; Clear filters keeps the person; closing brings the main screen's last search back (`SearchViewModel.start` / `close(screen)`). Search results have hairlines too.
Then "update the category so it'll having icon too": `widgets/category_icon.dart` picks the icon from the words in the name (EN + ID, whole words, narrow lines first); an unknown name shows its first letter. Not saved: the data, the Sheet and Code.gs stay as they are. Shown in By category, Choose categories, the bubbles, Settings → Categories, the entry form's and search's category menus (`MenuChoice.leading`), and Reports. Entry rows keep the arrow. The bubbles now look like the entry form's date chips (tint, primary text and border when on; no check mark).
