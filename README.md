# Set up MyExpenses on a new PC

This guide sets up everything you need to work on MyExpenses on another computer: the code, Flutter, Java, and the Android SDK. It was tested on **Windows 11 with WSL2 (Ubuntu 24.04)**. On a plain Ubuntu PC the steps are the same. On Windows without WSL, or on a Mac, install Flutter with the [official guide](https://docs.flutter.dev/get-started/install) for that system, then continue from [step 6](#6-get-the-project-ready).

What is in this repository:

| Path | What it is |
|---|---|
| `MyExpenses/` | The Flutter app (web and Android). Its [README](MyExpenses/README.md) explains how to use it. |
| `MyExpenses/memory-bank/` | Project notes: progress, decisions, patterns, tools. Read them to catch up quickly. |
| `Local_First_Plan.md` | The plan for the local version (data stays on the device). |
| `Family_Expense_App_Plan.md` | The full design for later (Supabase, Google Sheets). |

## What you need

| Tool | Version used here | Why |
|---|---|---|
| Git and an SSH key | any | To get the code from `github.sec.samsung.net` |
| Flutter | **3.50.1** (Dart 3.14) | Builds and runs the app |
| JDK (Java kit) | **21** (Eclipse Temurin) | Needed to build for Android |
| Android SDK | platform 36, build-tools 36.1.0, NDK 28.2.13676358, CMake 3.22.1 | Needed to build for Android |
| A browser | Chrome or Edge | To open the web version |
| Free disk space | about 10 GB | Flutter, the SDK, and Gradle files |
| Free memory (RAM) | about 3 GB during an Android build | Measured: the build used up to 2.5 GB. A WSL with 8 GB is enough with the settings in this project. |

You do not need admin rights (`sudo`). Everything goes into your home folder.

## 1. Get the code

The repository uses SSH. If you do not have a key on the new PC yet, make one and add the public key to your account on `github.sec.samsung.net` (**Settings → SSH and GPG keys**):

```bash
ssh-keygen -t ed25519            # press Enter to accept the defaults
cat ~/.ssh/id_ed25519.pub        # copy this into the website
```

Then get the code:

```bash
mkdir -p ~/MiniProject && cd ~/MiniProject
git clone git@github.sec.samsung.net:c-linadi/TCFlut.git PJ
```

## 2. Install Flutter

Use the same version as the project, so the results match:

```bash
mkdir -p ~/development
git clone https://github.com/flutter/flutter.git -b 3.50.1 ~/development/flutter
~/development/flutter/bin/flutter --version       # first run downloads the Dart SDK
~/development/flutter/bin/flutter --disable-analytics
```

## 3. Install Java (JDK 21)

Android builds need a full JDK, with the `javac` compiler. A plain Java runtime is not enough.

If you have `sudo`, you can run `sudo apt install openjdk-21-jdk` instead. Without `sudo`, download Eclipse Temurin into your home folder:

```bash
cd /tmp
curl -L -o jdk.tar.gz "https://api.adoptium.net/v3/binary/latest/21/ga/linux/x64/jdk/hotspot/normal/eclipse"
tar -xzf jdk.tar.gz -C ~/development
mv ~/development/jdk-21* ~/development/jdk-21
~/development/jdk-21/bin/javac -version          # should print javac 21...
```

**On a company network** that checks HTTPS traffic with its own certificate (the Samsung network does), Java must trust that certificate too. Otherwise the first Android build fails with `unable to find valid certification path`. Get the certificate file from IT (on the first PC it was `~/SAPL_2022.crt`) and add it to the JDK:

```bash
~/development/jdk-21/bin/keytool -importcert -cacerts -storepass changeit -noprompt \
  -alias company-root -file ~/SAPL_2022.crt
```

## 4. Install the Android SDK

You do not need Android Studio. The command-line tools are enough.

1. Open the [Android Studio download page](https://developer.android.com/studio#command-line-tools-only), find **Command line tools only**, and copy the Linux link. The file is named like `commandlinetools-linux-<number>_latest.zip`.
2. Unpack it into `~/Android/Sdk/cmdline-tools/latest`:

   ```bash
   mkdir -p ~/Android/Sdk/cmdline-tools && cd /tmp
   curl -L -o tools.zip "<the link you copied>"
   unzip -q tools.zip -d ~/Android/Sdk/cmdline-tools
   mv ~/Android/Sdk/cmdline-tools/cmdline-tools ~/Android/Sdk/cmdline-tools/latest
   ```

3. Install the parts Flutter 3.50 needs. The NDK (Android's kit for native code) is large, so this takes a few minutes:

   ```bash
   export JAVA_HOME=~/development/jdk-21
   ~/Android/Sdk/cmdline-tools/latest/bin/sdkmanager \
     "platform-tools" "platforms;android-36" "build-tools;36.1.0" "ndk;28.2.13676358" "cmake;3.22.1"
   ```

   If you forget `cmake`, the first Android build installs it by itself.

   The tool may say that `sdkmanager` is deprecated and that `android sdk` replaces it. That is only a warning. The command still works.

## 5. Add the tools to your PATH

Add these lines to the end of `~/.bashrc`, so every new terminal finds the tools:

```bash
# Flutter and Android (MyExpenses)
export JAVA_HOME="$HOME/development/jdk-21"
export ANDROID_HOME="$HOME/Android/Sdk"
export PATH="$HOME/development/flutter/bin:$JAVA_HOME/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"
```

Then open a new terminal (or run `source ~/.bashrc`), tell Flutter where the SDK and JDK are, and accept the Android licenses:

```bash
flutter config --android-sdk ~/Android/Sdk --jdk-dir ~/development/jdk-21
flutter doctor --android-licenses       # read each license and answer y
flutter doctor
```

`flutter doctor` should show ✓ for **Flutter** and **Android toolchain**. In WSL it also shows ✗ for **Chrome** and **Linux toolchain**. You can ignore both: the project does not build a Linux desktop app, and in WSL you open the web version in the Windows browser (step 7).

## 6. Get the project ready

```bash
cd ~/MiniProject/PJ/MyExpenses
flutter pub get
flutter analyze        # should say: No issues found!
flutter test           # should end with: All tests passed!
```

## 7. Run the app

**Web, in WSL.** Start a small web server in WSL and open it in the Windows browser:

```bash
flutter run -d web-server --web-port 8080
```

Then open <http://localhost:8080> in Chrome or Edge on Windows. Keep port 8080 every time, because the web version saves its data per address.

If Windows cannot open the address, turn on mirrored networking for WSL. Put these two lines in `C:\Users\<you>\.wslconfig`, then run `wsl --shutdown` in PowerShell and open WSL again:

```ini
[wsl2]
networkingMode=mirrored
```

**Web, on a PC with Chrome installed** (not WSL): `flutter run -d chrome`.

**Android phone.** Build the app file and copy it to the phone:

```bash
flutter build apk --release --target-platform android-arm64
# The file: build/app/outputs/flutter-apk/app-release.apk
```

`--target-platform android-arm64` builds only for 64-bit ARM, the chip in almost every phone from the last 8 years or more. Without it, Flutter compiles the app three times (also for old 32-bit phones and for x86 emulators). That takes about three times the work and much more memory at the same time. Leave the option out only if you must support a very old phone.

Copy `app-release.apk` to the phone (for example with a USB cable or a cloud drive) and open it there. Android asks you to allow installs from that source the first time. This build is signed with a debug key: it is fine for testing, but not for the Play Store.

To run the app straight from `flutter run`, the phone needs **USB debugging** (Settings → Developer options). WSL cannot see USB devices on its own. Use **Wireless debugging** with `adb pair` and `adb connect` instead, or use Flutter on Windows itself. This has not been tried on the first PC yet.

## Good to know

- **Your expense data does not move with the code.** The app keeps its data on the device: in the browser for the web version (per address, such as `localhost:8080`) and inside the app on a phone. A new PC starts with the sample data. There is no export yet.
- **Test logins:** `owner@test.local` / `owner123` (the owner), `other@test.local` / `other123` (not the owner, sees access denied). The sign-in screen lists them too.
- **Git:** commit messages in this project end with a `Co-Authored-By` line when an AI assistant wrote the change. The memory bank is committed with the code.
- **Troubleshooting:**
  - `flutter: command not found`: open a new terminal, or run `source ~/.bashrc`.
  - `Android license status unknown`: run `flutter doctor --android-licenses` again.
  - `unable to find valid certification path` during an Android build: add the company certificate to the JDK (see [step 3](#3-install-java-jdk-21)).
  - The first `flutter build apk` is slow: it downloads Gradle and its plugins once. On the first PC it took about 14 minutes. Later builds are faster.
  - **WSL freezes or closes during an Android build:** it ran out of memory. Flutter's project template lets Gradle (the Android build tool) use up to 12 GB, which can be more than all of WSL. [`MyExpenses/android/gradle.properties`](MyExpenses/android/gradle.properties) lowers this to a 2 GB heap, at most 2 build steps at a time, and no second Kotlin process. Keep those lines. Also use `--target-platform android-arm64` (step 7) and close big programs you do not need during the build. For more room, give WSL more swap (disk space used as extra memory) in `C:\Users\<you>\.wslconfig`, for example `swap=8GB` under `[wsl2]`. Then run `wsl --shutdown` in PowerShell and open WSL again.
