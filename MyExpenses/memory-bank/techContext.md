# Tech context

## Tools

- WSL2, Ubuntu 24.04, x86_64. No Chrome in WSL (open the web app in Windows Chrome). No sudo without a password.
- Flutter **3.50.1** stable, Dart 3.14, a git clone at `~/development/flutter`. Analytics off.
- JDK: Eclipse Temurin **21** at `~/development/jdk-21` (the system `/usr/lib/jvm` Java 21 is a runtime only, no `javac`). The company HTTPS certificate `~/SAPL_2022.crt` was added to its `cacerts` (alias `samsung-sapl-2022`); without it Gradle downloads fail with "unable to find valid certification path".
- Android SDK at `~/Android/Sdk` (installed 2026-11-26 at the user's request, licenses accepted): cmdline-tools/latest (now called "Android CLI"; `sdkmanager` still works but warns it is deprecated, package names print with `/`), platform-tools, platforms;android-36, build-tools;36.1.0, ndk;28.2.13676358. Flutter 3.50 defaults: compileSdk 36, minSdk 24, NDK 28.2.13676358.
- `flutter config --android-sdk ~/Android/Sdk --jdk-dir ~/development/jdk-21`. `flutter doctor`: Flutter ✓, Android toolchain ✓; Chrome ✗ and Linux toolchain ✗ are expected.
- `~/.bashrc` (end) sets `JAVA_HOME`, `ANDROID_HOME`, and PATH for flutter, the JDK, cmdline-tools, and platform-tools (user's request). Old copy saved in the session scratchpad only.

## Flutter 3.50 differences

- Material moved out of the framework. Use `import 'package:material_ui/material_ui.dart';`.
  `package:flutter/material.dart` is deprecated. `package:flutter/services.dart` and `package:flutter/foundation.dart` are still fine.
- `DropdownButtonFormField` uses `initialValue`, not `value`.
- Translations: use `GlobalMaterialLocalizations.delegates` from `material_ui` (it includes Indonesian Material texts and loads intl date data). Do NOT use `AppLocalizations.localizationsDelegates` from the generated file: it lists the old `package:flutter` Material classes (deprecated). The generated `lib/l10n/app_localizations*.dart` is excluded from analysis for that reason.
- `RadioListTile` `groupValue`/`onChanged` are deprecated: wrap the tiles in `RadioGroup<T>(groupValue:, onChanged:)`.
- Material `Autocomplete` accepts its own `textEditingController` + `focusNode` (give both).
- `tester.pageBack()` finds the back button by the English tooltip "Back". In Indonesian tests tap `find.byTooltip('Kembali')`.
- Widget tests: the test font draws each letter as a wide square, so text is much wider than on a phone; a 360 px test is a hard check. After `tester.ensureVisible` call `pump()` before `tap`. Tap popup menu items by their key, and `pumpAndSettle` before checking the menu closed.
- `showDateRangePicker` with no `initialDateRange` shows "Start Date – End Date" in a header that cannot shrink: it overflows at 360 px. Always pass a start range.
- `package:flutter/foundation.dart` exports a `Category` class too. In files that use the app's `Category` model, import foundation with `hide Category`.

## Packages

`material_ui`, `flutter_localizations` + `intl` (gen-l10n: `l10n.yaml`, ARB files in `lib/l10n/`, `flutter: generate: true`), `shared_preferences` 2.5.6 (legacy `SharedPreferences` API; tests use `SharedPreferences.setMockInitialValues`), `uuid` 4.6.0 (`Uuid().v4()`, `Uuid().v5(namespace, name)`).

## Commands (run in `PJ/MyExpenses`)

The agent's shell may not load `~/.bashrc` (seen 2026-12-14: `flutter: command not found`). Then run `export PATH=$HOME/development/flutter/bin:$PATH` first.

```
flutter analyze
flutter test
flutter build web
flutter build apk --release --target-platform android-arm64   # build/app/outputs/flutter-apk/app-release.apk (none now: deleted 2026-12-14 at the user's request)
flutter run -d web-server --web-port 8080   # then open http://localhost:8080 in the Windows browser
```

**Memory: Android builds crashed WSL** (8 GB VM, 4 CPUs, 2 GB swap; VS Code + Claude already use ~5 GB). The Flutter template's `android/gradle.properties` allowed `-Xmx8G -XX:MaxMetaspaceSize=4G`, the Kotlin daemon copied that, and three ABIs were AOT-compiled at once. Now: `-Xmx2g`, metaspace 1g, `org.gradle.workers.max=2`, daemon idle timeout 10 min, `kotlin.compiler.execution.strategy=in-process`; always build with `--target-platform android-arm64`. Do not raise these again. Measured with these limits (2026-11-26): build processes peaked at 2.5 GB, lowest free memory 889 MB, APK 19.0 MB, 13.6 min on the first run (it also auto-installed `cmake;3.22.1` into the SDK). When killing build processes, use `pkill -x java` (name match). `pkill -f`/`pgrep -f` with a pattern also matches the calling shell and kills it.

New PC setup: `PJ/README.md` (the root README) is the step-by-step guide. Its "Quick start" section (Windows PowerShell, or Linux/WSL/Mac) installs only Git + Flutter and runs the web version with `flutter run -d chrome --web-port 8080`; the Windows steps were written from the Flutter docs and are not yet tried on a clean Windows PC.

Use a fixed port. Local data lives in the browser's localStorage for that address.

## Git

- Several Claude sessions may work at once (round 17: two UI sessions in the main folder). Work in a separate worktree (`git worktree add -b <branch> /home/clarik/workspace/TCFlut-<name> <commit>`), and run `git config core.fileMode false` there too. Never use a bare `git stash`: the stash is shared.
- Windows Node is at `/mnt/c/Program Files/nodejs/node.exe` (no Node in WSL); use it to check JavaScript behavior such as a RegExp.
- Real Chrome check: `C:\Users\Clarik\AppData\Local\Temp\myexpenses-check` (puppeteer-core, `driver.js`, shared with the UI sessions). The QA script is `qa-layout.js`: `node.exe qa-layout.js http://localhost:8093/ [screen-tag]`; shots `shots/qa-<screen>-*.png`. WSL env vars do not reach Windows Node: pass the URL as an argument. Ports in use by other sessions: 8097 (main folder build). The QA build was served on 8093 with a no-cache server. Never run two copies at once (they share browser profile folders).

- Repo root is `PJ/` (the two plan files + `MyExpenses/`; `server/` later).
- HTTPS remote needs a login. SSH works with `~/.ssh/id_rsa`: use `git@github.sec.samsung.net:c-linadi/TCFlut.git`.
- The remote was empty on 2026-11-26. First push goes to `main`.
- Commit messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- `memory-bank/` is committed (user's OK on 2026-11-26). Commit its updates with the code.
