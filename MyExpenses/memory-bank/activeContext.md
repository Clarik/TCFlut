# Active context

Last update: 2026-11-26.

## Now

Local-first plan done, plus rounds the user asked for (2026-11-26):
- Round 2 (commit `9f05a61`): Indonesian language with a settings button, and small changes (Settle up, amount preview, sign-in polish).
- Round 3 (commit `efe49b0`): remove one entry, with "Recently deleted" for 24 hours.
- Round 4 (commit `f079600`): Android SDK + JDK, cents with a "Show cents" setting, `PJ/README.md` setup guide, lower memory for Android builds.
- Round 5: the redesign below. Built, 81 tests pass, analyzer clean.

The release build is served at `http://localhost:8080` (`python3 -m http.server 8080 --bind 127.0.0.1` in `build/web`) for the user's check. It stops when the session ends.

## Round 5: the redesign (built)

The user's words: entries are only "I sent them" / "They sent me", each with a category; "don't make the things too complicated"; no own lunch or bills; "I sent to they(single) and they(single) sent to me"; "personal app only for me myself" (no members); "the report I want is for example my mom owe me some money, my father owe me some money and my sister or friend owe me some money, that's it". Categories: one list, sorted by recent use, add and delete by the user; a deleted category shows "Deleted category"; adding the same name again shows it again. Entries can be edited (date, amount, category).

What was built:
- Kinds: only `sent` (+amount) and `received` (-amount). Labels use the person's name: "I sent Rina" / "Rina sent me", "Rina owes you" / "You owe Rina". The 7 old kinds, `void`, `linked_id`, the Personal account, members, and the access map are gone.
- Owner only: any other login gets access denied (local: `other@test.local`).
- Main screen = the report: one line per person with the balance. "Add person". Categories and Recently deleted open from the settings gear.
- Person screen: balance, "I sent X" / "X sent me", Settle up, latest 5 entries with ⋮ Edit / Remove, Full history.
- Edit in place (`updateTransaction`): keeps the ID, sets `updated_at`/`updated_by`. Same form as a new entry, title "Edit entry".
- Categories: name only, trimmed, case-insensitive match, max 50 characters; entries store the name; optional ("No category"); no rename; sorted by `last_used_at` (set on add and on save with it). Settings → Categories page, and "New category" in the form. An edit may keep a deleted category, a new entry cannot pick one.
- History: month picker; "By category" totals with You sent / X sent apart (named by size, then No category, then Deleted category); undated entries apart.
- Old local test data is replaced once by new sample data (`local.schema` = `2`), the session is kept.

## Next steps (wait for the user)

1. The user checks round 5 in the browser.
2. Android: no phone was connected; installing the APK on a real phone is for the user. The APK was not rebuilt for round 5.
3. Bigger ideas offered but not asked for (each needs a new server action): rename or delete a person, search history, backup/export of local data.
4. Later phases: remote mode (Supabase), `server/` with the `ledger` function.

## Decisions

- Folder renamed from `family_expenses` to `MyExpenses` at the user's request.
- `memory-bank/` is in git since 2026-11-26 (the user said "Commit the bank it's fine"). Keep it updated and commit it with each change.
- Android: the first full APK build crashed WSL (out of memory); the user asked to lower build memory. Gradle limits are in `android/gradle.properties`, and APKs are built for arm64 only (see techContext).
- Windows is in dark mode, so the app shows the dark theme there.
- Language: only English and Indonesian (user's words: "only english and indonesia only"). Gear at the top right of the main screens. Picking a language closes the dialog and changes the app at once.
- Remove ("one entry" was the user's choice): removed entries are restorable for 24 hours (`deletedEntryLifetime`), then deleted for good.
- Cents: `amount_minor` is cents (1250 = 12.50). "Show cents" is off by default; off shows amounts rounded down (floor, also below zero: -12.50 -> -13). Balances and totals always keep the cents. The "You entered" preview shows typed cents even when hidden. Input accepts "." or "," before at most 2 cent digits; "1.500" is refused (3 digits). Max amount 999,999,999,999.99.
- Saving an edit with no change just closes the form.
- A new entry's date defaults to today, for both directions.

## Not done (later phases)

Remote mode (Supabase Auth, `ledger` Edge Function), Google Sheets, Firebase Hosting, the `server/` folder, `Yolo.xlsx` import, conflict review for duplicate IDs with different values.
