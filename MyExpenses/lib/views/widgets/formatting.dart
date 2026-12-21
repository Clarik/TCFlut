import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';

/// Dates in the app language: "26 Nov 2026" (English) or "26 Nov 2026"
/// (Indonesian, with Indonesian month names). Amounts: see `AmountFormat`.
extension Formats on AppLocalizations {
  /// "2026-11-26" -> "26 Nov 2026".
  String formatDate(String isoDate) =>
      DateFormat('d MMM y', localeName).format(DateTime.parse(isoDate));

  /// A moment, in this device's time zone: "26 Nov 2026, 14:05".
  String formatDateTime(DateTime time) =>
      DateFormat('d MMM y, HH:mm', localeName).format(time.toLocal());

  /// "2026-11" -> "November 2026".
  String formatMonth(String isoMonth) =>
      DateFormat.yMMMM(localeName).format(DateTime.parse('$isoMonth-01'));
}

/// A local date as "YYYY-MM-DD".
String toIsoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// The first and last day a date picker offers: 1 Jan 2000 to the end of
/// five years from now. Widened to include [dates], so an entry with an
/// older or later date still opens the picker (it requires its start date
/// to be inside these limits).
({DateTime first, DateTime last}) pickerLimits(Iterable<DateTime> dates) {
  var first = DateTime(2000);
  var last = DateTime(DateTime.now().year + 5, 12, 31);
  for (final date in dates) {
    final day = DateTime(date.year, date.month, date.day);
    if (day.isBefore(first)) first = day;
    if (day.isAfter(last)) last = day;
  }
  return (first: first, last: last);
}
