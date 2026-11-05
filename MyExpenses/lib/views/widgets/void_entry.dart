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
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.voidDialogTitle),
      content: Text(l10n.voidDialogBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.voidDialogCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.voidDialogConfirm),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  await _runWithFeedback(
    ScaffoldMessenger.of(context),
    l10n,
    ledger,
    () => ledger.voidEntry(entry),
  );
}

Future<void> _runWithFeedback(
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
  LedgerViewModel ledger,
  Future<bool> Function() action,
) async {
  final done = await action();
  messenger.hideCurrentSnackBar();
  if (done) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.voidDone)));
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
              onPressed: () =>
                  _runWithFeedback(messenger, l10n, ledger, ledger.retry),
            )
          : null,
    ),
  );
}
