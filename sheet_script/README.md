# Connect your Google Sheet

This script keeps a copy of the MyExpenses data in a Google Sheet. You do these steps once, in the browser, signed in to Google. They take about 15 minutes.

Use the **new, empty Sheet**. Do not use the Sheet that has your old records.

## 1. Make the secret key

Use the password generator in your password manager (letters and numbers, 44 characters), or run this in WSL:

```bash
openssl rand -base64 32
```

Save the key in your password manager. Anyone who has the web app link **and** the key can read and replace your data, so do not send the key to anyone or paste it in a chat.

## 2. Add the script

1. Open the new Sheet. Click **Share** and check that **General access** is **Restricted**.
2. Click **Extensions → Apps Script**. A script editor opens.
3. Delete everything in `Code.gs`. Copy all of [Code.gs](Code.gs) from this folder and paste it there.
4. Click **Project Settings** (the gear). Turn on **Show "appsscript.json" manifest file in editor**.
5. Go back to the **Editor**, open `appsscript.json`, and replace everything in it with [appsscript.json](appsscript.json) from this folder.
6. Save both files (Ctrl+S).

## 3. Add the key to the script

1. Open **Project Settings** again and go down to **Script Properties**.
2. Click **Add script property**. Property: `SYNC_KEY`. Value: your key.
3. Click **Save script properties**.

## 4. Run the setup

1. In the **Editor**, choose `setup` in the list at the top and click **Run**.
2. Google asks for permission. Choose your account. If it says that Google hasn't verified this app, click **Advanced → Go to (project name)**. This is normal for your own script. The script can open only this one Sheet.
3. Look at the Sheet. It now has the tabs **Accounts**, **Transactions**, **Categories**, **Deleted**, **Deleted accounts** and **Meta**.

## 5. Make the web app link

1. Click **Deploy → New deployment**. Click the gear and choose **Web app**.
2. **Execute as:** Me. **Who has access:** Anyone.
3. Click **Deploy** and copy the **Web app URL**. It ends with `/exec`.

"Anyone" is needed because the app does not sign in to Google. The key protects your data.

To check it, open the link in a new tab. You should see `"message":"Use POST."`. That means the script runs. It never shows data this way.

## When the script changes later

Paste the new `Code.gs` and save. Then click **Deploy → Manage deployments → Edit (the pencil) → Version: New version → Deploy**. The link stays the same. A **New deployment** makes a different link.

## If the key leaks

Make a new key, replace the value of `SYNC_KEY`, and save the new key in the app. The old key stops working at once.

## For developers

`test/code_test.js` runs `Code.gs` against an in-memory stand-in for Google Sheets (Node 20 or later, no packages). From this folder:

```bash
node --test test/code_test.js
```
