import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_expenses/l10n/app_localizations.dart';
import 'package:my_expenses/views/widgets/formatting.dart';

Map<String, Object?> _arb(String code) =>
    jsonDecode(File('lib/l10n/app_$code.arb').readAsStringSync())
        as Map<String, Object?>;

Set<String> _messageKeys(Map<String, Object?> arb) => {
  for (final key in arb.keys)
    if (!key.startsWith('@')) key,
};

Set<String> _placeholders(Object? text) => {
  for (final match in RegExp(r'\{(\w+)\}').allMatches(text! as String))
    match[1]!,
};

void main() {
  test('Indonesian has every English text, with the same placeholders', () {
    final en = _arb('en');
    final id = _arb('id');
    expect(_messageKeys(id), _messageKeys(en));
    for (final key in _messageKeys(en)) {
      expect(_placeholders(id[key]), _placeholders(en[key]), reason: key);
    }
  });

  test('numbers and dates follow the language', () async {
    await initializeDateFormatting();
    final en = lookupAppLocalizations(const Locale('en'));
    final id = lookupAppLocalizations(const Locale('id'));
    expect(en.formatAmount(1500000), '1,500,000');
    expect(id.formatAmount(1500000), '1.500.000');
    expect(en.formatAmount(-1200), '-1,200');
    expect(en.formatDate('2026-08-05'), '5 Aug 2026');
    expect(id.formatDate('2026-08-05'), '5 Agu 2026');
    expect(en.formatMonth('2026-05'), 'May 2026');
    expect(id.formatMonth('2026-05'), 'Mei 2026');
  });
}
