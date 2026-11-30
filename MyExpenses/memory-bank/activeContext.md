# Active context

Last update: 2026-11-30.

## Now

Local-first plan done, plus rounds the user asked for (2026-11-26):
- Round 2 (commit `9f05a61`): Indonesian language with a settings button, and small changes (Settle up, amount preview, sign-in polish).
- Round 3 (commit `efe49b0`): remove one entry, with "Recently deleted" for 24 hours.
- Round 4 (commit `f079600`): Android SDK + JDK, cents with a "Show cents" setting, `PJ/README.md` setup guide, lower memory for Android builds.
- Round 5 (commit `d887b7d`): the redesign below. 81 tests.
- Round 6 (commit `1f35fbe`, 2026-11-27): sort, themes, date range, colors, one-tap Settle with Undo. The user then said "It's already good enough". The open questions below were not answered yet.
- Round 7 (commit `bde5f39`, 2026-11-27): rename and remove a person, rename a category, short balance text. 121 tests.
- Round 8 (2026-11-30): main screen totals, quick add, search with filters, reports with 4 charts, a Google Sheet placeholder page, APK rebuilt. 148 tests pass, analyzer clean.

The release build is served at `http://localhost:8080` (`python3 -m http.server 8080 --bind 127.0.0.1` in `build/web`) for the user's check. It stops when the session ends.

## Round 8: totals, quick add, search, reports, Google Sheet page (built)

The user's words: "my target is using google sheet … what if you made some sync method to sync with the google sheet"; "add total on main screen, quick add, search and filter, share a summary, repeating entries"; reports "especially the charts I'll need that"; "please rebuild the apk in the end". Answers to the questions: connect with an **Apps Script link**; sync = mirror + restore, but "make a scratch button only without the real usage" → **Settings page + buttons**; repeating entries and share: **dropped** ("drop this first", "drop this too"); charts: all four (by month, by category, balance over time, by person). The user said "please ask first if there's uncertainty".

What was built (and the choices made):
- Totals card on top of the main screen: People owe you / You owe (red, gray at 0) and "Reports and charts". Sums come from `AccountList.owedToYouMinor` / `youOweMinor`.
- Quick add: FAB "New entry" (key `quick-add`) above "Add person". The entry form gets a Person dropdown (`person`) and "New person" (`new-person`); with one person, they are picked. Snackbar "Saved: You sent Dad, 50,000." on the main screen.
- Search: magnifier in the main app bar (`open-search`). Words (all must match: name, note, category, or digits of the whole amount), filters person / category (incl. none, deleted) / kind / date range, count and totals. Server action `searchTransactions`.
- Reports: period (last 6 / 12 months (default), this year, last year, all time) and person. Totals, by month (tap a month), by category, by person (everyone only), balance over time (everyone = net balance; tap or drag). Charts are own widgets/CustomPainter, no package. Server action `getReport`.
- Google Sheet page (Settings → Google Sheet): link (must be `https://script.google.com/…/macros/…/exec`) and secret key saved on the device only; Sync now / Restore from Sheet only say "not available yet". Nothing is sent.

## Round 7: people and category changes

The user's words: "1. Modify categories name 2. Remove person 3. Edit person name 4. For the list name in main page, not "Person Name" owes you, but make it owes you, because seems repetitive, the on the top is the person name. Same with you owe person name, why dont you owe?"

What was built (and the choices made):
- Rename a category: Settings → Categories, pencil or tap the name. Every entry with it (also in Recently deleted) gets the new name; the place in the list stays; a name another category has is refused, said in the dialog. Choice: refuse, not merge (ask the user if they want merge).
- Remove a person: person screen ⋮ → Remove person. Confirm (says when not settled), back to the main screen, person + all entries to Recently deleted for 24 hours, Undo in the message, Restore in Recently deleted. Same model as removing one entry.
- Edit name: person screen ⋮ → Edit name. Same dialog as Add person. Duplicate names are allowed (as for add).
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
- Person screen: balance, "I sent X" / "X sent me", Settle up (replaced by Settle in round 6), latest 5 entries with ⋮ Edit / Remove, Full history.
- Edit in place (`updateTransaction`): keeps the ID, sets `updated_at`/`updated_by`. Same form as a new entry, title "Edit entry".
- Categories: name only, trimmed, case-insensitive match, max 50 characters; entries store the name; optional ("No category"); no rename; sorted by `last_used_at` (set on add and on save with it). Settings → Categories page, and "New category" in the form. An edit may keep a deleted category, a new entry cannot pick one.
- History: month picker; "By category" totals with You sent / X sent apart (named by size, then No category, then Deleted category); undated entries apart.
- Old local test data is replaced once by new sample data (`local.schema` = `2`), the session is kept.

## Next steps (wait for the user)

1. The user checks round 8 in the browser and on the phone (APK rebuilt 2026-11-30). Open questions: round 6 list above; merge on a taken category name; is the default report period (last 12 months) right; should Everyone's balance chart be the net balance.
2. Google Sheet sync for real: needs the user's Apps Script. Plan: mirror every change, and restore on a new device. The user's "fourth step" from the round 8 list is for later.
3. Dropped for now (the user may ask again): repeating entries, share a summary.
4. Later phases: remote mode (Supabase), `server/` with the `ledger` function.

## Decisions

- Folder renamed from `family_expenses` to `MyExpenses` at the user's request.
- `memory-bank/` is in git since 2026-11-26 (the user said "Commit the bank it's fine"). Keep it updated and commit it with each change.
- Android: the first full APK build crashed WSL (out of memory); the user asked to lower build memory. Gradle limits are in `android/gradle.properties`, and APKs are built for arm64 only (see techContext).
- Windows is in dark mode, so the app shows the dark theme there while the theme is "Same as device".
- Language: only English and Indonesian (user's words: "only english and indonesia only"). Gear at the top right of the main screens. Picking a language closes the dialog and changes the app at once.
- Remove ("one entry" was the user's choice): removed entries are restorable for 24 hours (`deletedEntryLifetime`), then deleted for good.
- Cents: `amount_minor` is cents (1250 = 12.50). "Show cents" is off by default; off shows amounts rounded down (floor, also below zero: -12.50 -> -13). Balances and totals always keep the cents. The "You entered" preview shows typed cents even when hidden. Input accepts "." or "," before at most 2 cent digits; "1.500" is refused (3 digits). Max amount 999,999,999,999.99.
- Saving an edit with no change just closes the form.
- A new entry's date defaults to today, for both directions.

## Not done (later phases)

Remote mode (Supabase Auth, `ledger` Edge Function), Google Sheets (only the placeholder page exists), Firebase Hosting, the `server/` folder, `Yolo.xlsx` import, conflict review for duplicate IDs with different values.
