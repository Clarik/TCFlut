# Active context

Last update: 2026-11-26.

## Now

Local-first plan done, plus two rounds the user asked for (2026-11-26):
- Round 2 (commit `9f05a61`): Indonesian language with a settings button, and five small changes (Settle up, Fix this entry, category suggestions, amount preview, sign-in polish).
- Round 3: remove one entry, with "Recently deleted" for 24 hours (Undo in the snackbar, Restore on the bin screen). Commit `efe49b0`.
- Round 4: Android SDK + JDK installed, PATH set, cents with a "Show cents" setting, `PJ/README.md` setup guide for a new PC, lower memory for Android builds. 79 tests pass, analyzer clean.

The release build is served at `http://localhost:8080` (`python3 -m http.server 8080 --bind 127.0.0.1` in `build/web`) for the user's check. It stops when the session ends. Check Chrome is closed and its temp profile deleted.

## Next steps (wait for the user)

1. The user checks the app and gives feedback.
2. No open questions. Android: no phone was connected; installing the APK on a real phone is for the user.
3. Bigger ideas offered but not asked for (each needs a new server action): rename or hide an account, spending by category, search history, backup/export of local data.
4. Later phases: remote mode (Supabase), `server/` with the `ledger` function.

## Decisions

- Folder renamed from `family_expenses` to `MyExpenses` at the user's request. Both plan files now say `flutter create --platforms=web,android --project-name my_expenses MyExpenses`.
- `memory-bank/` is in git since 2026-11-26 (the user said "Commit the bank it's fine"). `PJ/.gitignore` was removed. Keep it updated and commit it with each change.
- Android: SDK installed and licenses accepted on the user's request ("You can install the android sdk and the flutter"). The first full APK build crashed WSL (out of memory); the user asked to lower build memory. Gradle limits are now in `android/gradle.properties`, and APKs are built for arm64 only (see techContext).
- Personal history includes `party_paid_for_me` entries from tracked accounts (they count as own spending).
- The UI hides "Void" and "Fix" on voided entries. Repeating a void is shown with the "lose the next reply" tool + Retry, and in the repository test with two request IDs.
- Windows is in dark mode, so the app shows the dark theme there.
- Language: only English and Indonesian (user's words: "only english and indonesia only"). Gear at the top right of the main screens. Picking a language closes the dialog and changes the app at once.
- Remove ("one entry" was the user's choice): owner only. Also allowed for voided entries (its void row goes too). A void row alone cannot be removed. Removed entries are restorable for 24 hours (`deletedEntryLifetime`), then deleted for good. Link to "Recently deleted" sits on the dashboard next to "Recent entries" (owner only).
- Cents: `amount_minor` is cents (1250 = 12.50). "Show cents" is off by default; off shows amounts rounded down (floor, also below zero: -12.50 -> -13). Balances and totals always keep the cents. The "You entered" preview shows typed cents even when hidden, so the user sees what is saved. Input accepts "." or "," before at most 2 cent digits; "1.500" is refused (3 digits), so a thousands separator is never read as cents. Max amount 999,999,999,999.99.
- Fix works only for kinds the owner can record in that account (`ownerKindsFor`); imported kinds (opening balance, old record) can only be voided. Saving a fix with no change just closes the form.

## Not done (later phases)

Remote mode (Supabase Auth, `ledger` Edge Function), Google Sheets, Firebase Hosting, the `server/` folder, `Yolo.xlsx` import, conflict review for duplicate IDs with different values.
