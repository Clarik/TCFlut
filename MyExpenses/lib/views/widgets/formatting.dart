const _shortMonths = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

const _longMonths = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// 1234567 -> "1,234,567". Amounts are whole numbers in the smallest unit.
String formatAmount(int amountMinor) {
  final digits = amountMinor.abs().toString();
  final buffer = StringBuffer(amountMinor < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// "2026-11-26" -> "26 Nov 2026".
String formatDate(String isoDate) {
  final parts = isoDate.split('-');
  return '${int.parse(parts[2])} ${_shortMonths[int.parse(parts[1]) - 1]} ${parts[0]}';
}

/// "2026-11" -> "November 2026".
String formatMonth(String isoMonth) {
  final parts = isoMonth.split('-');
  return '${_longMonths[int.parse(parts[1]) - 1]} ${parts[0]}';
}

/// A local date as "YYYY-MM-DD".
String toIsoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
