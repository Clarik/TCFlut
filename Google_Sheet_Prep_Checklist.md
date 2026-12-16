# Google Sheet sync: what to prepare

Get these items ready before you start the session that builds the Google Sheet sync.
That session follows [Google_Sheet_Sync_Plan.md](Google_Sheet_Sync_Plan.md). It asks you for these items first, before it writes any code.

## Checklist

- [ ] **1. A Google account that can share an Apps Script web app with "Anyone".**
  A personal Gmail account is the safest choice. A work account (Google Workspace) may block "Anyone". Then the app cannot reach the script.
  "Anyone" is needed because the app does not sign in to Google. A secret key (item 8) protects your data.

- [ ] **2. A new, empty Google Sheet.**
  For example, name it **MyExpenses Test**. Click **Share** and set **General access** to **Restricted**. Keep the link to the Sheet.
  You do not need to add tabs or headers. The script makes them.

- [ ] **3. A choice: test Sheet or real Sheet.**
  I suggest a test Sheet first. When everything works, you connect your real Sheet the same way.

- [ ] **4. Your currency and time zone.**
  For example: IDR and `Asia/Jakarta`. The currency is only used for the easy-to-read `amount` column in the Sheet. The app saves times in UTC (world time) either way.

- [ ] **5. Which devices will sync, and where your real data is now.**
  - The browser on this PC, the phone, or both?
  - Which one has your real data today: the phone, the browser, or none (start empty)?
  The first device you connect sends its data to the Sheet. The other devices then load it from there.

- [ ] **6. Your phone, and a way to install a new APK.**
  The phone needs a new APK (the Android app file) for sync. Have a USB cable or a cloud drive ready to copy it.

- [ ] **7. About 15 minutes in the browser, signed in to Google.**
  You will do these steps yourself. The session gives you the exact instructions:
  1. Open the Sheet → **Extensions → Apps Script**, and paste the script.
  2. Add the secret key in **Project Settings → Script Properties**.
  3. Run `setup` once and allow the script to use this Sheet. Google may say the app is not verified. That is normal for your own script.
  4. **Deploy → New deployment → Web app**, Execute as **Me**, access **Anyone**. Copy the link that ends with `/exec`.

- [ ] **8. A way to make and store a long secret key.**
  Use a password manager, or run this in WSL:
  ```bash
  openssl rand -base64 32
  ```
  Keep the key private. Anyone who has the link **and** the key can read and replace your data. If the key leaks, make a new one and save it in the script and in the app.

## Good to know before you start

- **The Sheet is a copy of the app's data.** If you edit the Sheet by hand, the app's next sync writes over that edit. To keep a hand edit, use **Restore from Sheet** in the app first.
- **Two devices that change data while offline are not merged.** The app asks which side to keep, and the other side's changes are lost. For one person this is rare.
- **Script changes need a new version.** When the script changes later, use **Deploy → Manage deployments → Edit → New version**. This keeps the same link. A **New deployment** makes a new link, and you must then save it in the app again.
