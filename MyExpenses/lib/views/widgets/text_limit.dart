import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Stops a text field at [max] UTF-16 code units, the length the server
/// checks. Flutter's own limit counts characters as people see them, so an
/// emoji such as 👨‍👩‍👧 counts 1 there but 8 on the server: a name that fits
/// the field could still be refused.
///
/// Typed or pasted text is cut to the room that is left, and the text
/// around it stays. It never cuts a character in half: when the field is
/// full, typing does nothing.
class Utf16LengthLimit extends TextInputFormatter {
  const Utf16LengthLimit(this.max);

  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final now = newValue.text;
    if (now.length <= max) return newValue;

    // Typing and pasting replace the old selection with new text, and the
    // cursor ends after it. Keep only as much of the new text as fits.
    final old = oldValue.text;
    final start = oldValue.selection.start;
    final oldEnd = oldValue.selection.end;
    final newEnd = newValue.selection.baseOffset;
    final readable =
        old.length <= max &&
        start >= 0 &&
        oldEnd <= old.length &&
        newEnd >= start &&
        newEnd <= now.length &&
        now.startsWith(old.substring(0, start)) &&
        now.substring(newEnd) == old.substring(oldEnd);
    if (readable) {
      final before = old.substring(0, start);
      final after = old.substring(oldEnd);
      final added = _fit(
        now.substring(start, newEnd),
        max - before.length - after.length,
      );
      return TextEditingValue(
        text: '$before$added$after',
        selection: TextSelection.collapsed(offset: start + added.length),
      );
    }

    // Any other change: keep the start of the text, as Flutter does.
    final text = _fit(now, max);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: newEnd.clamp(0, text.length)),
    );
  }

  /// The longest start of [text], in whole characters, that has at most
  /// [room] code units.
  static String _fit(String text, int room) {
    final kept = StringBuffer();
    var length = 0;
    for (final character in text.characters) {
      if (length + character.length > room) break;
      kept.write(character);
      length += character.length;
    }
    return kept.toString();
  }
}
