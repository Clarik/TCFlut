import 'package:material_ui/material_ui.dart';

import 'l10n.dart';

/// "Mom owes you 50", "You owe Mom 100", or "Settled".
String balanceText(
  AppLocalizations l10n,
  AmountFormat amounts,
  int balanceMinor, {
  required String name,
}) {
  if (balanceMinor == 0) return l10n.balanceSettled;
  final amount = amounts.format(balanceMinor.abs());
  return balanceMinor > 0
      ? l10n.balanceTheyOweYou(name, amount)
      : l10n.balanceYouOweThem(name, amount);
}

/// The balance as text. "Owes you" uses the normal text color, "You owe"
/// is red, and "Settled" is muted.
class BalanceLabel extends StatelessWidget {
  const BalanceLabel({
    super.key,
    required this.balanceMinor,
    required this.name,
    this.style,
  });

  final int balanceMinor;

  /// The person's name.
  final String name;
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
      balanceText(context.l10n, context.amounts, balanceMinor, name: name),
      style: (style ?? Theme.of(context).textTheme.bodyMedium)?.copyWith(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
