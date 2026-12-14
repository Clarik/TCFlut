import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_expenses/views/widgets/text_limit.dart';

/// [text] with the cursor at [cursor] (default: the end).
TextEditingValue _value(String text, [int? cursor]) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: cursor ?? text.length),
);

void main() {
  const limit = Utf16LengthLimit(5);

  test('text that fits stays as it is', () {
    final next = _value('abcde');
    expect(limit.formatEditUpdate(_value('abcd'), next), next);
  });

  test('typing into a full field does nothing', () {
    final full = _value('abcde');
    expect(limit.formatEditUpdate(full, _value('abcdef')), full);
  });

  test('a paste keeps what fits, and the text after the cursor stays', () {
    // "ab|e" + paste "XYZW" at the cursor -> room for 2 more.
    final out = limit.formatEditUpdate(_value('abe', 2), _value('abXYZWe', 6));
    expect(out.text, 'abXYe');
    expect(out.selection, const TextSelection.collapsed(offset: 4));
  });

  test('a paste over a selection replaces it, then is cut to fit', () {
    const old = TextEditingValue(
      text: 'abcde',
      selection: TextSelection(baseOffset: 1, extentOffset: 3),
    );
    final out = limit.formatEditUpdate(old, _value('a123456de', 7));
    expect(out.text, 'a12de');
  });

  test('an emoji counts its UTF-16 length and is never cut in half', () {
    // The family emoji is 8 code units: it does not fit in 5.
    const family = '👨‍👩‍👧';
    expect(family.length, 8);
    final out = limit.formatEditUpdate(_value('ab'), _value('ab$family'));
    expect(out.text, 'ab');
    // A 2-unit emoji fits in the 3 units that are left.
    final smile = limit.formatEditUpdate(_value('ab'), _value('ab😀😀'));
    expect(smile.text, 'ab😀');
  });

  test('a change it cannot read keeps the start of the text', () {
    // The old text is already too long, for example from an older version.
    final out = limit.formatEditUpdate(_value('abcdefg'), _value('abcdefgh'));
    expect(out.text, 'abcde');
    expect(out.selection, const TextSelection.collapsed(offset: 5));
  });
}
