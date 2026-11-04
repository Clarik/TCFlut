import 'package:material_ui/material_ui.dart';

import '../../models/ledger_entry.dart';
import '../../view_models/ledger_view_model.dart';

/// Asks first, then voids [entry]. On a lost reply, offers Retry with the
/// same request ID.
Future<void> confirmAndVoid(
  BuildContext context,
  LedgerViewModel ledger,
  LedgerEntry entry,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Void this entry?'),
      content: const Text(
        'It stays in history marked as voided, and is left out of the '
        'balance and spending. You can then record the correct entry.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Void'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  await _runWithFeedback(
    ScaffoldMessenger.of(context),
    ledger,
    () => ledger.voidEntry(entry),
  );
}

Future<void> _runWithFeedback(
  ScaffoldMessengerState messenger,
  LedgerViewModel ledger,
  Future<bool> Function() action,
) async {
  final done = await action();
  messenger.hideCurrentSnackBar();
  if (done) {
    messenger.showSnackBar(const SnackBar(content: Text('Entry voided.')));
    return;
  }
  final error = ledger.saveError;
  if (error == null) return;
  messenger.showSnackBar(
    SnackBar(
      content: Text(error),
      duration: const Duration(seconds: 10),
      action: ledger.canRetry
          ? SnackBarAction(
              label: 'Retry',
              onPressed: () =>
                  _runWithFeedback(messenger, ledger, ledger.retry),
            )
          : null,
    ),
  );
}
