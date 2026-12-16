# MyExpenses: QA analysis and test suite

Version: branch `qa-review-2026-12-16`, 2026-12-16. App state: local-first mode (data on the device, test logins), Flutter 3.50.1, web and Android.

**Out of scope:** Google Sheet sync. Only the placeholder page exists, and it is being wired separately. Remote mode (Supabase) is not built yet.

**How to read the tables**
- **Type:** P = positive, N = negative, B = boundary value, E = edge case.
- **Auto:** ✓ = an automated test already covers it, ★ = test added on this branch, – = manual check only.
- Test data: the sample data that a new install starts with. People: **Mom** owes you 400,000, **Dad** owes you 250,000, you owe **Rina** 200,000, **Sam** is settled (0). Categories, newest first: Pay back, Groceries, Bills, Transport.
- Logins: `owner@test.local` / `owner123` (the owner), `other@test.local` / `other123` (a valid login that is not the owner).
- Local test tools (beaker icon on the main screen): **lose the next reply** (simulates a timeout after the save) and **reset sample data**.

---

## 1. Core modules and user flows

There is one role with data access: **the owner**. A second, signed-in login that is not the owner exists only to test refusals. A signed-out visitor sees only the sign-in screen.

| # | Module | What it does | Main screens / widgets |
|---|---|---|---|
| M1 | Authentication and session | Sign in, keep the session after a restart, sign out, access denied for non-owners | `sign_in_view`, `access_denied_view`, `AuthViewModel`, `LocalAuthRepository` |
| M2 | Main screen (people list) | One line per person with the short balance, totals card, Settle per line, Add person, quick add, search, reports | `dashboard_view` |
| M3 | People | Add, rename, remove (to Recently deleted), restore; one name per person | `person_dialog`, `person_actions` |
| M4 | Person screen | Card with balance and Settle, "I sent" / "sent me", period filter, totals by category, entries by day, drag to order, paging | `account_view`, `history_sections` |
| M5 | Entries | New, quick add, edit, remove with Undo, Settle with Undo, Settled mark | `entry_form_view`, `entry_actions`, `entry_tile` |
| M6 | Categories | One list sorted by last use; add, rename, delete; "Deleted category" | `categories_view`, `category_dialog` |
| M7 | Recently deleted | Removed entries and people for 24 hours; restore | `recently_deleted_view` |
| M8 | Search | Words over note, category, person, amount digits; filters for person, category, direction, dates | `search_view`, `SearchViewModel` |
| M9 | Reports | Period, person, totals, 4 charts | `reports_view`, `charts`, `ReportViewModel` |
| M10 | Settings | Language (EN/ID), theme (device, light, dark, ocean), show cents, entry order, panels | `settings_button`, `SettingsViewModel` |
| M11 | Server rules (local stand-in) | Auth check on every call, input checks, idempotent request IDs, balances, bin expiry, data upgrade | `LocalLedgerRepository`, `LocalStore`, `balance_rules`, `report_rules` |

### End-to-end journeys (owner)

1. **First use:** open app → sign-in → sign in → main screen with sample people and totals.
2. **Record money:** main screen → person → "I sent" → amount, date, category, note → Save → balance and totals change → entry under its day.
3. **Quick add:** main screen → New entry → pick a person (or New person) → Save → message "Saved: …".
4. **Fix a mistake:** person → tap the entry (or ⋮ → Edit) → change → Save. Or ⋮ → Remove → Undo, or restore later from Recently deleted.
5. **Settle:** person card or main-screen line → Settle → balance 0, entry marked "Settled" → Undo within 8 seconds.
6. **Review:** person → Show (month / date range) → totals by category → entries. Or Search, or Reports and charts.
7. **Housekeeping:** Settings → Categories (rename, delete), Recently deleted (restore), language, theme, cents.
8. **Leave:** Settings → Sign out → confirm → sign-in screen, no data in memory.

### Journeys for the other roles

- **Signed-out visitor:** any start → sign-in screen only. No data is loaded.
- **Non-owner login:** sign in → "No access" screen with their email and Sign out. Every server action is refused with 403.

---

## 2. Detailed test cases

### M1. Authentication and session

| ID | Title | Preconditions | Steps | Expected result | Type | Auto |
|---|---|---|---|---|---|---|
| AUTH-01 | Owner signs in | Signed out | Enter owner email and password, tap Sign in | Main screen with people and totals | P | ✓ |
| AUTH-02 | Enter moves on, then signs in | Signed out | Type email, press Enter, type password, press Enter | Focus moves to the password, then sign-in runs | P | ✓ |
| AUTH-03 | Eye button shows the password | Signed out | Type a password, tap the eye | The password shows as plain text; tap again hides it | P | ✓ |
| AUTH-04 | Wrong password | Signed out | Owner email, password `wrong` | "Wrong email or password." No data shown | N | ✓ |
| AUTH-05 | Empty fields | Signed out | Tap Sign in with empty email or empty password | "Enter your email and password." No call is made | N | – |
| AUTH-06 | Email case and spaces | Signed out | `  OWNER@Test.Local ` + right password | Signs in (email is trimmed and lower-cased) | E | – |
| AUTH-07 | Password is exact | Signed out | `owner123 ` (space at the end) | Refused; the password is not trimmed | E | – |
| AUTH-08 | Non-owner login | Signed out | Sign in as `other@test.local` | "No access" screen with the email; no people listed | N | ✓ |
| AUTH-09 | Session survives a restart | Signed in | Reload the page / restart the app | Main screen opens without sign-in | P | ✓ |
| AUTH-10 | Sign out clears everything | Signed in | Settings → Sign out → confirm | Sign-in screen; Back does not return to data; nothing in memory | P | ✓ |
| AUTH-11 | Double tap on Sign in | Signed out | Tap Sign in twice fast | One sign-in; button busy while it runs | E | – |
| AUTH-12 | Sign-out in another tab | Owner signed in on tab A and tab B | Sign out on tab B, then tap a person on tab A | Tab A goes to sign-in and says "You were signed out. Please sign in again." | E | ★ |
| AUTH-13 | Other login in another tab | Owner signed in on tab A | On tab B sign out, sign in as `other@test.local`; act on tab A | Tab A is signed out (no owner data is served to it) | E | ★ |
| AUTH-14 | Late reply after sign-out | Signed in, slow load | Sign out while a list is loading | The late reply is dropped; nothing shows after sign-out | E | ✓ |

### M2. Main screen

| ID | Title | Preconditions | Steps | Expected result | Type | Auto |
|---|---|---|---|---|---|---|
| DASH-01 | List and short balances | Sample data | Open the main screen | Mom "Owes you 400,000", Rina "You owe 200,000" in red, Sam "Settled" in grey; sorted by name | P | ✓ |
| DASH-02 | Totals card | Sample data | Look at the top | People owe you 650,000; You owe 200,000 (red); 0 shows grey | P | ✓ |
| DASH-03 | Empty list | Remove every person | Open the main screen | "No people yet. Use Add person …"; totals 0 | E | – |
| DASH-04 | Settle from a line | Mom owes 400,000 | Tap Settle on Mom's line | Mom "Settled"; message with Undo; totals change | P | ✓ |
| DASH-05 | Settle hidden at 0 | Sam at 0 | Look at Sam's line | No Settle button | B | ✓ |
| DASH-06 | Last line not under the button | Many people | Scroll to the end | Add person (the last row of the people card) is not under the New entry button | E | – |
| DASH-08 | Start empty | Sample data | Test tools (flask) → Start empty: delete all data → Delete all | No people, no categories, empty bin; "All data deleted. Add a person to start."; still empty after reopening; settings kept | P | ★ |
| DASH-09 | Start empty, Cancel | Sample data | Test tools → Start empty → Cancel | Nothing changes | N | ★ |
| DASH-07 | Load error | Make the list call fail | Open the main screen | Error text with Try again; Try again reloads | N | – |

### M3. People

| ID | Title | Preconditions | Steps | Expected result | Type | Auto |
|---|---|---|---|---|---|---|
| PPL-01 | Add a person | Signed in | Add person (last row of the people card) → "Kim" → Save | Kim on the list, "Settled" | P | ✓ |
| PPL-02 | Empty or spaces-only name | Add dialog open | Save with "" or "   " | "Enter a name." Dialog stays open | N | ✓ |
| PPL-03 | Taken name, any case | Mom exists | Add " mom " | "There is already a person called …" under the field | N | ✓ |
| PPL-04 | Longest name | Add dialog | Type 101 characters | Field stops at 100; save works | B | ✓ |
| PPL-05 | Emoji at the limit | Add dialog | Paste 99 letters + one emoji | The emoji is not cut in half; the server accepts the name | B | ✓ |
| PPL-06 | Lost reply then Retry | Test tool "lose next reply" on | Add "Lee", then Retry | One Lee only (same request ID) | E | ✓ |
| PPL-07 | Lost reply then Cancel | As PPL-06 | Cancel instead of Retry | Lists reload; Lee shows if the save happened | E | ✓ |
| PPL-08 | Dialog cannot close while saving | Slow save | Tap outside / Back while saving | Dialog stays until the reply | E | ✓ |
| PPL-09 | Rename | Person screen of Dad | Pencil → "Father" → Save | New name everywhere; balance and entries unchanged | P | ✓ |
| PPL-10 | Rename to the same name / other case | Dad | Rename to "Dad", then "DAD" | First: no change. Second: saved as "DAD" | E | – |
| PPL-11 | Rename to a taken name | Dad, Mom | Rename Dad to "Mom" | Refused with the "already a person" text | N | ✓ |
| PPL-12 | Remove with Undo | Dad owes 250,000 | Trash → confirm (warns not settled) → Undo | Dad back with the same balance and entries | P | ✓ |
| PPL-13 | Restore from Recently deleted | Dad removed | Settings → Recently deleted → Restore Dad | Dad back with all entries | P | ✓ |
| PPL-14 | Restore when the name is taken | Remove Dad, add a new "Dad" | Restore the old Dad | Refused: "Rename or remove that person first" | N | ✓ |
| PPL-15 | Removed person in search/reports | Dad chosen as filter in Search and Reports | Remove Dad | Filters fall back to everyone; Dad's entries hidden | E | ✓ |
| PPL-16 | Person removed in another tab | Tab A on Dad's screen | Remove Dad in tab B; add an entry for Dad in tab A | Refused; screen reloads; "This person is not in the list any more." | E | ✓ |

### M4. Person screen

| ID | Title | Preconditions | Steps | Expected result | Type | Auto |
|---|---|---|---|---|---|---|
| ACC-01 | Card | Open Mom | Look at the card | Avatar letter, name, "Owes you 400,000", Settle, pencil, trash | P | ✓ |
| ACC-02 | Entries grouped by day | Mom has entries on 3 days | Scroll | A date header per day; undated last under "Date not recorded" | P | ✓ |
| ACC-03 | Show one month | Mom | Show → pick a month | Only that month's entries; totals by category for that month; undated hidden | P | ✓ |
| ACC-04 | Date range, both days included | Entries on 1st and 15th | Show → Date range 1st–15th | Both entries listed | B | ✓ |
| ACC-05 | Range calendar | Range popup open | Tap year → pick year → pick month → tap start and end → Save | Range set; a third tap starts over; tap outside closes | P | ✓ |
| ACC-06 | Range ends before start | Range popup | Tap a day before the start | It becomes the new start (no invalid range is sent) | E | ✓ |
| ACC-07 | Month with no entries left | A month is chosen, remove its last entry | Look at Show | The month stays chosen; "No entries in this period." | E | ✓ |
| ACC-08 | Sort | Several days | Sort → Oldest date first | Days flip; order inside a day stays | P | ✓ |
| ACC-09 | Drag inside a day | 3 entries on one day | Long-press an entry, drag up | New order saved and kept after reload | P | ✓ |
| ACC-10 | Drag stops at the day edge | Two days | Drag an entry past its day | It stops at the first/last place of its day | B | ✓ |
| ACC-11 | New entry goes on top of its day | Ordered day | Add an entry with that date | It is first in the day | E | ✓ |
| ACC-12 | Paging | 40+ days of entries | Open and scroll | Whole days fill the page; more days on scroll; no cut day | E | ✓ |
| ACC-13 | Drag while saving | Slow save | Try to drag during a save | Drag is off | E | – |
| ACC-14 | Day changed in another tab | Tab B adds an entry on the same day | Drag in tab A | Refused, list reloads with the current order | E | ✓ |

### M5. Entries

| ID | Title | Preconditions | Steps | Expected result | Type | Auto |
|---|---|---|---|---|---|---|
| ENT-01 | I sent | Open Sam | I sent → 50000 → Save | Sam "Owes you 50,000"; entry red "−50,000" | P | ✓ |
| ENT-02 | Sent me, no date | Kim at 300 | Sent me → 400, clear date → Save | "You owe 100"; entry under "Date not recorded" | P | ✓ |
| ENT-03 | Date defaults to today | New entry | Open the form | Date = today, both directions | P | ✓ |
| ENT-04 | Amount 0, empty, letters | Form | Save with "", "0", "abc" | "Enter an amount above zero, like 1500 or 12.50." (letters cannot be typed) | N | ✓ |
| ENT-05 | Cents | Form | 12.5 | Preview "You entered 12.50"; saved 12.50; shown as 12 when cents are off | P | ✓ |
| ENT-06 | Three cent digits | Form | 12.505 | Refused | B | ✓ |
| ENT-07 | Largest amount | Form | 9999999999999.99 | Saved | B | ✓ |
| ENT-08 | Above the largest | Form | 99999999999999 | "The largest amount is 999,999,999,999.99." | B | ✓ |
| ENT-09 | Thousands separators | Form | 1.500.000 / 1,500,000 / 1.500.000,50 / 1,500.50 | Read as 1,500,000 / 1,500,000 / 1,500,000.50 / 1,500.50 | P | ★ |
| ENT-10 | One group is unclear | Form | 1.500 | Refused with the usual hint (could be 1500 or 1.50) | N | ★ |
| ENT-11 | Error clears when fixed | Save failed on a wrong amount | Type a right amount | The error goes away while typing; the preview shows | E | ★ |
| ENT-12 | Longest note | Form | Paste 600 characters | Field stops at 500; saves | B | ✓ |
| ENT-13 | Note with spaces only | Form | Note "   " | Saved with no note | E | – |
| ENT-14 | Category from the list | Form | Pick Groceries → Save | Saved; Groceries moves to the top of the list | P | ✓ |
| ENT-15 | New category from the form | Form | New category "Food" | Added, picked, top of the list | P | ✓ |
| ENT-16 | Category deleted in another tab | Form open with Bills | Delete Bills in tab B, Save in tab A | Refused, lists reload, Bills no longer offered | E | – |
| ENT-17 | Quick add, no person | Main → New entry | Save without a person | "Choose a person." | N | ✓ |
| ENT-18 | Quick add, new person | Main → New entry | New person "Lee" → amount → Save | Lee added and picked; "Saved: …" message | P | ✓ |
| ENT-19 | Quick add lost reply, Back | Lose next reply | Save, then Back | Lists reload; one entry at most | E | ✓ |
| ENT-20 | Edit | Entry 150 | Edit → 100 → Save, twice | Balance from the server each time; same ID | P | ✓ |
| ENT-21 | Edit with no change | Entry | Edit → Save | Form closes, nothing saved | E | ✓ |
| ENT-22 | Edit keeps a deleted category | Entry with deleted "Food" | Edit the amount only | Saves; still "Deleted category" | E | ✓ |
| ENT-23 | Edit date moves it to the top of the new day | Ordered day | Change the date | Top of the new day | E | ✓ |
| ENT-24 | Remove with Undo | Entry | ⋮ → Remove → confirm → Undo | Entry back, balance back | P | ✓ |
| ENT-25 | Settle with Undo | Mom 400,000 | Settle → Undo | "Settled" then 400,000 again; the entry goes to Recently deleted | P | ✓ |
| ENT-26 | Settle lost reply, Retry | Lose next reply | Settle → Retry | One payment only | E | ✓ |
| ENT-31 | Settle above the largest entry | Balance 1,999,999,999,999.98 | Settle | "This balance is too large to settle in one entry. The largest entry is 999,999,999,999.99. Record the payment in parts." Nothing saved | B | ★ |
| ENT-27 | Settled mark kept | Settle entry | Edit, remove, restore it | "Settled" tag stays each time | E | ✓ |
| ENT-28 | Form popup closes outside | Form open | Tap outside / Back | Closes, not while saving | P | ✓ |
| ENT-29 | Date far in the past | Entry dated 1999 | Edit → date picker | Picker opens (limits widen to the date) | B | – |
| ENT-30 | Double tap Save | Form | Tap Save twice fast | One entry | E | – |

### M6. Categories

| ID | Title | Preconditions | Steps | Expected result | Type | Auto |
|---|---|---|---|---|---|---|
| CAT-01 | Sorted by use | Save with Food, then Transport | Open the list | Transport first | P | ✓ |
| CAT-02 | Add existing name, other case | "Food" exists | Add "food" | No new row; "Food" moves to the top; spelling kept | E | ✓ |
| CAT-03 | Delete, then add again | Entries with Food | Delete Food; add "food" | Entries show "Deleted category", then "food" | P | ✓ |
| CAT-04 | Rename | Bills | Rename to "Utilities" | Entries (also in Recently deleted) show Utilities; place in list kept | P | ✓ |
| CAT-05 | Rename to a taken name | Bills, Groceries | Rename Bills to "groceries" | "There is already a category called …" | N | ✓ |
| CAT-06 | Empty name | Dialog | Save "" | "Enter a name." | N | ✓ |
| CAT-07 | Longest name | Dialog | 51 characters | Field stops at 50 | B | ✓ |
| CAT-08 | Empty list | Delete all | Open Categories | "No categories yet. …" | E | – |
| CAT-09 | Messages inside the popup | Categories popup | Make an error | The message shows inside the popup, buttons stay usable | P | ✓ |

### M7. Recently deleted

| ID | Title | Preconditions | Steps | Expected result | Type | Auto |
|---|---|---|---|---|---|---|
| BIN-01 | Lists entries and people | One entry and one person removed | Open Recently deleted | People section, then entries; "N hours left" | P | ✓ |
| BIN-02 | Restore an entry | Removed entry | Restore | Back in the account with its balance | P | ✓ |
| BIN-03 | 24-hour limit | Removed 24 h ago | Open / restore | Not listed; restore refused | B | ✓ |
| BIN-04 | Last hour | Removed 23.5 h ago | Open | "Less than 1 hour left" | B | – |
| BIN-05 | Entry of a removed person | Remove entry, then its person | Open bin | Entry hidden; comes back with the person | E | ✓ |
| BIN-06 | Person expires | Person removed 24 h ago | Open bin | Person and all their entries gone for good | B | ✓ |
| BIN-07 | Empty | Nothing removed | Open | "Nothing was removed in the last 24 hours." | E | ✓ |
| BIN-08 | Reset sample data | Items in the bin | Test tools → Reset | Bin empty, sample data back | P | ✓ |

### M8. Search

| ID | Title | Preconditions | Steps | Expected result | Type | Auto |
|---|---|---|---|---|---|---|
| SRCH-01 | Word in a category | Sample | Search "groceries" | Only matching entries, count and totals | P | ✓ |
| SRCH-02 | All words must match | Sample | "mom groceries" | Only Mom's grocery entries | P | ✓ |
| SRCH-03 | Amount digits | 150,000 entry | "150" | Found (digits of the whole amount) | P | ✓ |
| SRCH-04 | Amount with cents | 1,500.50 entry | "1.500,50" and "1,500.50" | Found in both languages | E | ✓ |
| SRCH-05 | Filters | Sample | Person Mom + direction "You received" + dates | Only those; Clear resets all | P | ✓ |
| SRCH-06 | No category / Deleted category | Mixed entries | Category filter "No category", then "Deleted" | Only those groups | E | ✓ |
| SRCH-07 | No results | Sample | "zzzz" | "No entries match." | E | ✓ |
| SRCH-08 | Text over 500 | Search | Paste 600 characters | Field stops at 500 | B | ✓ |
| SRCH-09 | Updates after a change | Search open | Add a matching entry (another screen/tab) | Results update | E | ✓ |

### M9. Reports

| ID | Title | Preconditions | Steps | Expected result | Type | Auto |
|---|---|---|---|---|---|---|
| REP-01 | Default period | Sample | Open Reports | Last 6 months; totals and 4 charts | P | ✓ |
| REP-02 | Tap a month | Sample | Tap a month bar | Month detail text | P | ✓ |
| REP-03 | One person | Sample | Person = Mom | Charts for Mom only; no "by person" chart | P | ✓ |
| REP-04 | Empty months | Period with no entries | Last year | Month chart "No data" | E | ✓ |
| REP-05 | All time with undated | Undated entries | All time | Undated count in totals, not in months or the balance line | E | ✓ |
| REP-06 | Balance line drag | Sample | Drag on the balance chart | Detail follows; last date right-aligned | P | ✓ |
| REP-07 | Year turn | Today = January | Last 12 months | Months from February last year to January | B | ✓ |

### M10. Settings

| ID | Title | Preconditions | Steps | Expected result | Type | Auto |
|---|---|---|---|---|---|---|
| SET-01 | Language | English | Settings → Bahasa Indonesia | Whole app in Indonesian at once; kept after restart | P | ✓ |
| SET-02 | Theme | Device theme | Pick Dark, Ocean | Changes at once; kept after restart | P | ✓ |
| SET-03 | Show cents | Off | Turn on | Every amount shows 2 cent digits | P | ✓ |
| SET-04 | Unknown saved value | Saved theme "neon" | Start the app | Falls back to "Same as device" | E | ✓ |
| SET-05 | Panels are popups | Settings | Open Categories, Recently deleted | Popups, as wide as 560 max, close button | P | ✓ |

### M11. Server rules and stored data

| ID | Title | Preconditions | Steps | Expected result | Type | Auto |
|---|---|---|---|---|---|---|
| SRV-01 | No session → 401 | No session | Call every action | All fail "not signed in" | N | ✓ |
| SRV-02 | Non-owner → 403 | Other login | Call every action | All fail "forbidden"; nothing changes | N | ✓ |
| SRV-03 | Same request ID | — | Create the same entry twice with one ID | One entry, counted once | E | ✓ |
| SRV-04 | Bad date | — | `2026-02-30`, `2026-13-01` | 400 | N | ✓ |
| SRV-05 | Half a range / month + range | — | Only `from`; month and range together; from after to | 400 | N | ✓ |
| SRV-06 | Reopen keeps data | Data saved | Restart | Same data | P | ✓ |
| SRV-07 | Two tabs never write over each other | Two tabs | Change data in both | Both changes kept | E | ✓ |
| SRV-08 | Old data replaced once | Pre-v2 data | Start | Sample data, session kept, once | E | ✓ |
| SRV-09 | Newer data is never wiped | Data saved by a newer version (schema 3) | Start an older build | Data kept | E | ★ |
| SRV-10 | Fixture | `balance_cases.json` | Run tests | Deltas, balances, category totals match | P | ✓ |
| SRV-12 | Storage full | Browser storage full (or Android write refused) | Save an entry | "This device could not save the change. Its storage for this app may be full." Nothing half-saved shows; Retry after space counts it once | N | ★ |
| SRV-11 | Late reply is dropped | Two list loads; older reply arrives last | — | The newer list stays on screen | E | ★ |

---

## 3. Input validation and data integrity

| Field | Empty / null | Limits | Special characters | Invalid format | Duplicates / concurrency |
|---|---|---|---|---|---|
| Email (sign-in) | "Enter your email and password." | — | Trimmed, lower-cased | Any text; a wrong one is "Wrong email or password." | — |
| Password | Same as above | — | Exact match, not trimmed | — | Double tap: one call (busy flag) |
| Person name | "Enter a name." (also spaces only) | 1–100 UTF-16 units; emoji never cut | Any Unicode; trimmed | — | One name per person, any case; checked in add, rename, restore, quick add |
| Category name | "Enter a name." | 1–50 | Trimmed; case-insensitive match | — | Add of an existing name reuses it; rename to a taken name refused |
| Amount | Refused | > 0 and ≤ 999,999,999,999.99; 2 cent digits | Only `0-9 . ,` can be typed; 20 characters | "1.500" alone, "12.505", "1.500.000.50" refused | Same draft keeps its request ID: counted once |
| Date | Allowed (Date not recorded) | Picker 2000 → 5 years ahead, widened for old dates | — | Server: only real `YYYY-MM-DD` | — |
| Note | Stored as none | 500 UTF-16 units | Trimmed | — | — |
| Search text | Shows everything | 500 | Words split on spaces | — | Newest search wins (ticket) |
| Date range | Both or neither | from ≤ to | — | Not real dates refused (400) | — |

**Data integrity rules to keep testing**
- The view never calculates balances. It shows the server's reply, then reloads.
- Every write that got no reply keeps its request ID. Retry, or the same draft again, cannot count twice.
- A refused write (400) reloads every list, because the screen is often out of date.
- Each list (people, history, categories, bin, search, report) shows only the reply of its newest load.
- Remove and restore save the copy first, so a crash between two saves loses nothing.
- Every action reads the saved data again first, so two tabs do not write over each other.

**File uploads:** the app has none (no attachments or imports yet). Test the `Yolo.xlsx` import when it is built.

---

## 4. Access control and security checks

The app has one data role (the owner). Access control is enforced in the repository ("server"), not only in the screens.

| ID | Check | How | Expected |
|---|---|---|---|
| SEC-01 | Every action checks the session | Repository test with no session, for all 19 actions | 401 for each | 
| SEC-02 | Every action checks the owner | Same with the other login | 403 for each, no change saved |
| SEC-03 | Non-owner UI | Sign in as other | "No access" only; no people loaded |
| SEC-04 | Direct URL | Web: open `localhost:8080/#/anything` | The app has no URL routes; it opens the normal start (sign-in or main screen) |
| SEC-05 | Back after sign-out | Sign out, press browser Back | Stays on sign-in; no data screen comes back |
| SEC-06 | Session ended in another tab | See AUTH-12, AUTH-13 | Next action signs this tab out, with a message ★ |
| SEC-07 | Session expiry (401 from server) | View model test: a call returns 401 | Session cleared, sign-in screen, message "You were signed out…" ★ |
| SEC-08 | Late replies after sign-out | View model test | Dropped |
| SEC-09 | Error texts leak nothing | Force errors | Only fixed texts per error code; server messages are never shown |
| SEC-10 | Sheet secret key | Settings → Google Sheet | Stored on the device only; nothing is sent (sync not built) |

**Known limits of local mode (test again in remote mode):** test passwords are in the app code; data in the browser's localStorage is readable by anyone with the browser profile; no token expiry exists locally. Real JWT expiry, refresh, CORS and server-side owner checks come with Supabase.

---

## 5. UI state and responsiveness checks

| Area | What to check |
|---|---|
| Loading | Progress indicator on sign-in, main screen, person screen, entry form, search, reports, categories, recently deleted. Buttons that write are disabled while saving (Settle, Save, dialogs). |
| Errors | "No reply from the server…" offers Retry and keeps the request. "The server did not accept this…" reloads the lists. "Something went wrong" for unknown errors. Messages inside popups stay inside the popup. |
| Empty states | No people, no entries, no categories, no entries in this period, no dated entries, nothing removed, no search results, month chart "No data". |
| Form state | The error under a field disappears as soon as the value is fixed (after the first failed save). The "You entered" preview shows the exact typed amount. |
| Popups | Entry form, date range, settings panels: tap outside closes (not while saving); Back closes. |
| Colors | Money out red with "−", money in green with "+"; "You owe" red; "Settled" grey; same in light, dark, ocean. |
| Screens | **The layout checker** (`flutter test test/layout_check_test.dart`) opens every screen and popup on 8 screens, in English and Indonesian, with the longest name, the largest amounts, the longest category and note. Browser on a QHD monitor: 2560 and 1280 (half) CSS px wide at Windows 100%, 2048 and 1024 at 125%. Phones: Galaxy A56 412 dp (app and Chrome), vivo V19 / V20 393 dp, a zoomed phone 360 dp (1080 × 2340/2400 screens are 360–412 dp wide, by the phone's display size setting). It fails on an overflow, a text past the screen edge, a covered or off-screen button, and on phones a touch target under 48 × 48 dp; phones are also checked with the keyboard open. It also opens the date dialog, the discard question and the welcome card (after Start empty). Texts are measured in the app's own font (IBM Plex Sans). |
| Real browser | The release build in Chrome at the same sizes (script `qa-layout.js`, see the memory bank): no JavaScript errors, screenshots checked. Manual: zoom the browser (Ctrl + / Ctrl −) while the app is open; the app must redraw over the whole window. |
| Browsers | Chrome and Edge on Windows (web). Android 7+ (minSdk 24) on the Galaxy A56, vivo V19, vivo V20. Keyboard: Enter and Tab on the web; number pad with "." and "," on Android. |
| Your own phone's size | In Chrome on the phone, open a "what is my viewport" page and note the width × height. If it is not 360, 393 or 412 wide, add it to `profiles` in `test/layout_check_test.dart`. |
| Cache | After a new build, the browser may keep the old `main.dart.js`: Ctrl+Shift+R. Serve with `Cache-Control: no-store`. |
| Links | The app has no external links except the Google Sheet link field (checked, not opened). |

---

## 6. Top 5 high-risk areas

1. **Data lives only in the browser or phone storage.** Clearing site data, another browser profile, or a new PC means all records are gone. There is no export yet. Also, web localStorage has a size limit (about 5 MB, roughly 13,000 entries); after that, saves fail with "Something went wrong". *Focus:* backup before real use; test a save when storage is full; the Google Sheet mirror is the planned answer.
2. **Lost replies and retries (counted once).** Settle, quick add and the person dialog each have their own Retry path. A wrong request ID means a doubled payment. *Focus:* "lose the next reply" on every write type, then Retry, Back, Cancel, and closing the form.
3. **Two tabs or two devices at once.** Stale screens, drag order, deleted categories, removed people, sessions. *Focus:* every write on a stale screen must be refused and reload, never write over newer data. With the remote server, replies come back out of order more often.
4. **Amounts and money parsing.** Two languages with opposite separators, cents hidden by default (rounded down), very large numbers, and JavaScript numbers on the web. *Focus:* the amount field in both languages, the preview, Settle of a balance with cents, totals near the largest amount.
5. **Data upgrades and the 24-hour bin.** Upgrades replace data, and the bin deletes for good on any call after 24 hours. *Focus:* schema changes (never wipe real data), clock changes, a person and their entries expiring together.

---

## 7. What this review changed (branch `qa-review-2026-12-16`)

| Commit | Problem found | Fix |
|---|---|---|
| `4058824` | An older build (for example one the browser kept in its cache) wiped **all data** if a newer build had saved schema "3". The upgrade reset anything that was not exactly "2". | Reset only data older than version 2. Test SRV-09. |
| `4f21720` | "1.500.000" (as typed in Indonesia) and "1,500,000" were refused. After a failed save, the old error stayed even when the amount was fixed, and it hid the "You entered" preview. | Clear thousands groups are read; "1.500" alone is still refused. The form checks itself live after a failed save. Tests ENT-09 to ENT-11. |
| `7ace2d7` | Two loads of the people, category or bin list could finish out of order; the older reply then showed old balances. | Each list has a ticket; only the newest reply shows. Test SRV-11. |
| `979c608` | Signing out in one tab left other open tabs with full access. A session that ended showed the sign-in screen with no reason. | The local server serves a user only while the saved session names them. The sign-in screen says "You were signed out. Please sign in again." Tests AUTH-12, AUTH-13. |

Built after the review, at the user's request:

| Commit | What |
|---|---|
| `c3fb253` | A full storage says "This device could not save the change. Its storage for this app may be full." instead of "Something went wrong"; Retry keeps the request ID. Test SRV-12. |
| `6864c6a` | Test tools → "Start empty: delete all data". Tests DASH-08, DASH-09. |
| `20d2906` | Settle of a balance above the largest entry says to record it in parts. Test ENT-31. |
| `f63a221` | Touch targets: the dense dropdown fields (Search, Reports) and the Dates filter were 44 dp tall; now 48. Found by the layout checker. |
| `b71b095` | The layout checker (section 5). |
| (after the round 18 part 2 merge) | The new date dialog ("Other date"): its buttons ran off the right edge in Indonesian at every size and in English at 360 dp; now "No date" moves to its own line when they don't fit. Its side margin is smaller, so the days are 48 dp wide on the A56 and vivo (were 41–44). Found by the layout checker. On a 360 dp screen the days stay 43 dp, like Flutter's own date picker. |

## 8. More suggestions (not done, for you to decide)

1. **Backup without the Sheet:** "Export data" and "Import data" as one JSON file (or copy/paste text). This protects real data before the Sheet sync is ready.
2. **Corrupt saved data:** if the stored JSON is ever broken, every action fails. A start-up check could offer "Reset" or "Export what can be read".
3. **One shared app setup:** `main.dart`, the flow tests and the layout checker build the repositories in three places. One factory would keep tests and the real app wired the same way.
