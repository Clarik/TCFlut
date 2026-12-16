import 'package:material_ui/material_ui.dart';

import 'view_models/settings_view_model.dart';

// The look: a family money book. The pages are a quiet neutral, the green
// is kept for the one action that matters on a screen and for the charts,
// and every amount is set in figures of equal width, so columns of money
// line up like a ledger.

/// The app's green.
const _seed = Color(0xFF2E7D6B);

/// The dark themes make "error" a clear red. Material's own dark red is a
/// soft pink, and "You owe …" should read as red.
const _darkRed = Color(0xFFFF6B6B);

/// Light: a near-white page, white cards, grey steps for raised parts.
final _lightScheme = ColorScheme.fromSeed(seedColor: _seed).copyWith(
  surface: const Color(0xFFFAFAF9),
  surfaceBright: const Color(0xFFFAFAF9),
  surfaceDim: const Color(0xFFE0E0DD),
  surfaceContainerLowest: const Color(0xFFFFFFFF),
  surfaceContainerLow: const Color(0xFFFFFFFF),
  surfaceContainer: const Color(0xFFF4F4F2),
  surfaceContainerHigh: const Color(0xFFEFEFED),
  surfaceContainerHighest: const Color(0xFFE8E8E5),
  onSurface: const Color(0xFF1C1C1B),
  onSurfaceVariant: const Color(0xFF5A5A57),
  outline: const Color(0xFF8A8A86),
  outlineVariant: const Color(0xFFE2E2DF),
  // Tonal buttons, the info box, and entry icons: quiet grey, not green.
  secondaryContainer: const Color(0xFFEDEDEA),
  onSecondaryContainer: const Color(0xFF1C1C1B),
);

/// Dark: graphite steps; depth from surfaces and hairlines.
final _darkScheme =
    ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
    ).copyWith(
      error: _darkRed,
      surface: const Color(0xFF141415),
      surfaceBright: const Color(0xFF39393B),
      surfaceDim: const Color(0xFF141415),
      surfaceContainerLowest: const Color(0xFF0F0F10),
      surfaceContainerLow: const Color(0xFF1A1A1B),
      surfaceContainer: const Color(0xFF1F1F20),
      surfaceContainerHigh: const Color(0xFF242425),
      surfaceContainerHighest: const Color(0xFF2B2B2D),
      onSurface: const Color(0xFFEDEDEC),
      onSurfaceVariant: const Color(0xFFA3A3A0),
      outline: const Color(0xFF85858A),
      outlineVariant: const Color(0xFF303032),
      secondaryContainer: const Color(0xFF2B2B2D),
      onSecondaryContainer: const Color(0xFFEDEDEC),
    );

/// Light, with a soft blue page and ocean-blue buttons.
final _oceanScheme = ColorScheme.fromSeed(seedColor: const Color(0xFF0277BD))
    .copyWith(
      surface: const Color(0xFFEAF4FB),
      surfaceContainerLowest: const Color(0xFFFFFFFF),
      surfaceContainerLow: const Color(0xFFF5FAFE),
      surfaceContainer: const Color(0xFFE1EEF8),
      surfaceContainerHigh: const Color(0xFFD8E8F5),
      surfaceContainerHighest: const Color(0xFFCEE2F2),
    );

final lightTheme = _ledgerTheme(_lightScheme);

final darkTheme = _ledgerTheme(_darkScheme);

final oceanTheme = _ledgerTheme(_oceanScheme);

/// Corners: controls 10, chips 8, cards 12, dialogs 20.
const _controlRadius = BorderRadius.all(Radius.circular(10));
const _controlShape = WidgetStatePropertyAll<OutlinedBorder>(
  RoundedRectangleBorder(borderRadius: _controlRadius),
);

/// Buttons are 48 tall, one step under the 56 of a text field, so a form's
/// Save sits in proportion with its fields. A button squeezed by its
/// parent, like a day in the calendar, keeps the parent's size.
const _controlSize = WidgetStatePropertyAll<Size>(Size(48, 48));

/// Figures of equal width, so amounts line up in columns.
const _tabular = [FontFeature.tabularFigures()];

ThemeData _ledgerTheme(ColorScheme scheme) {
  // IBM Plex Sans (bundled, see pubspec.yaml): calm and exact, with even
  // figures, for a book of amounts.
  final base = ThemeData(colorScheme: scheme, fontFamily: 'IBMPlexSans');
  const buttons = ButtonStyle(shape: _controlShape, minimumSize: _controlSize);
  return base.copyWith(
    textTheme: _withTabularFigures(base.textTheme),
    primaryTextTheme: _withTabularFigures(base.primaryTextTheme),
    // Flat cards with a hairline. Shadows only on what floats.
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    filledButtonTheme: const FilledButtonThemeData(style: buttons),
    outlinedButtonTheme: const OutlinedButtonThemeData(style: buttons),
    textButtonTheme: const TextButtonThemeData(style: buttons),
    // The chosen segment is the selection: a faint green wash with green
    // text, clear but quieter than the Save button under it.
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: _controlShape,
        minimumSize: _controlSize,
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary.withValues(alpha: 0.10)
              : null,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? scheme.primary : null,
        ),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
    ),
    // Popups use the card surface (white in light), so the grey parts
    // inside them, like the info box in the entry form, stand out.
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
    ),
    // The main button of a screen ("New entry") is the solid green one.
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: _controlRadius),
    ),
  );
}

TextTheme _withTabularFigures(TextTheme t) {
  TextStyle? tabular(TextStyle? style) =>
      style?.copyWith(fontFeatures: _tabular);
  return t.copyWith(
    displayLarge: tabular(t.displayLarge),
    displayMedium: tabular(t.displayMedium),
    displaySmall: tabular(t.displaySmall),
    headlineLarge: tabular(t.headlineLarge),
    headlineMedium: tabular(t.headlineMedium),
    headlineSmall: tabular(t.headlineSmall),
    titleLarge: tabular(t.titleLarge),
    titleMedium: tabular(t.titleMedium),
    titleSmall: tabular(t.titleSmall),
    bodyLarge: tabular(t.bodyLarge),
    bodyMedium: tabular(t.bodyMedium),
    bodySmall: tabular(t.bodySmall),
    labelLarge: tabular(t.labelLarge),
    labelMedium: tabular(t.labelMedium),
    labelSmall: tabular(t.labelSmall),
  );
}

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
