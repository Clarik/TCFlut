import '../../models/entry_kind.dart';

/// What happened, in plain words, from the viewer's side.
String entryTitle(
  EntryKind kind, {
  required bool ownerView,
  required String ownerName,
}) {
  if (ownerView) {
    return switch (kind) {
      EntryKind.paidForParty => 'I paid for them',
      EntryKind.advanceToParty => 'I advanced money',
      EntryKind.repaymentReceived => 'Paid me back',
      EntryKind.partyPaidForMe => 'They paid for me',
      EntryKind.repaymentSent => 'I paid them back',
      EntryKind.spentFromAdvance => 'Spent from an advance',
      EntryKind.personalExpense => 'Personal expense',
      EntryKind.openingBalance => 'Opening balance',
      EntryKind.legacyEntry => 'Old record',
      EntryKind.voidEntry => 'Correction',
    };
  }
  return switch (kind) {
    EntryKind.paidForParty => '$ownerName paid for you',
    EntryKind.advanceToParty => 'Advance from $ownerName',
    EntryKind.repaymentReceived => 'You paid $ownerName back',
    EntryKind.partyPaidForMe => 'You paid for $ownerName',
    EntryKind.repaymentSent => '$ownerName paid you back',
    EntryKind.spentFromAdvance => 'Spent from an advance',
    EntryKind.personalExpense => 'Personal expense',
    EntryKind.openingBalance => 'Opening balance',
    EntryKind.legacyEntry => 'Old record',
    EntryKind.voidEntry => 'Correction',
  };
}

/// How the entry changes the balance, shown on the entry form.
String entryEffect(EntryKind kind, {required bool ownerView}) {
  if (!ownerView && kind == EntryKind.spentFromAdvance) {
    return 'Records a purchase made with money you got earlier. '
        'The balance does not change.';
  }
  return switch (kind) {
    EntryKind.paidForParty =>
      'You paid an expense for them. They owe you this amount more.',
    EntryKind.advanceToParty =>
      'You gave them money to spend later. They owe you this amount more.',
    EntryKind.repaymentReceived =>
      'They gave money back. They owe you this amount less. '
          'It can cover several expenses or leave a credit.',
    EntryKind.partyPaidForMe =>
      'They paid a bill for you. They owe you this amount less. '
          'It counts as your own spending.',
    EntryKind.repaymentSent =>
      'You gave money back to them. You owe them this amount less.',
    EntryKind.spentFromAdvance =>
      'A purchase made with money you advanced. The balance does not '
          'change, because the advance already counted.',
    EntryKind.personalExpense =>
      'Your own spending. It does not change any tracked balance.',
    EntryKind.openingBalance ||
    EntryKind.legacyEntry ||
    EntryKind.voidEntry => '',
  };
}
