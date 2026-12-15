# Family Expense App Plan

Build one Flutter project for the web and Android. Use it to track the money you send to other people and the money they send you. Each person you add gets a **tracked account** with its own balance. The app is only for you: the people you track do not need a login and never use the app. Save the records in your private Google Sheet. Only you can sign in.

## 1. Where to start

| Area | What you set up | What it gives the next step |
|---|---|---|
| **Flutter app** | The screens and code for web and Android, using MVVM | Website files in `build/web` and an Android build |
| **Supabase server** | Your login, the owner check, and the `ledger` Edge Function | Sign-in and an API the app can call |
| **Google Sheets** | Private `Accounts`, `Transactions`, `Categories`, and `Deleted` tabs and a Google service account for the server | A spreadsheet ID and a server credential |
| **Firebase Hosting** | A Spark project and the web deployment | An HTTPS `web.app` link for you |

There are **two data stores**. Supabase Auth keeps logins and password hashes in the `auth` schema of its managed PostgreSQL database. Your Google Sheet keeps the tracked accounts and their transactions. You set up one Supabase project and one live Sheet. [Supabase Auth architecture](https://supabase.com/docs/guides/auth/architecture) · [Password security](https://supabase.com/docs/guides/auth/password-security)

### First setup steps

1. Sign in to Firebase with your Google account and create the **Spark project** in section 5. Its linked Google Cloud project is where you enable the Google Sheets API.
2. Create the **Supabase Free project** in section 3. Save its project URL and publishable key for Flutter. Create your login and one test login that is not the owner.
3. Create the **private test Sheet** and its service account in section 4.
4. Run the **Flutter starter app** from section 2. You can build the first screens with sample data as soon as Flutter is installed.
5. Use section 6 to connect the live services, check permissions, import the workbook, and publish the app.

### Costs

Firebase Hosting on Spark includes up to 10 GB for the website files and a free amount of data transfer. Start with the free plans for Firebase and Supabase and use the Google Sheets API within its standard limits. Supabase can pause a Free project after a week of low database activity. If the API stops after a break, check the project status in the Supabase dashboard. Google Play charges a separate registration fee if you publish there. [Firebase Hosting quotas](https://firebase.google.com/docs/hosting/usage-quotas-pricing) · [Supabase pricing](https://supabase.com/pricing) · [Supabase project pausing](https://supabase.com/docs/guides/platform/free-project-pausing) · [Sheets limits](https://developers.google.com/workspace/sheets/api/limits) · [Google Play registration](https://support.google.com/googleplay/android-developer/answer/6112435)

## 2. Flutter app

### Set up your development tools on Windows

Install Git for Windows, the stable Flutter SDK, VS Code with the Flutter extension, and Chrome or Edge. For Android, install Android Studio and the Android SDK. Use an emulator or connect your Android phone for testing. [Flutter setup for Windows](https://docs.flutter.dev/install/with-vs-code) · [Android setup](https://docs.flutter.dev/platform-integration/android/setup)

Open PowerShell in the folder where you want the project. Run these commands to create the app and open it in Chrome.

```powershell
flutter doctor -v
flutter create --platforms=web,android --project-name my_expenses MyExpenses
cd MyExpenses
flutter pub add supabase_flutter
flutter run -d chrome --web-port 8080
```

Run `flutter doctor --android-licenses` to review the Android SDK licenses. Run `flutter devices` to check that Flutter can see your Android phone or emulator. [Web setup](https://docs.flutter.dev/platform-integration/web/setup) · [Android setup](https://docs.flutter.dev/platform-integration/android/setup)

### Use MVVM for the web and Android app

**MVVM** stands for **Model–View–ViewModel**. Use the same structure in both Flutter builds.

| Part | Folder | Job in this app |
|---|---|---|
| **Model and data access** | `lib/models/` and `lib/repositories/` | Define data such as `TrackedAccount`, `LedgerEntry`, and `AccountSummary`. `AuthRepository` handles calls to Supabase Auth. `LedgerRepository` handles calls to the `ledger` API. |
| **View** | `lib/views/` | Draw the sign-in screen, dashboard, history, and forms. Show the state from the ViewModel and send it user actions. |
| **ViewModel** | `lib/view_models/` | `AuthViewModel` manages sign-in, session recovery, and sign-out. `LedgerViewModel` loads the account list and handles account creation, balances, history, and the saving or error state. |

Set up the repositories and ViewModels in `lib/main.dart`. Use `ChangeNotifier` to report changes and `ListenableBuilder` to update the widgets. For local tests, give the ViewModels a repository with sample data. [Flutter architecture recommendations](https://docs.flutter.dev/app-architecture/recommendations) · [ListenableBuilder](https://api.flutter.dev/flutter/widgets/ListenableBuilder-class.html)

When you save **They sent me**, the view sends the amount, the optional date, and the optional category to `LedgerViewModel`. The ViewModel shows **Saving**, gives `LedgerRepository` one request ID for that payment, and waits for the server. It shows the new balance returned by the API. If you need to retry, it keeps the amount and uses the same request ID.

Replies can come back out of order. Each list (people, history, categories, Recently deleted, search, report) shows only the reply of its newest load, so a late, older reply never shows old balances. When the API says the session is no longer valid (`401`), the app signs out and the sign-in screen says **You were signed out. Please sign in again.** A sign-out in one browser tab ends the session in the other tabs too.

The amount field reads whole numbers and up to 2 cent digits after `.` or `,`. It also reads thousands separators when their meaning is clear: `1.500.000`, `1,500,000`, `1.500.000,50`, `1,500.50`. `1.500` alone is refused, because it could be 1500 or 1.50 with a typo.

### Build the screens

| Screen | What it shows or does |
|---|---|
| **Sign in** | Email, password, and sign-in status. Show a clear message when a login fails or the login is not the owner. |
| **Dashboard** | The main report. At the top, two totals: **People owe you** and **You owe**, with **Reports and charts** under them. Then one line per person, with the name and the balance under it, such as **Mom** / **Owes you 500,000** or **Rina** / **You owe 20,000**. Use **Add person** to enter a name (each name only once; upper or lower case does not matter), and **New entry** to record money with any person (the form then asks who). Select a person to see their entries. A line that is not settled has a **Settle** button on the right. The magnifier at the top opens **Search**. |
| **Search** | Find entries of every person by words (person name, note, category, or digits of the amount) and filters: person, category, sent or received, and a date range. Show how many entries match and what was sent and received in them. Each result can be edited or removed. |
| **Reports** | Pick a period (last 6 months (the default), last 12 months, this year, last year, all time) and everyone or one person. Show the totals, then four charts: sent and received by month, by category, by person (only for everyone), and the balance over time (the net balance for everyone: what people owe you minus what you owe). With a period, entries with no date are left out and counted in a note. |
| **Tracked account** | A card at the top with the person's name and balance, with **Settle** next to it when it is not zero, and the 5 latest entries. Record money with **I sent them** or **They sent me**. A pencil (**Edit name**) and a trash can (**Remove person**) are at the right end of the name. |
| **Entry form** | Two choices, with the person's name: **I sent Rina** or **Rina sent me**. Then the amount, the date, a category, and an optional note. The date starts as today; you can change it or clear it. The same form edits a saved entry. |
| **History** | Pick all months, one month, or a date range (from and to). First show the total for each category in that month, with **You sent** and **Rina sent** apart. Then list the entries. Show **Date not recorded** when the date is blank, and list undated entries apart from the monthly totals. |
| **Settings button** | Language, **Show cents**, theme (**Same as device**, **Light**, **Dark**, **Ocean**), and Categories, Recently deleted, and Google Sheet. These settings stay on the device; the server does not store them. |
| **Google Sheet** | Not working yet. Fields for an Apps Script web app link (`https://script.google.com/macros/s/…/exec`) and a secret key, saved on the device. **Sync now** and **Restore from Sheet** only say that sync is not available yet. The plan is to copy every change to your own Sheet and to load the data from it on a new device. |
| **Categories** | One list for the whole app, most recently used first. Add, rename, and delete categories from the settings button, or add one with **New category** in the entry form. |
| **Recently deleted** | People and entries removed in the last 24 hours, with **Restore**. It opens from the settings button. |

Show the balance as **Owes you 50** for a positive balance, **You owe 100** for a negative balance, and **Settled** for zero. On the dashboard and the tracked account screen the name is just above, so the balance does not repeat it. Messages and dialogs that stand alone use the name: **Rina owes you 50**, **You owe Rina 100**. **Owes you** uses the normal text color, **You owe** is red, and **Settled** is gray.

**Edit name** changes only the name; the entries stay. Two people may not have the same name (upper or lower case does not matter): the server refuses it when a person is added, renamed, or restored, so the same person is not added twice by mistake. **Remove person** asks first, and says so when the balance is not settled. Then the person and all their entries move to **Recently deleted**. The message after it has **Undo**. Within 24 hours, **Restore** brings back the person with every entry; after that they are deleted for good.

**Settle** records, in one tap, the payment that makes the balance zero: **Rina sent me** when Rina owes you, **I sent Rina** when you owe Rina. It uses the full balance, today's date, and no category. The message after it says what was saved and has **Undo**, which removes that entry (it goes to **Recently deleted**). A Settle after a lost reply sends the same request ID, so it is counted once. One entry holds at most 999,999,999,999.99; for a larger balance Settle saves nothing and says to record the payment in parts.

Entry lists have a sort button: **Newest date first** (the default), **Oldest date first**, or **Recently added first**. Entries with the same date go by the time they were added, newest first. The choice stays on the device.

In a tracked account, an entry needs only a direction and an amount. The date, the category, and the note are optional. The money can cover more than one earlier entry or leave a credit for a later one. If Rina's balance is 300 and Rina sends you 400, Rina's balance is **You owe 100**. If you then send Rina 150, it is **Owes you 50**.

Load the account list from the API after it confirms access. Use each account's display name in the app and its ID when loading history or saving an entry. Clear the records shown in the app when the user signs out. The website opens at sign-in for visitors.

### Configure Flutter and build the web files

Read the public project URL and publishable key with `String.fromEnvironment`. Pass them to `Supabase.initialize`. Place them in `config.production.json` in the Flutter project folder. [Supabase Flutter setup](https://supabase.com/docs/guides/getting-started/quickstarts/flutter)

```json
{
  "SUPABASE_URL": "https://your-project.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "your-publishable-key"
}
```

```powershell
flutter build web --dart-define-from-file=config.production.json
```

The build puts the website files in `build/web`. Use that folder in section 5 after the app passes the sign-in and access checks. [Build a Flutter web app](https://docs.flutter.dev/deployment/web)

### Test and package Android

Run `flutter run` on a connected phone or emulator. Pass `--dart-define-from-file=config.production.json` when testing the live server. If you choose Google Play, set up release signing and run `flutter build appbundle --dart-define-from-file=config.production.json`. [Flutter Android release](https://docs.flutter.dev/deployment/android)

## 3. Supabase server

Supabase runs the `ledger` Edge Function, a small server function that receives requests from the app. It checks that you signed in, applies the balance rules, and saves rows in Google Sheets.

### Create the project and your login

1. Create a **Supabase Free project**. Choose a region near you. Copy the project URL and publishable key from the **Connect** dialog. [Supabase Dashboard](https://supabase.com/dashboard) · [Flutter quickstart](https://supabase.com/docs/guides/getting-started/quickstarts/flutter)
2. In Supabase Auth, enable the **Email** provider. Switch off **Allow new users to sign up** and **Allow anonymous sign-ins**. [Auth settings](https://supabase.com/docs/guides/auth/general-configuration) · [Anonymous sign-ins](https://supabase.com/docs/guides/auth/auth-anonymous)
3. In **Authentication → Users**, add your login with a verified email address. Add a second test login to check that other users are refused. Copy your Auth user ID for the owner check below. [Manage users](https://supabase.com/docs/guides/auth/users)
4. Set the Auth **Site URL** to the Firebase HTTPS link for the release. If you want password reset emails, set up a custom email provider through SMTP and add the redirect URLs. [Email delivery](https://supabase.com/docs/guides/auth/auth-smtp) · [Redirect URLs](https://supabase.com/docs/guides/auth/redirect-urls)

### Allow only the owner

| Who | What they see | What they can do |
|---|---|---|
| **You, the owner** | All tracked accounts | Add, rename, and remove tracked accounts. Record, edit, and remove entries. Add, rename, and delete categories. |
| **Visitor** | Sign-in screen | Enter sign-in details. |
| **Any other signed-in user** | Access-denied screen | Sign out. |

Use **Add person** to start tracking someone. The person does not need a login.

In **Edge Function Secrets**, set `OWNER_USER_ID` to your Auth user ID. The API compares the signed-in user with it on each request.

Use `verify_jwt = true` and `withSupabase({ auth: 'user' })`. A JWT is the token the app sends to prove who signed in. Read the verified user's ID on the server. Check that it is the owner first. Verify the account in the `Accounts` tab, then read or write its entries. Set `recorded_by` and the balance change on the server. Use Supabase's CORS support so the browser can call the API. [Edge Function authentication](https://supabase.com/docs/guides/functions/auth) · [Authorization headers](https://supabase.com/docs/guides/functions/auth-headers) · [Browser requests and CORS](https://supabase.com/docs/guides/functions/cors)

### Apply the balance rules

Add the signed changes for each tracked account. Count each saved entry ID once. Positive means that person owes you. Negative means you owe them.

| App action | Stored kind | Change in the account balance |
|---|---|---|
| **I sent them** | `sent` | Add the amount. |
| **They sent me** | `received` | Subtract the amount, even if the date is blank. |

In history, total each category for the chosen month or date range, with `sent` and `received` apart. A range needs both dates, from not after to, and cannot be sent with a month. Count entries with no category under **No category**. Count entries whose category was deleted under **Deleted category**.

### Keep one category list

The app has one category list for all accounts. Each category is only a name.

- **Sort.** Show the most recently used category first. A category counts as used when an entry is saved with it (new or edited) and when it is added.
- **Names.** Trim the spaces at both ends. Compare names without upper or lower case, so **Food** and **food** are the same category. Adding a name that already exists returns the existing category.
- **Entries keep the name.** An entry stores the category name, not a link. When you delete a category, its entries keep the name, but the app shows **Deleted category**. If a category with the same name is added again, those entries show it again.
- **Saving.** A new or edited entry must use a category from the list, or none. An edited entry may keep its deleted category if you do not change it.
- **Rename.** Renaming a category changes its name in the list and in every entry that has it, also the entries in **Recently deleted**. It is not an edit of those entries, so `updated_at` stays. The category keeps its place in the list. The new name must not belong to another category (only the upper or lower case of the same name may change). If a deleted category had the new name, its old entries show the name again, as after adding it again.

### Add the API actions

Call the `ledger` function from Flutter with `supabase.functions.invoke` after sign-in. [Flutter function calls](https://supabase.com/docs/reference/dart/functions-invoke)

| Action | Inputs | Response |
|---|---|---|
| `list_accounts` | Signed-in session | Your tracked accounts and their balances, and two totals: what people owe you and what you owe |
| `create_account` | Display name and request ID | The new tracked account and its stable ID |
| `update_account` | Account ID and new display name | The renamed account |
| `delete_account` | Account ID | The removed account. It and its entries move to **Recently deleted**. |
| `list_deleted_accounts` | Signed-in session | Accounts removed in the last 24 hours, newest first, with the balance and the number of entries |
| `restore_account` | Account ID | The account, back with all its entries |
| `list_transactions` | Account ID, and an optional month or date range (`from` and `to`, both included) | The history, balance, category totals, and entries with no date |
| `create_transaction` | Account ID, entry kind (`sent` or `received`), amount, request ID, and optional date, category, and note | The saved entry and new balance |
| `update_transaction` | Account ID, entry ID, and the new kind, amount, date, category, and note | The changed entry and new balance |
| `delete_transaction` | Account ID and entry ID | Confirmation and the new balance |
| `list_deleted_transactions` | Signed-in session | Entries removed in the last 24 hours, newest first |
| `restore_transaction` | Entry ID | Confirmation and the new balance |
| `list_categories` | Signed-in session | The category list, most recently used first |
| `create_category` | Name | The new category, or the existing one with that name |
| `rename_category` | Old name and new name | The renamed category |
| `delete_category` | Name | Confirmation |
| `search_transactions` | Optional words (at most 500 characters), account ID, category (a name, **No category**, or **Deleted category**), kind, and date range | The matching entries of people who are not removed, newest date first and undated last, with the person names and the sent and received totals |
| `get_report` | Optional account ID and date range | The sent and received totals, the number of undated entries, totals per month, per category, and per person (for everyone), and the balance after each day with entries, with the balance before the range |

Return `401` if a valid session is missing, `403` if the user is not the owner, and `400` for invalid input. Check that the account exists and the category follows the rules above. Create new accounts with a name that is filled in. For money entries, check the amount as a positive whole number in the currency's smallest unit. Check dates when present. Write to the Sheet using `RAW` so it stores text as entered. Use `Cache-Control: no-store` for private responses. [Sheets input options](https://developers.google.com/workspace/sheets/api/reference/rest/v4/ValueInputOption)

Keep one request ID when adding an account or saving an entry. The server uses the verified user ID and the request ID to assign a stable ID for the record. Check for that ID after a timeout before writing again. Return the saved record if it already exists. Count each ID once if two copies reach the Sheet. Show you any copies with the same ID and different values, so you can review them.

For corrections, you can **edit** an entry: its direction, amount, date, category, and note. The server changes the row in place, keeps its ID, sets `updated_at` and `updated_by`, and returns the new balance. Sending the same edit again has the same effect. You can also **remove** an entry. It moves to **Recently deleted**, where you can restore it for 24 hours. After that it is deleted for good. Removing a person works the same way, for the person and all their entries. Renaming, removing, restoring, and deleting a category also have the same effect when repeated, so they need no request ID. An old add request cannot bring back a removed person; only a restore can.

### Connect the server to Sheets and deploy it

Get the test Sheet and service account from section 4. Enter the values in **Edge Function Secrets**.

| Setting | Value |
|---|---|
| `GOOGLE_SERVICE_ACCOUNT_JSON` | The Google credential for the service account with Editor access to the Sheet |
| `GOOGLE_SHEET_ID` | The test spreadsheet ID, then the live spreadsheet ID at launch |
| `OWNER_USER_ID` | Your Auth user ID. Every other login is refused. |

Store the Google credential and Supabase admin keys in server secrets. Use the service account to get a Google access token with the Sheets scope. [Supabase secrets](https://supabase.com/docs/guides/functions/secrets) · [Google server authentication](https://developers.google.com/identity/protocols/oauth2/service-account) · [Google key handling](https://cloud.google.com/iam/docs/best-practices-for-managing-service-account-keys)

Create the Edge Function in the Supabase dashboard or with the CLI. For the CLI, initialize Supabase in the project, link it to your project reference, and run `supabase functions new ledger`. After you add the owner check and secrets, run `supabase functions deploy ledger`. Test that your login can save and reload a sample row. Test that a signed-out request and the second test login are denied. [Edge Function setup](https://supabase.com/docs/guides/functions/quickstart) · [Append a row in Sheets](https://developers.google.com/workspace/sheets/api/reference/rest/v4/spreadsheets.values/append)

## 4. Google Sheets accounts and transactions

### Set up a private test spreadsheet

1. Create **Family Expenses Test** in your personal Google account. Set **General access** to **Restricted**. Add `Accounts`, `Transactions`, `Categories`, `Deleted`, and `Deleted accounts` tabs. Use sample accounts and entries while building the app. [Drive sharing](https://support.google.com/drive/answer/7166529)
2. In Google Cloud Console, select the project linked to Firebase. Enable the **Google Sheets API**. [Enable a Workspace API](https://developers.google.com/workspace/guides/enable-apis) · [Firebase and Google Cloud projects](https://firebase.google.com/docs/projects/use-firebase-with-existing-cloud-project)
3. Go to **IAM & Admin → Service Accounts**. Make a service account for the server and copy its email. Share the test Sheet with that email as **Editor**. If you use a JSON key, create it for this account and set it in Supabase as explained in section 3. [Create service account credentials](https://developers.google.com/workspace/guides/create-credentials)
4. Copy the spreadsheet ID into `GOOGLE_SHEET_ID`. At launch, change it to the live spreadsheet's ID after you share that Sheet with the same service account.

### Create the Accounts tab

Start with no accounts. Add people from the app as you need them. Each account has its own balance and history.

| Column | What it stores |
|---|---|
| `id` | A stable account ID. The server assigns it. |
| `display_name` | The person's name, such as **Rina**. |

### Create the Transactions columns

Use one row per record and a single header row. Confirm the currency before you import old amounts. Store amounts as whole numbers in the currency's smallest unit.

| Column | What it stores |
|---|---|
| `id` | One stable ID per entry. Use the same ID on retry. |
| `account_id` | The matching ID from the `Accounts` tab. |
| `kind` | `sent` or `received` (see section 3) |
| `amount_minor` | Positive amount, in cents. |
| `balance_delta_minor` | `+amount` for `sent`, `-amount` for `received`. |
| `occurred_on` | Actual date in `YYYY-MM-DD` format. Leave it blank if unknown. |
| `recorded_at` | The time the server saved the entry, in UTC. |
| `recorded_by` | Verified Auth user ID of the person who saved the entry. Use the owner's ID for an import. |
| `updated_at` and `updated_by` | The time and user of the last edit. Blank if never edited. |
| `category` | The category name, or blank. It stays when the category is deleted. |
| `detail` | Any note. |
| `source_ref` | Original sheet and row or cell for old entries. |
| `settlement` | `TRUE` when the entry was recorded with **Settle**. Blank otherwise. Edits keep it. |

### Create the Categories and Deleted tabs

`Categories` has one row per category, with `name` and `last_used_at` (UTC). Deleting a category deletes its row.

`Deleted` has the same columns as `Transactions`, plus `deleted_at` and `deleted_by`. Removing an entry moves its row here, and restoring moves it back. The server deletes rows older than 24 hours.

`Deleted accounts` has the `Accounts` columns plus `deleted_at` and `deleted_by`. Removing a person moves their row here. Their entries stay in `Transactions`, but the server hides them while the person is removed (an entry of theirs in `Deleted` is hidden too, and comes back with them). Restoring moves the row back. After 24 hours the server deletes the row and every entry of that person, in both tabs.

### Import Yolo.xlsx

Add **Mami** and **Papi** as the first tracked accounts from your workbook. Use their new account IDs when importing the rows below.

1. **Mami.** Keep `Kategori`, `Detail`, `Tanggal`, and the original sign of `Jumlah`. A positive amount becomes `sent` and a negative one `received`. Use `Kategori` as the category, and add each name to the `Categories` tab. The main rows are in **Sheet Mami**, `B8:E297`. Check the previous calculation in `C2:E4`, the side lists in `G8:I56` and `K7:M10`, and the manual amount in `A541`. Compare the result with the total in `E312`. Confirm what `A541` means before adding it to the new balance.
2. **Papi.** Review **Sheet Papi**, `B4:D66`. The `Sisa` amount in `D31` equals the total from `D4:D30`. The final total in `D74` includes both. If `Sisa` carries that balance forward, count it once. Use the older rows for a full import, or start with `Sisa` as an opening balance and add the later rows.
3. **Dates.** Convert `-` or blank dates to a blank `occurred_on`. Record the import time in `recorded_at`. Include these entries in the balance. They are listed under **Date not recorded**, apart from the monthly category totals.
4. **Trial import.** Use a stable ID based on each original row. Check both balances in the test Sheet. Confirm unclear entries and any difference from the old totals.
5. **Live Sheet.** Make a new restricted Sheet with the four tabs and the same headers. Give the service account Editor access. Set up the tracked accounts for your old records, and use their live account IDs in the import. Import the checked rows or enter one opening entry per tracked account: `sent` if they owe you, `received` if you owe them, with the category **Opening balance**. If you use an opening balance, write down its cutoff date and include only later activity. Point the server at this Sheet after you confirm the totals.

## 5. Firebase web hosting

1. Sign in to Firebase with your Google account. Create a project with a unique ID on the **Spark** plan. Open **Hosting** and note the HTTPS `web.app` link. [Firebase Console](https://console.firebase.google.com/) · [Spark plan](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans)
2. Install the Firebase CLI. Use the Flutter web build from section 2. Run these commands from the Flutter project folder. [Firebase CLI](https://firebase.google.com/docs/cli) · [Flutter deployment](https://docs.flutter.dev/deployment/web)

```powershell
firebase login
firebase init hosting
firebase deploy --only hosting
```

In `firebase init hosting`, select your existing project. Set the public folder to `build/web`. Choose **Yes** for a single-page app and keep Flutter's `index.html` if asked. For later releases, build Flutter again and run `firebase deploy --only hosting`. [Firebase Hosting setup](https://firebase.google.com/docs/hosting/quickstart)

Open the link in a private desktop browser and on Android. A visitor should see sign-in. After you sign in, you should see your tracked accounts.

## 6. Build order and release checks

| Order | Work | Check before moving on |
|---|---|---|
| 1 | Flutter prototype | You can add a sample person, record **They sent me** with only an amount, and see the expected balance. |
| 2 | Supabase sign-in | Your login signs in. A visitor sees sign-in. |
| 3 | API and private test Sheet | The app adds a tracked account and saves an entry. You can load the records from another device. |
| 4 | Access and retries | Only your login gets the records. A retry counts the payment once. |
| 5 | Workbook import | The live Sheet agrees with the confirmed starting balances. The API uses the live Sheet. |
| 6 | Firebase web release | The hosted site works on desktop and Android browsers. |
| 7 | Android release | Sign-in, balances, and history match the web app. |

### Acceptance checks

| Test | Expected result |
|---|---|
| Open the website or a dashboard link in a private browser. | It opens at sign-in and displays no expense data. |
| Call the API with a missing session or just the public project key. | The API denies access before it reads or writes Sheet data. |
| Try to register in the public app. | Public sign-up is off. |
| Sign in with the second test login, which is not the owner. | The app shows access denied. The API returns `403` and no records. |
| Add **Rina**. Record **I sent Rina**. | Rina's account appears in the list with its own history and balance. |
| Retry the same request to add **Rina**. | The account list shows one Rina for that request. |
| Record **Rina sent me** 400 against a balance of 300. Leave the date empty. | Rina's balance shows **You owe 100**. History shows **Date not recorded**. |
| Record **I sent Rina** 150 from that starting position. | Rina's balance shows **Owes you 50**. |
| Test `LedgerViewModel` with a sample repository. | It keeps the request ID on retry and shows the balance returned by the repository. |
| Retry a payment after a timeout. | Its amount changes the balance once. |
| Edit the 150 entry to 100, then send the same edit again. | The balance shows **Settled** both times. |
| Save entries with **Food**, then **Transport**. Open the category list. | **Transport** is first, then **Food**. |
| Delete **Food**, then add **food** again. | While it is deleted, its entries show **Deleted category**. After it is added again, they show **food**. |
| Remove an entry, then restore it from **Recently deleted** within 24 hours. | The balance goes back to the value before the removal. |
| Tap **Settle** on a person who owes you, then **Undo**. | **Settled**, then the old balance again. The entry is in **Recently deleted**. |
| History for a date range. | Totals and entries count only dated entries from the first to the last day, both included. |
| Rename **Dad** to **Papa**. | The dashboard shows **Papa** with the same balance and entries. |
| Remove **Mom**, then restore her from **Recently deleted** within 24 hours. | Mom is back with every entry and the same balance. After 24 hours she and her entries are deleted for good. |
| Rename the category **Bills** to **Utilities**. Then try to rename it to **Groceries**. | Its entries show **Utilities**, and it keeps its place in the list. **Groceries** is refused because it is taken. |
| Compare the imported balances with the approved figures. | Mami's adjustment is checked and Papi's carry-forward is counted once if confirmed. |
| Sign out on web and Android. | The history clears and the app returns to sign-in. |
| Sign out in one browser tab, then tap a person in another open tab. | The other tab returns to sign-in and says **You were signed out. Please sign in again.** |
| Type **1.500.000**, then **1.500**, as an amount. | The first is read as 1,500,000. The second is refused. |
| Run the layout checker, then open the site on a QHD monitor (full and half width), a Galaxy A56, a vivo V19 and a vivo V20. | No overflow, nothing cut at the edges, every button at least 48 dp on the phones, also with the keyboard open. |
| Open the private Google Sheet with a Google account that is not yours. | Google asks for file permission. |
