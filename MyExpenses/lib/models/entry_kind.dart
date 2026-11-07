/// Which way the money went. Stored in the `kind` column of the Sheet.
enum EntryKind {
  /// "I sent them". They owe you this amount more.
  sent('sent'),

  /// "They sent me". You owe them this amount more.
  received('received');

  const EntryKind(this.wireName);

  final String wireName;

  static EntryKind fromWire(String value) {
    for (final kind in values) {
      if (kind.wireName == value) return kind;
    }
    throw FormatException('Unknown entry kind: $value');
  }
}
