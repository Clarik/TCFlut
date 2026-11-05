import 'package:material_ui/material_ui.dart';

import '../../models/ledger_entry.dart';
import '../../view_models/ledger_view_model.dart';
import 'l10n.dart';

/// Asks first, then voids [entry]. On a lost reply, offers Retry with the
/// same request ID.
Future<void> confirmAndVoid(
  BuildContext context,
  LedgerViewModel ledger,
  LedgerEntry entry,
) async {
  final l10n = context.l10n;
  final confirmed = await _confirm(
    context,
    title: l10n.voidDialogTitle,
    body: l10n.voidDialogBody,
    cancel: l10n.voidDialogCancel,
    confirm: l10n.voidDialogConfirm,
  );
  if (!confirmed || !context.mounted) return;
  await _runWithFeedback(
    ScaffoldMessenger.of(context),
    l10n,
    ledger,
    () => ledger.voidEntry(entry),
    done: l10n.voidDone,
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
  final confirmed = await _confirm(
    context,
    title: l10n.removeDialogTitle,
    body: l10n.removeDialogBody,
    cancel: l10n.cancel,
    confirm: l10n.removeDialogConfirm,
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  await _runWithFeedback(
    messenger,
    l10n,
    ledger,
    () => ledger.deleteEntry(entry),
    done: l10n.removeDone,
    undo: () => _runWithFeedback(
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
  return _runWithFeedback(
    ScaffoldMessenger.of(context),
    l10n,
    ledger,
    () => ledger.restoreEntry(entryId),
    done: l10n.restoreDone,
  );
}

Future<bool> _confirm(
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
/// the same request. [undo], when set, is offered after a success.
Future<void> _runWithFeedback(
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
  LedgerViewModel ledger,
  Future<bool> Function() action, {
  required String done,
  VoidCallback? undo,
}) async {
  final succeeded = await action();
  messenger.hideCurrentSnackBar();
  if (succeeded) {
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
              onPressed: () => _runWithFeedback(
                messenger,
                l10n,
                ledger,
                ledger.retry,
                done: done,
                undo: undo,
              ),
            )
          : null,
    ),
  );
}
