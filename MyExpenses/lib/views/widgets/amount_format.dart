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
  /// cents, so any phone keyboard can type them. At most 2 digits after it.
  ///
  /// Thousands separators work when their meaning is clear, as people type
  /// amounts in both languages: "1.500.000", "1,500,000", "1.500.000,50",
  /// "1,500.50". "1.500" and "1,500" alone are refused: they could be 1500
  /// or 1.50 with a typo, and a wrong guess saves a wrong amount.
  /// Null when the text is not an amount.
  static int? parse(String text) {
    final trimmed = text.trim();
    final plain = _amountPattern.firstMatch(trimmed);
    if (plain != null) return _toMinor(plain[1]!, plain[2]);

    final grouped = _groupedPattern.firstMatch(trimmed);
    if (grouped == null) return null;
    final separator = grouped[3]!;
    final decimal = grouped[4];
    final groups = grouped[2]!.length ~/ 4;
    // The cents need the other sign; without cents, one group is unclear.
    if (decimal == null ? groups < 2 : decimal == separator) return null;
    final units = grouped[1]! + grouped[2]!.replaceAll(separator, '');
    if (units.length > _maxUnitDigits) return null;
    return _toMinor(units, grouped[5]);
  }

  static int _toMinor(String units, String? cents) =>
      int.parse(units) * centsPerUnit +
      int.parse((cents ?? '').padRight(2, '0'));

  static const _maxUnitDigits = 13;
  static final _amountPattern = RegExp(r'^(\d{1,13})(?:[.,](\d{0,2}))?$');

  /// "1.500.000,50": up to 3 digits, then groups of 3 after one sign, then
  /// maybe cents after a sign.
  static final _groupedPattern = RegExp(
    r'^(\d{1,3})((?:([.,])\d{3})(?:\3\d{3})*)(?:([.,])(\d{0,2}))?$',
  );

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
