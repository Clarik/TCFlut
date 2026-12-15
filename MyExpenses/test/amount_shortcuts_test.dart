import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/views/widgets/amount_shortcuts.dart';

void main() {
  test('plain amounts read as before', () {
    expect(parseAmountInput('1500'), 150000);
    expect(parseAmountInput('12,50'), 1250);
    expect(parseAmountInput('1.500'), isNull);
    expect(parseAmountInput(''), isNull);
  });

  test('k, rb and ribu are thousands', () {
    expect(parseAmountInput('50k'), 5000000); // 50,000.00
    expect(parseAmountInput('50K'), 5000000);
    expect(parseAmountInput('200rb'), 20000000);
    expect(parseAmountInput('200 ribu'), 20000000);
    expect(parseAmountInput('2.5k'), 250000); // 2,500
    expect(parseAmountInput('1,25rb'), 125000); // 1,250
  });

  test('jt and juta are millions', () {
    expect(parseAmountInput('1.5jt'), 150000000); // 1,500,000
    expect(parseAmountInput('1,5jt'), 150000000);
    expect(parseAmountInput('2 juta'), 200000000);
    expect(parseAmountInput('3JT'), 300000000);
  });

  test('unclear or broken shortcuts are refused', () {
    expect(parseAmountInput('1.500rb'), isNull); // 1500 or 1.5? unclear
    expect(parseAmountInput('k'), isNull);
    expect(parseAmountInput('5kk'), isNull);
    expect(parseAmountInput('5 m'), isNull);
    expect(parseAmountInput('jt5'), isNull);
  });

  test('a huge number is too large, not a wrong small one', () {
    final huge = parseAmountInput('9999999999999juta')!;
    expect(huge, greaterThan(99999999999999));
  });

  test('the field lets the shortcut letters through', () {
    for (final text in ['50k', '1,5jt', '2 juta', '200RIBU']) {
      expect(
        text.split('').every(amountInputCharacters.hasMatch),
        isTrue,
        reason: text,
      );
    }
    expect(amountInputCharacters.hasMatch('x'), isFalse);
    expect(amountInputCharacters.hasMatch('-'), isFalse);
  });
}
