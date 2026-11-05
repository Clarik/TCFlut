import '../../l10n/app_localizations.dart';
import '../../models/entry_kind.dart';

/// What happened, in plain words, from the viewer's side.
String entryTitle(
  AppLocalizations l10n,
  EntryKind kind, {
  required bool ownerView,
  required String ownerName,
}) {
  if (!ownerView) {
    switch (kind) {
      case EntryKind.paidForParty:
        return l10n.memberKindPaidForParty(ownerName);
      case EntryKind.advanceToParty:
        return l10n.memberKindAdvanceToParty(ownerName);
      case EntryKind.repaymentReceived:
        return l10n.memberKindRepaymentReceived(ownerName);
      case EntryKind.partyPaidForMe:
        return l10n.memberKindPartyPaidForMe(ownerName);
      case EntryKind.repaymentSent:
        return l10n.memberKindRepaymentSent(ownerName);
      default:
        break;
    }
  }
  return switch (kind) {
    EntryKind.paidForParty => l10n.kindPaidForParty,
    EntryKind.advanceToParty => l10n.kindAdvanceToParty,
    EntryKind.repaymentReceived => l10n.kindRepaymentReceived,
    EntryKind.partyPaidForMe => l10n.kindPartyPaidForMe,
    EntryKind.repaymentSent => l10n.kindRepaymentSent,
    EntryKind.spentFromAdvance => l10n.kindSpentFromAdvance,
    EntryKind.personalExpense => l10n.kindPersonalExpense,
    EntryKind.openingBalance => l10n.kindOpeningBalance,
    EntryKind.legacyEntry => l10n.kindLegacyEntry,
    EntryKind.voidEntry => l10n.kindVoidEntry,
  };
}

/// How the entry changes the balance, shown on the entry form.
String entryEffect(
  AppLocalizations l10n,
  EntryKind kind, {
  required bool ownerView,
}) {
  if (!ownerView && kind == EntryKind.spentFromAdvance) {
    return l10n.effectMemberSpentFromAdvance;
  }
  return switch (kind) {
    EntryKind.paidForParty => l10n.effectPaidForParty,
    EntryKind.advanceToParty => l10n.effectAdvanceToParty,
    EntryKind.repaymentReceived => l10n.effectRepaymentReceived,
    EntryKind.partyPaidForMe => l10n.effectPartyPaidForMe,
    EntryKind.repaymentSent => l10n.effectRepaymentSent,
    EntryKind.spentFromAdvance => l10n.effectSpentFromAdvance,
    EntryKind.personalExpense => l10n.effectPersonalExpense,
    EntryKind.openingBalance ||
    EntryKind.legacyEntry ||
    EntryKind.voidEntry => '',
  };
}
