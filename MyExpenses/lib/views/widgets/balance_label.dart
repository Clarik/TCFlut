import 'package:material_ui/material_ui.dart';

import 'l10n.dart';

/// "Mom owes you 50", "You owe Mom 100", or "Settled". Without [name]:
/// "Owes you 50" or "You owe 100", for places where the name is just above.
String balanceText(
  AppLocalizations l10n,
  AmountFormat amounts,
  int balanceMinor, {
  String? name,
}) {
  if (balanceMinor == 0) return l10n.balanceSettled;
  final amount = amounts.format(balanceMinor.abs());
  return switch ((balanceMinor > 0, name)) {
    (true, final String name) => l10n.balanceTheyOweYou(name, amount),
    (false, final String name) => l10n.balanceYouOweThem(name, amount),
    (true, null) => l10n.balanceOwesYouShort(amount),
    (false, null) => l10n.balanceYouOweShort(amount),
  };
}

/// The balance as text, without the name: "Owes you 50", "You owe 100", or
/// "Settled". Use it where the person's name is shown just above. "Owes
/// you" uses the normal text color, "You owe" is red, and "Settled" is
/// muted.
class BalanceLabel extends StatelessWidget {
  const BalanceLabel({super.key, required this.balanceMinor, this.style});

  final int balanceMinor;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = balanceMinor == 0
        ? colors.onSurfaceVariant
        : balanceMinor > 0
        ? colors.onSurface
        : colors.error;
    return Text(
      balanceText(context.l10n, context.amounts, balanceMinor),
      style: (style ?? Theme.of(context).textTheme.bodyMedium)?.copyWith(
        color: color,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
