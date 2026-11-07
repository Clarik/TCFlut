import 'package:material_ui/material_ui.dart';

import 'l10n.dart';

/// "They owe you 50", "You owe them 100", or "Settled" on the owner's
/// screen. On a member's screen: "You owe Rik 50" or "Rik owes you 100".
String balanceText(
  AppLocalizations l10n,
  AmountFormat amounts,
  int balanceMinor, {
  required bool ownerView,
  required String ownerName,
}) {
  if (balanceMinor == 0) return l10n.balanceSettled;
  final amount = amounts.format(balanceMinor.abs());
  if (ownerView) {
    return balanceMinor > 0
        ? l10n.balanceTheyOweYou(amount)
        : l10n.balanceYouOweThem(amount);
  }
  return balanceMinor > 0
      ? l10n.balanceYouOweOwner(ownerName, amount)
      : l10n.balanceOwnerOwesYou(ownerName, amount);
}

class BalanceLabel extends StatelessWidget {
  const BalanceLabel({
    super.key,
    required this.balanceMinor,
    required this.ownerView,
    required this.ownerName,
    this.style,
  });

  final int balanceMinor;
  final bool ownerView;
  final String ownerName;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // Positive balance is good for the owner and a debt for the member.
    final owedToViewer = ownerView ? balanceMinor > 0 : balanceMinor < 0;
    final color = balanceMinor == 0
        ? colors.onSurfaceVariant
        : owedToViewer
        ? colors.primary
        : colors.error;
    return Text(
      balanceText(
        context.l10n,
        context.amounts,
        balanceMinor,
        ownerView: ownerView,
        ownerName: ownerName,
      ),
      style: (style ?? Theme.of(context).textTheme.bodyMedium)?.copyWith(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
