import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/views/widgets/amount_format.dart';

void main() {
  final en = AmountFormat('en', showCents: false);
  final id = AmountFormat('id', showCents: false);
  final enCents = AmountFormat('en', showCents: true);
  final idCents = AmountFormat('id', showCents: true);

  test('with cents on, amounts show 2 digits in the language', () {
    expect(enCents.format(150000050), '1,500,000.50');
    expect(idCents.format(150000050), '1.500.000,50');
    expect(enCents.format(150000000), '1,500,000.00');
    expect(enCents.format(5), '0.05');
    expect(enCents.format(-1250), '-12.50');
  });

  test('with cents off, amounts are rounded down to whole numbers', () {
    expect(en.format(150000000), '1,500,000');
    expect(id.format(150000000), '1.500.000');
    expect(en.format(1299), '12');
    expect(id.format(1250), '12');
    expect(en.format(99), '0');
    // Rounding down below zero goes away from zero.
    expect(en.format(-1250), '-13');
    expect(en.format(-1200), '-12');
  });

  test('the typed preview shows typed cents even with cents off', () {
    expect(en.formatTyped(1250), '12.50');
    expect(id.formatTyped(1250), '12,50');
    expect(en.formatTyped(1200), '12');
    expect(enCents.formatTyped(1200), '12.00');
  });

  test('parse reads whole numbers and up to 2 cent digits', () {
    expect(AmountFormat.parse('1500'), 150000);
    expect(AmountFormat.parse(' 12.5 '), 1250);
    expect(AmountFormat.parse('12,50'), 1250);
    expect(AmountFormat.parse('12.05'), 1205);
    expect(AmountFormat.parse('12.'), 1200);
    expect(AmountFormat.parse('0.99'), 99);
    // A thousands separator is not read as cents.
    expect(AmountFormat.parse('1.500'), isNull);
    expect(AmountFormat.parse(''), isNull);
    expect(AmountFormat.parse('.50'), isNull);
    expect(AmountFormat.parse('12.3.4'), isNull);
    expect(AmountFormat.parse('-5'), isNull);
    expect(AmountFormat.parse('12a'), isNull);
    expect(AmountFormat.parse('9999999999999.99'), 999999999999999);
    expect(AmountFormat.parse('99999999999999'), isNull);
  });

  test('parse reads thousands groups when their meaning is clear', () {
    // Indonesian and English, with and without cents.
    expect(AmountFormat.parse('1.500.000'), 150000000);
    expect(AmountFormat.parse('1,500,000'), 150000000);
    expect(AmountFormat.parse('1.500.000,50'), 150000050);
    expect(AmountFormat.parse('1,500,000.5'), 150000050);
    expect(AmountFormat.parse('1.500,50'), 150050);
    expect(AmountFormat.parse('1,500.50'), 150050);
    expect(AmountFormat.parse('12.345.678,'), 1234567800);
    expect(AmountFormat.parse('9.999.999.999.999,99'), 999999999999999);

    // One group alone could be cents with a typo: refused.
    expect(AmountFormat.parse('1.500'), isNull);
    expect(AmountFormat.parse('1,500'), isNull);
    // The same sign for groups and cents, or mixed group signs.
    expect(AmountFormat.parse('1.500.000.50'), isNull);
    expect(AmountFormat.parse('1.500,000'), isNull);
    expect(AmountFormat.parse('1,500.000.000'), isNull);
    // Groups must have 3 digits; the first one 1 to 3.
    expect(AmountFormat.parse('1.50.000'), isNull);
    expect(AmountFormat.parse('1500.000.000'), isNull);
    expect(AmountFormat.parse('1.500.0000'), isNull);
    // Cents: at most 2 digits. Units: at most 13 digits.
    expect(AmountFormat.parse('1.500.000,505'), isNull);
    expect(AmountFormat.parse('99.999.999.999.999'), isNull);
  });

  test('the field text reads back to the same amount', () {
    for (final amount in [1, 99, 100, 1250, 1205, 150000000, 999999]) {
      expect(AmountFormat.parse(en.toInput(amount)), amount);
      expect(AmountFormat.parse(id.toInput(amount)), amount);
    }
    expect(en.toInput(150000000), '1500000');
    expect(en.toInput(1250), '12.50');
    expect(id.toInput(1250), '12,50');
  });
}
