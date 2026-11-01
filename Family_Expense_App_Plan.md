# Family Expense App Plan

Build one Flutter project for the web and Android. Use it to record your own expenses and track a separate balance for any person or group you add. Each one gets a **tracked account**. You can manage the records yourself or give a registered person access to them. Save the records in your private Google Sheet. Only people you register and approve can sign in and use the expense features.

## 1. Where to start

| Area | What you set up | What it gives the next step |
|---|---|---|
| **Flutter app** | The screens and code for web and Android, using MVVM | Website files in `build/web` and an Android build |
| **Supabase server** | Registered logins, access rules, and the `ledger` Edge Function | Sign-in and an API the app can call |
| **Google Sheets** | Private `Accounts` and `Transactions` tabs and a Google service account for the server | A spreadsheet ID and a server credential |
| **Firebase Hosting** | A Spark project and the web deployment | An HTTPS `web.app` link for approved users |

There are **two data stores**. Supabase Auth keeps logins and password hashes in the `auth` schema of its managed PostgreSQL database. Your Google Sheet keeps the tracked accounts and their transactions. You set up one Supabase project and one live Sheet. [Supabase Auth architecture](https://supabase.com/docs/guides/auth/architecture) · [Password security](https://supabase.com/docs/guides/auth/password-security)

### First setup steps

1. Sign in to Firebase with your Google account and create the **Spark project** in section 5. Its linked Google Cloud project is where you enable the Google Sheets API.
2. Create the **Supabase Free project** in section 3. Save its project URL and publishable key for Flutter. Create test logins.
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

When you tap **Paid me back**, the view sends the amount and optional date to `LedgerViewModel`. The ViewModel shows **Saving**, gives `LedgerRepository` one request ID for that payment, and waits for the server. It shows the new balance returned by the API. If you need to retry, it keeps the amount and uses the same request ID.

### Build the screens

| Screen | What it shows or does |
|---|---|
| **Sign in** | Email, password, and sign-in status. Show a clear message when a login fails or the account has no access. |
| **Owner dashboard** | Personal spending, your tracked accounts, and recent entries. Use **Add account** to enter a name such as **Travel group**. Select an account to see its balance and history. |
| **Tracked account** | One account's balance and history. The owner can record expenses and repayments. An approved member with access can use **Add spending** to record a purchase made with an earlier advance. |
| **Entry form** | Plain labels for what happened and how it affects the balance. Set the starting date for a new purchase to today and let the user change it. |
| **History** | Purchases, advances, repayments, and corrections. Show **Date not recorded** when the date is blank. List undated expenses apart from monthly spending totals. |

On your dashboard, use **They owe you** for a positive balance, **You owe them** for a negative balance, and **Settled** for zero. On a member's screen, write the label from their view, such as **You owe Rik**.

In a tracked account, **Paid me back** needs only an amount. Leave its date blank by default and make the date and note optional. The money can cover more than one expense or leave a credit for a later one. If the balance is 300 and you receive 400, show **You owe them 100**. If you then pay a 150 expense for them, show **They owe you 50**.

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

Supabase runs the `ledger` Edge Function, a small server function that receives requests from the app. It checks who signed in, decides what they may access, applies the balance rules, and saves rows in Google Sheets.

### Create the project and register users

1. Create a **Supabase Free project**. Choose a region near the people who will use it. Copy the project URL and publishable key from the **Connect** dialog. [Supabase Dashboard](https://supabase.com/dashboard) · [Flutter quickstart](https://supabase.com/docs/guides/getting-started/quickstarts/flutter)
2. In Supabase Auth, enable the **Email** provider. Switch off **Allow new users to sign up** and **Allow anonymous sign-ins**. [Auth settings](https://supabase.com/docs/guides/auth/general-configuration) · [Anonymous sign-ins](https://supabase.com/docs/guides/auth/auth-anonymous)
3. In **Authentication → Users**, add your login and the logins you approve. Use verified email addresses. For server-side account setup, use `supabase.auth.admin.createUser`. Set `email_confirm: true` only for an address you verified. Copy the Auth user IDs into the access list below. [Manage users](https://supabase.com/docs/guides/auth/users) · [Create a user as an admin](https://supabase.com/docs/reference/javascript/auth-admin-createuser)
4. Set the Auth **Site URL** to the Firebase HTTPS link for the release. If you want to send invites or password reset emails, set up a custom email provider through SMTP and add the redirect URLs. Use accounts you create as the admin for the first tests. [Email delivery](https://supabase.com/docs/guides/auth/auth-smtp) · [Redirect URLs](https://supabase.com/docs/guides/auth/redirect-urls)

### Set access for registered users

| Who | What they can see | What they can do |
|---|---|---|
| **You, the owner** | Personal spending and all tracked accounts | Add tracked accounts. Record expenses, advances, repayments, and corrections. |
| **Approved member** | The balances and history of their assigned tracked accounts | Record spending from an earlier advance in an account they can use. |
| **Visitor** | Sign-in screen | Enter sign-in details. |
| **Signed-in user with no assigned access** | Access-denied screen | Sign out. |

Use **Add account** to start tracking a person or group. You can keep their records yourself. When someone needs app access, create a login for them and give it access to the relevant tracked account. You record entries that change balances. Approved members can record purchases made with money you already advanced.

In **Edge Function Secrets**, set `ACCOUNT_ACCESS_JSON`. Use the Auth user IDs from the dashboard as the keys. Use IDs from the `Accounts` tab for member access.

```json
{
  "owner-user-id": { "role": "owner" },
  "member-user-id": { "role": "member", "accounts": ["example-tracked-account-id"] }
}
```

The owner role can use any account in the `Accounts` tab, including newly added ones. A member can use only their listed accounts with kind `party`. To remove access, update the member's entry in the list and disable their login when needed. The API checks the list on each request.

Use `verify_jwt = true` and `withSupabase({ auth: 'user' })`. A JWT is the token the app sends to prove who signed in. Read the verified user's ID on the server. Check their role, action, and assigned account IDs first. Verify the account in the `Accounts` tab, then read or write its entries. Set `recorded_by` and the balance change on the server. Use Supabase's CORS support so the browser can call the API. [Edge Function authentication](https://supabase.com/docs/guides/functions/auth) · [Authorization headers](https://supabase.com/docs/guides/functions/auth-headers) · [Browser requests and CORS](https://supabase.com/docs/guides/functions/cors)

### Apply the balance rules

Add the signed changes for each tracked account. Count each saved entry ID once. Positive means that person or group owes you. Negative means you owe them.

| App action | Stored kind | Change in the account balance |
|---|---|---|
| **I paid for them** | `paid_for_party` | Add the amount. |
| **I advanced money** to settle later | `advance_to_party` | Add the amount. |
| **Paid me back** | `repayment_received` | Subtract the amount, even if the payment date is blank. |
| **They paid for me** | `party_paid_for_me` | Subtract the amount. |
| **I paid them back** | `repayment_sent` | Add the amount. |
| **Spent from an advance** | `spent_from_advance` | Add zero. The advance already changes the balance. |
| **Personal expense** | `personal_expense` | Add zero to tracked account balances. |

For a tracked account's spending, count direct expenses you covered and purchases made with advances. For your own spending, count your personal expenses and bills someone else paid for you. List advances and repayments in history as money movements.

### Add the API actions

Call the `ledger` function from Flutter with `supabase.functions.invoke` after sign-in. [Flutter function calls](https://supabase.com/docs/reference/dart/functions-invoke)

| Action | Inputs | Response |
|---|---|---|
| `list_accounts` | Signed-in session | The accounts the user can see and their summaries |
| `create_account` | Display name and request ID from the owner | The new tracked account and its stable ID |
| `list_transactions` | Account ID and optional month | The allowed history, balance, and entries with no date |
| `create_transaction` | Account ID, entry kind, amount, request ID, and optional fields | The saved entry and new balance |
| `void_transaction` | Account ID, original entry ID, and request ID from the owner | Confirmation and the new balance |

Return `401` if a valid session is missing, `403` if the user lacks permission, and `400` for invalid input. Check that the account exists and the action fits its kind. Create new accounts with kind `party` and a name that is filled in. For money entries, check the amount as a positive whole number in the currency's smallest unit. Check dates when present. Write to the Sheet using `RAW` so it stores text as entered. Use `Cache-Control: no-store` for private responses. [Sheets input options](https://developers.google.com/workspace/sheets/api/reference/rest/v4/ValueInputOption)

Keep one request ID when adding an account or saving an entry. The server uses the verified user ID and the request ID to assign a stable ID for the record. Check for that ID after a timeout before writing again. Return the saved record if it already exists. Count each ID once if two copies reach the Sheet. Ask the owner to review any copies with the same ID and different values.

For corrections, the owner can **void** an entry. Save a row that refers to the original. Mark the old entry as voided in history and leave its amount out of balances and spending reports. Repeating the void has the same effect. The owner can then record the correct entry.

### Connect the server to Sheets and deploy it

Get the test Sheet and service account from section 4. Enter the values in **Edge Function Secrets**.

| Setting | Value |
|---|---|
| `GOOGLE_SERVICE_ACCOUNT_JSON` | The Google credential for the service account with Editor access to the Sheet |
| `GOOGLE_SHEET_ID` | The test spreadsheet ID, then the live spreadsheet ID at launch |
| `ACCOUNT_ACCESS_JSON` | The Auth user IDs, roles, and accounts members can use |

Store the Google credential and Supabase admin keys in server secrets. Use the service account to get a Google access token with the Sheets scope. [Supabase secrets](https://supabase.com/docs/guides/functions/secrets) · [Google server authentication](https://developers.google.com/identity/protocols/oauth2/service-account) · [Google key handling](https://cloud.google.com/iam/docs/best-practices-for-managing-service-account-keys)

Create the Edge Function in the Supabase dashboard or with the CLI. For the CLI, initialize Supabase in the project, link it to your project reference, and run `supabase functions new ledger`. After you add the access checks and secrets, run `supabase functions deploy ledger`. Test that an approved account can save and reload a sample row. Test that a signed-out request is denied. [Edge Function setup](https://supabase.com/docs/guides/functions/quickstart) · [Append a row in Sheets](https://developers.google.com/workspace/sheets/api/reference/rest/v4/spreadsheets.values/append)

## 4. Google Sheets accounts and transactions

### Set up a private test spreadsheet

1. Create **Family Expenses Test** in your personal Google account. Set **General access** to **Restricted**. Add `Accounts` and `Transactions` tabs. Use sample accounts and entries while building the app. [Drive sharing](https://support.google.com/drive/answer/7166529)
2. In Google Cloud Console, select the project linked to Firebase. Enable the **Google Sheets API**. [Enable a Workspace API](https://developers.google.com/workspace/guides/enable-apis) · [Firebase and Google Cloud projects](https://firebase.google.com/docs/projects/use-firebase-with-existing-cloud-project)
3. Go to **IAM & Admin → Service Accounts**. Make a service account for the server and copy its email. Share the test Sheet with that email as **Editor**. If you use a JSON key, create it for this account and set it in Supabase as explained in section 3. [Create service account credentials](https://developers.google.com/workspace/guides/create-credentials)
4. Copy the spreadsheet ID into `GOOGLE_SHEET_ID`. At launch, change it to the live spreadsheet's ID after you share that Sheet with the same service account.

### Create the Accounts tab

Start with one Personal account. Add people or groups from the app as you need them. Each account has its own balance and history.

| Column | What it stores |
|---|---|
| `id` | A stable account ID. Use `personal` for your Personal account. The server assigns IDs for new tracked accounts. |
| `display_name` | A name you choose, such as **Travel group**. |
| `kind` | `personal` for your own spending or `party` for the people or groups you track. |

### Create the Transactions columns

Use one row per record and a single header row. Confirm the currency before you import old amounts. Store amounts as whole numbers in the currency's smallest unit.

| Column | What it stores |
|---|---|
| `id` | One stable ID per entry. Use the same ID on retry. |
| `account_id` | The matching ID from the `Accounts` tab. |
| `kind` | An action from section 3, or `opening_balance`, `legacy_entry`, or `void` |
| `amount_minor` | Positive amount for a money entry. Zero for a void row. |
| `balance_delta_minor` | Positive, negative, or zero change to that account's balance. |
| `occurred_on` | Actual date in `YYYY-MM-DD` format. Leave it blank if unknown. |
| `recorded_at` | The time the server saved the entry, in UTC. |
| `recorded_by` | Verified Auth user ID of the person who saved the entry. Use the owner's ID for an import. |
| `category` and `detail` | The type of expense and any note. |
| `source_ref` | Original sheet and row or cell for old entries. |
| `linked_id` | The original entry ID when an owner voids an entry. |

### Import Yolo.xlsx

Add **Mami** and **Papi** as the first tracked accounts from your workbook. Use their new account IDs when importing the rows below.

1. **Mami.** Keep `Kategori`, `Detail`, `Tanggal`, and the original sign of `Jumlah`. The main rows are in **Sheet Mami**, `B8:E297`. Check the previous calculation in `C2:E4`, the side lists in `G8:I56` and `K7:M10`, and the manual amount in `A541`. Compare the result with the total in `E312`. Confirm what `A541` means before adding it to the new balance.
2. **Papi.** Review **Sheet Papi**, `B4:D66`. The `Sisa` amount in `D31` equals the total from `D4:D30`. The final total in `D74` includes both. If `Sisa` carries that balance forward, count it once. Use the older rows for a full import, or start with `Sisa` as an opening balance and add the later rows.
3. **Dates.** Convert `-` or blank dates to a blank `occurred_on`. Record the import time in `recorded_at`. Include these entries in the balance. Confirm their type before counting them in spending reports.
4. **Trial import.** Use a stable ID based on each original row. Check both balances in the test Sheet. Confirm unclear entries and any difference from the old totals.
5. **Live Sheet.** Make a new restricted Sheet with both tabs and the same headers. Give the service account Editor access. Set up the Personal account and the tracked accounts for your old records. Use the live account IDs in the import and in the member access list. Import the checked rows or enter one signed opening balance per tracked account. If you use an opening balance, write down its cutoff date and include only later activity. Point the server at this Sheet after you confirm the totals.

## 5. Firebase web hosting

1. Sign in to Firebase with your Google account. Create a project with a unique ID on the **Spark** plan. Open **Hosting** and note the HTTPS `web.app` link. [Firebase Console](https://console.firebase.google.com/) · [Spark plan](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans)
2. Install the Firebase CLI. Use the Flutter web build from section 2. Run these commands from the Flutter project folder. [Firebase CLI](https://firebase.google.com/docs/cli) · [Flutter deployment](https://docs.flutter.dev/deployment/web)

```powershell
firebase login
firebase init hosting
firebase deploy --only hosting
```

In `firebase init hosting`, select your existing project. Set the public folder to `build/web`. Choose **Yes** for a single-page app and keep Flutter's `index.html` if asked. For later releases, build Flutter again and run `firebase deploy --only hosting`. [Firebase Hosting setup](https://firebase.google.com/docs/hosting/quickstart)

Open the link in a private desktop browser and on Android. A visitor should see sign-in. An approved user should see only the tracked accounts they are allowed to use.

## 6. Build order and release checks

| Order | Work | Check before moving on |
|---|---|---|
| 1 | Flutter prototype | You can add a sample person or group, record a repayment with only an amount, and see the expected balance. |
| 2 | Supabase sign-in | The owner test account signs in. A visitor sees sign-in. |
| 3 | API and private test Sheet | The app adds a tracked account and saves an entry. An approved user can load the records from another device. |
| 4 | Access and retries | Each user sees the right accounts. A retry counts the payment once. |
| 5 | Workbook import | The live Sheet agrees with the confirmed starting balances. The API uses the live Sheet. |
| 6 | Firebase web release | The hosted site works on desktop and Android browsers. |
| 7 | Android release | Sign-in, balances, and history match the web app. |

### Acceptance checks

| Test | Expected result |
|---|---|
| Open the website or a dashboard link in a private browser. | It opens at sign-in and displays no expense data. |
| Call the API with a missing session or just the public project key. | The API denies access before it reads or writes Sheet data. |
| Try to register in the public app. | Public sign-up is off. |
| Sign in with a valid user who has no entry in the access list. | The app shows access denied. |
| Add **Travel group** as the owner without creating a login for it. Record an expense for the group. | The group appears in the owner's account list and has its own history and balance. |
| Retry the same request to add **Travel group**. | The account list shows one group for that request. |
| Use a member's login to ask for a different tracked account or Personal records. | The API returns `403` and no records from the other account. |
| As a member, record spending from an advance and then try a repayment or try to add a tracked account. | The spending saves. The API denies the repayment and account creation. |
| Record a 400 repayment against a balance of 300. Leave the date empty. | The balance shows **You owe them 100**. History shows **Date not recorded**. |
| Pay a 150 expense from that starting position. | The balance shows **They owe you 50**. |
| Test `LedgerViewModel` with a sample repository. | It keeps the request ID on retry and shows the balance returned by the repository. |
| Retry a payment after a timeout. | Its amount changes the balance once. |
| Void the 150 expense, then repeat the void. | The balance returns to **You owe them 100**. The voided expense is left out of spending. |
| Compare the imported balances with the approved figures. | Mami's adjustment is checked and Papi's carry-forward is counted once if confirmed. |
| Sign out on web and Android. | The history clears and the user returns to sign-in. |
| Open the private Google Sheet as a member who only has app access. | Google asks for file permission. The member can use the app to see their assigned records. |
