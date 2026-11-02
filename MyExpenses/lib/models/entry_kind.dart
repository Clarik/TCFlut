/// What one Transactions row records.
///
/// [wireName] is the text stored in the `kind` column of the Sheet.
enum EntryKind {
  paidForParty('paid_for_party'),
  advanceToParty('advance_to_party'),
  repaymentReceived('repayment_received'),
  partyPaidForMe('party_paid_for_me'),
  repaymentSent('repayment_sent'),
  spentFromAdvance('spent_from_advance'),
  personalExpense('personal_expense'),

  /// Imported rows. They carry their own signed balance change.
  openingBalance('opening_balance'),
  legacyEntry('legacy_entry'),

  /// A correction row that cancels the entry named in `linked_id`.
  voidEntry('void');

  const EntryKind(this.wireName);

  final String wireName;

  static EntryKind fromWire(String value) {
    for (final kind in values) {
      if (kind.wireName == value) return kind;
    }
    throw FormatException('Unknown entry kind: $value');
  }

  /// A purchase, as opposed to money moving between people.
  bool get isPurchase =>
      this == paidForParty ||
      this == partyPaidForMe ||
      this == spentFromAdvance ||
      this == personalExpense;
}
