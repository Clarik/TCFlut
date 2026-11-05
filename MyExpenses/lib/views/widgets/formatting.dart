import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';

/// Numbers and dates in the app language. English: "1,500,000" and
/// "26 Nov 2026". Indonesian: "1.500.000" and "26 Nov 2026".
extension Formats on AppLocalizations {
  /// Amounts are whole numbers in the smallest unit.
  String formatAmount(int amountMinor) =>
      NumberFormat.decimalPattern(localeName).format(amountMinor);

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
