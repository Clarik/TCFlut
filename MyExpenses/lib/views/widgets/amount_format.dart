import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Amounts are stored as whole cents: 1250 is 12.50.
const centsPerUnit = 100;

/// Shows and reads amounts in the app language.
///
/// With [showCents]: "1,500.50" (English) or "1.500,50" (Indonesian).
/// Without: rounded down to whole numbers, "1,500" or "1.500".
class AmountFormat {
  AmountFormat(String localeName, {required this.showCents})
    : _whole = NumberFormat.decimalPattern(localeName),
      _compact = NumberFormat.compact(locale: localeName);

  final bool showCents;
  final NumberFormat _whole;
  final NumberFormat _compact;

  /// Short, for chart labels: "1.5M" (English) or "1,5 jt" (Indonesian).
  String compact(int amountMinor) =>
      _compact.format(amountMinor / centsPerUnit);

  String get _decimalSeparator => _whole.symbols.DECIMAL_SEP;

  String format(int amountMinor) => showCents
      ? _withCents(amountMinor)
      : _whole.format(_floorToUnits(amountMinor));

  /// For the "You entered" preview: shows the cents that were typed, even
  /// when the setting hides cents, so the user sees exactly what is saved.
  String formatTyped(int amountMinor) =>
      showCents || amountMinor % centsPerUnit != 0
      ? _withCents(amountMinor)
      : _whole.format(amountMinor ~/ centsPerUnit);

  /// Text for the amount field: "1500", or "12.50" / "12,50" with cents.
  /// No thousands separators, so it reads back with [parse].
  String toInput(int amountMinor) {
    final units = amountMinor ~/ centsPerUnit;
    final cents = amountMinor % centsPerUnit;
    if (cents == 0) return '$units';
    return '$units$_decimalSeparator${cents.toString().padLeft(2, '0')}';
  }

  /// "1500", "12.5", or "12,50" -> cents. "." and "," both work before the
  /// cents, so any phone keyboard can type them. At most 2 digits after it;
  /// "1.500" is refused, so a thousands separator is not read as cents.
  /// Null when the text is not an amount.
  static int? parse(String text) {
    final match = _amountPattern.firstMatch(text.trim());
    if (match == null) return null;
    final units = int.parse(match[1]!);
    final cents = int.parse((match[2] ?? '').padRight(2, '0'));
    return units * centsPerUnit + cents;
  }

  static final _amountPattern = RegExp(r'^(\d{1,13})(?:[.,](\d{0,2}))?$');

  String _withCents(int amountMinor) {
    final sign = amountMinor < 0 ? '-' : '';
    final abs = amountMinor.abs();
    final cents = (abs % centsPerUnit).toString().padLeft(2, '0');
    return '$sign${_whole.format(abs ~/ centsPerUnit)}$_decimalSeparator$cents';
  }

  /// Rounds down, also below zero: -12.50 becomes -13.
  static int _floorToUnits(int amountMinor) =>
      (amountMinor - amountMinor % centsPerUnit) ~/ centsPerUnit;
}

/// Passes the "Show cents" setting down to every screen.
class AmountSettings extends InheritedWidget {
  const AmountSettings({
    super.key,
    required this.showCents,
    required super.child,
  });

  final bool showCents;

  static bool showCentsOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AmountSettings>()?.showCents ??
      false;

  @override
  bool updateShouldNotify(AmountSettings oldWidget) =>
      oldWidget.showCents != showCents;
}
