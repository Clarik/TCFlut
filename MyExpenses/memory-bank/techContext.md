# Tech context

## Tools

- WSL2, Ubuntu 24.04, x86_64. No Chrome in WSL. No Android SDK.
- Flutter **3.50.1** stable, Dart 3.14, installed at `~/development/flutter`. Not on PATH by default:
  `export PATH="$HOME/development/flutter/bin:$PATH"`
- Analytics turned off (`flutter --disable-analytics`).

## Flutter 3.50 differences

- Material moved out of the framework. Use `import 'package:material_ui/material_ui.dart';`.
  `package:flutter/material.dart` is deprecated. `package:flutter/services.dart` and `package:flutter/foundation.dart` are still fine.
- `DropdownButtonFormField` uses `initialValue`, not `value`.
- Translations: use `GlobalMaterialLocalizations.delegates` from `material_ui` (it includes Indonesian Material texts and loads intl date data). Do NOT use `AppLocalizations.localizationsDelegates` from the generated file: it lists the old `package:flutter` Material classes (deprecated). The generated `lib/l10n/app_localizations*.dart` is excluded from analysis for that reason.
- `RadioListTile` `groupValue`/`onChanged` are deprecated: wrap the tiles in `RadioGroup<T>(groupValue:, onChanged:)`.
- Material `Autocomplete` accepts its own `textEditingController` + `focusNode` (give both).
- `tester.pageBack()` finds the back button by the English tooltip "Back". In Indonesian tests tap `find.byTooltip('Kembali')`.

## Packages

`material_ui`, `flutter_localizations` + `intl` (gen-l10n: `l10n.yaml`, ARB files in `lib/l10n/`, `flutter: generate: true`), `shared_preferences` 2.5.6 (legacy `SharedPreferences` API; tests use `SharedPreferences.setMockInitialValues`), `uuid` 4.6.0 (`Uuid().v4()`, `Uuid().v5(namespace, name)`).

## Commands (run in `PJ/MyExpenses`)

```
flutter analyze
flutter test
flutter build web
flutter run -d web-server --web-port 8080   # then open http://localhost:8080 in the Windows browser
```

Use a fixed port. Local data lives in the browser's localStorage for that address.

## Git

- Repo root is `PJ/` (the two plan files + `MyExpenses/`; `server/` later).
- HTTPS remote needs a login. SSH works with `~/.ssh/id_rsa`: use `git@github.sec.samsung.net:c-linadi/TCFlut.git`.
- The remote was empty on 2026-11-26. First push goes to `main`.
- Commit messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- `memory-bank/` is committed (user's OK on 2026-11-26). Commit its updates with the code.
