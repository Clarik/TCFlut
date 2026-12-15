import 'package:material_ui/material_ui.dart';

import '../../models/account_summary.dart';
import '../../models/entry_kind.dart';
import '../../models/ledger_entry.dart';
import '../../repositories/ledger_repository.dart' show maxAmountMinor;
import '../../view_models/ledger_view_model.dart';
import 'l10n.dart';

/// "Settle": records the payment that makes the balance 0 at once. See
/// [settleBalance]. Hidden by the caller when the balance is 0.
class SettleButton extends StatelessWidget {
  const SettleButton({super.key, required this.ledger, required this.summary});

  final LedgerViewModel ledger;
  final AccountSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: l10n.settleTooltip,
      // Quiet: a hairline and the text colour. It sits on every row with
      // a balance, so a filled button there outshouts the amounts.
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.onSurface,
          side: BorderSide(color: colors.outlineVariant),
          minimumSize: const Size(48, 40),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        onPressed: ledger.saving
            ? null
            : () => settleBalance(context, ledger, summary),
        icon: Icon(
          Icons.handshake_outlined,
          size: 18,
          color: colors.onSurfaceVariant,
        ),
        label: Text(l10n.settle),
      ),
    );
  }
}

/// Records the payment that makes [summary]'s balance 0, right away, dated
/// today: they send you the money when they owe you, and you send it when
/// you owe them. The message that follows says what was recorded and
/// offers Undo, which removes that entry again.
Future<void> settleBalance(
  BuildContext context,
  LedgerViewModel ledger,
  AccountSummary summary,
) async {
  final balance = summary.balanceMinor;
  if (balance == 0 || ledger.saving) return;
  final l10n = context.l10n;
  // One entry holds at most maxAmountMinor. Say so, instead of a refusal
  // from the server that does not say why.
  if (balance.abs() > maxAmountMinor) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          l10n.settleTooLarge(context.amounts.formatTyped(maxAmountMinor)),
        ),
        duration: const Duration(seconds: 8),
      ),
    );
    return;
  }
  final name = summary.account.displayName;
  // The exact amount, cents too, because that is what is saved.
  final amount = context.amounts.formatTyped(balance.abs());
  final theyPay = balance > 0;
  // A tap after a lost reply sends the same draft again, so it keeps the
  // request ID and the payment is counted once.
  final draft = EntryDraft(
    accountId: summary.account.id,
    kind: theyPay ? EntryKind.received : EntryKind.sent,
    amountMinor: balance.abs(),
    occurredOn: toIsoDate(DateTime.now()),
    settlement: true,
  );
  LedgerEntry? saved;
  void keep(LedgerEntry entry) => saved = entry;
  final messenger = ScaffoldMessenger.of(context);
  await runWithFeedback(
    messenger,
    l10n,
    ledger,
    () => ledger.saveEntry(draft, onSaved: keep),
    retry: () => ledger.retry(onSaved: keep),
    done: theyPay
        ? l10n.settleDoneTheyPaid(name, amount)
        : l10n.settleDoneYouPaid(name, amount),
    undo: () {
      final entry = saved;
      if (entry == null) return;
      runWithFeedback(
        messenger,
        l10n,
        ledger,
        () => ledger.deleteEntry(entry),
        done: l10n.settleUndone,
      );
    },
  );
}

/// Asks first, then moves [entry] to "recently deleted". The message that
/// follows offers Undo.
Future<void> confirmAndRemove(
  BuildContext context,
  LedgerViewModel ledger,
  LedgerEntry entry,
) async {
  final l10n = context.l10n;
  final confirmed = await confirmDialog(
    context,
    title: l10n.removeDialogTitle,
    body: l10n.removeDialogBody,
    cancel: l10n.cancel,
    confirm: l10n.removeDialogConfirm,
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  await runWithFeedback(
    messenger,
    l10n,
    ledger,
    () => ledger.deleteEntry(entry),
    done: l10n.removeDone,
    undo: () => runWithFeedback(
      messenger,
      l10n,
      ledger,
      () => ledger.restoreEntry(entry.id),
      done: l10n.restoreDone,
    ),
  );
}

/// Puts a removed entry back in its account.
Future<void> restoreRemovedEntry(
  BuildContext context,
  LedgerViewModel ledger,
  String entryId,
) {
  final l10n = context.l10n;
  return runWithFeedback(
    ScaffoldMessenger.of(context),
    l10n,
    ledger,
    () => ledger.restoreEntry(entryId),
    done: l10n.restoreDone,
  );
}

/// Asks a yes or no question. True when the user confirmed.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String cancel,
  required String confirm,
  bool destructive = false,
}) async {
  final colors = Theme.of(context).colorScheme;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancel),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: colors.onError,
                )
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// Runs [action] and says how it went. On a lost reply, offers Retry with
/// the same request ([retry], by default `ledger.retry`). [undo], when
/// set, is offered after a success. With no [done], a success shows nothing.
Future<void> runWithFeedback(
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
  LedgerViewModel ledger,
  Future<bool> Function() action, {
  required String? done,
  Future<bool> Function()? retry,
  VoidCallback? undo,
}) async {
  final succeeded = await action();
  messenger.hideCurrentSnackBar();
  if (succeeded) {
    if (done == null) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(done),
        // A message with Undo would stay open by default. Let it go away.
        persist: false,
        duration: Duration(seconds: undo == null ? 4 : 8),
        action: undo == null
            ? null
            : SnackBarAction(label: l10n.undo, onPressed: undo),
      ),
    );
    return;
  }
  final error = ledger.saveError;
  if (error == null) return;
  messenger.showSnackBar(
    SnackBar(
      content: Text(l10n.ledgerProblem(error)),
      duration: const Duration(seconds: 10),
      action: ledger.canRetry
          ? SnackBarAction(
              label: l10n.retry,
              onPressed: () => runWithFeedback(
                messenger,
                l10n,
                ledger,
                retry ?? ledger.retry,
                done: done,
                retry: retry,
                undo: undo,
              ),
            )
          : null,
    ),
  );
}
