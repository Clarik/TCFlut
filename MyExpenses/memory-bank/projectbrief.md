# Project brief

## Goal

Run `PJ/Local_First_Plan.md`: build the expense app on this computer first, with data on the device and fake test logins. No Supabase, Google Sheets, or Firebase yet. The full design is in `PJ/Family_Expense_App_Plan.md` (balance rules, API actions, access rules, screens, checks).

## User requests (2026-11-26)

- Run the local-first plan from start to end. The user checks the app only at the very end, so work without stopping to ask.
- Use the git repo `https://github.sec.samsung.net/c-linadi/TCFlut.git`.
- Name the app **MyExpenses**, not `family_expenses`. Folder `PJ/MyExpenses`. Dart package `my_expenses` (package names must be lowercase). Screens show "MyExpenses".
- Keep this memory bank in the MyExpenses folder.

## Rules for this project

- Session is private (see `/home/clinadi/MiniProject/.claude/rules/private-session.md`): never write to `~/.claude/projects/-home-clinadi-MiniProject/memory/`. This memory bank exists because the user asked for it directly.
- Replies to the user: B2-level English, short sentences.

## Out of scope for now

Supabase, Google Sheets, Firebase Hosting, the `server/` folder, the `Yolo.xlsx` import (waits for the live Sheet).
