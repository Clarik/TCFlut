import 'package:material_ui/material_ui.dart';

import 'view_models/settings_view_model.dart';

/// The app's green.
const _seed = Color(0xFF2E7D6B);

/// The dark themes make "error" a clear red. Material's own dark red is a
/// soft pink, and "You owe …" should read as red.
const _darkRed = Color(0xFFFF6B6B);

final lightTheme = ThemeData(colorSchemeSeed: _seed);

final darkTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: _seed,
    brightness: Brightness.dark,
  ).copyWith(error: _darkRed),
);

/// Light, with a soft blue page and ocean-blue buttons.
final oceanTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0277BD))
      .copyWith(
        surface: const Color(0xFFEAF4FB),
        surfaceContainerLowest: const Color(0xFFFFFFFF),
        surfaceContainerLow: const Color(0xFFF5FAFE),
        surfaceContainer: const Color(0xFFE1EEF8),
        surfaceContainerHigh: const Color(0xFFD8E8F5),
        surfaceContainerHighest: const Color(0xFFCEE2F2),
      ),
);

/// The themes for [MaterialApp]: `(theme, darkTheme, themeMode)`.
({ThemeData theme, ThemeData darkTheme, ThemeMode mode}) themesFor(
  AppTheme choice,
) => switch (choice) {
  AppTheme.system => (
    theme: lightTheme,
    darkTheme: darkTheme,
    mode: ThemeMode.system,
  ),
  AppTheme.light => (
    theme: lightTheme,
    darkTheme: darkTheme,
    mode: ThemeMode.light,
  ),
  AppTheme.dark => (
    theme: lightTheme,
    darkTheme: darkTheme,
    mode: ThemeMode.dark,
  ),
  AppTheme.ocean => (
    theme: oceanTheme,
    darkTheme: oceanTheme,
    mode: ThemeMode.light,
  ),
};
