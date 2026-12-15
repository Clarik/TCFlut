import 'amount_format.dart';

/// Reads what was typed in an amount field: a plain amount (see
/// [AmountFormat.parse]), or one with a shortcut for its many zeros:
///
/// - "50k", "50rb", "50 ribu" -> 50,000
/// - "1.5jt", "1,5jt", "2 juta" -> 1,500,000 / 2,000,000
///
/// Letters may be upper or lower case. The number before the shortcut
/// follows the same rules as a plain amount, so "1.500rb" is refused like
/// "1.500". Null when the text is not an amount.
int? parseAmountInput(String text) {
  final match = _shortcut.firstMatch(text.trim());
  if (match == null) return AmountFormat.parse(text);
  final number = AmountFormat.parse(match[1]!);
  if (number == null) return null;
  final factor = switch (match[2]!.toLowerCase()) {
    'k' || 'rb' || 'ribu' => 1000,
    _ => 1000000, // jt, juta
  };
  // Far too large: return a number the form calls too large, without
  // overflowing (on the web, numbers above 2^53 lose digits).
  if (number > _maxSafe ~/ factor) return _maxSafe;
  return number * factor;
}

/// The characters an amount field lets through: digits, "." and ",", and
/// the letters of the shortcuts.
final amountInputCharacters = RegExp('[0-9.,kKrRbBiIuUjJtTaA ]');

final _shortcut = RegExp(
  r'^([0-9.,]+)\s*(k|rb|ribu|jt|juta)$',
  caseSensitive: false,
);

const _maxSafe = 9007199254740991; // 2^53 - 1
