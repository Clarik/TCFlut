import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';

/// Dates in the app language: "26 Nov 2026" (English) or "26 Nov 2026"
/// (Indonesian, with Indonesian month names). Amounts: see `AmountFormat`.
extension Formats on AppLocalizations {
  /// "2026-11-26" -> "26 Nov 2026".
  String formatDate(String isoDate) =>
      DateFormat('d MMM y', localeName).format(DateTime.parse(isoDate));

  /// "2026-11" -> "November 2026".
  String formatMonth(String isoMonth) =>
      DateFormat.yMMMM(localeName).format(DateTime.parse('$isoMonth-01'));
}

/// A local date as "YYYY-MM-DD".
String toIsoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
