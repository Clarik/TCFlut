import 'package:material_ui/material_ui.dart';

import '../../models/account_summary.dart';
import '../../models/tracked_account.dart';
import '../../repositories/ledger_repository.dart';
import '../../view_models/ledger_view_model.dart';
import 'balance_label.dart';
import 'entry_actions.dart';
import 'l10n.dart';

/// Asks first, then goes back to the main screen and moves the person and
/// all their entries to "recently deleted". The message that follows
/// offers Undo.
Future<void> confirmAndRemovePerson(
  BuildContext context,
  LedgerViewModel ledger,
  AccountSummary summary,
) async {
  final l10n = context.l10n;
  final name = summary.account.displayName;
  final balance = summary.balanceMinor;
  final body = [
    l10n.removePersonBody(name),
    if (balance != 0)
      l10n.removePersonNotSettled(
        balanceText(l10n, context.amounts, balance, name: name),
      ),
  ].join('\n\n');
  final confirmed = await confirmDialog(
    context,
    title: l10n.removePersonTitle(name),
    body: body,
    cancel: l10n.cancel,
    confirm: l10n.removePersonConfirm,
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final accountId = summary.account.id;
  // The person's screens have nothing to show once the person is gone, so
  // go back first. A problem is reported on the main screen.
  Navigator.of(context).popUntil((route) => route.isFirst);
  await runWithFeedback(
    messenger,
    l10n,
    ledger,
    () => ledger.deleteAccount(accountId),
    done: l10n.personRemoved(name),
    undo: () => _restore(messenger, l10n, ledger, summary.account),
  );
}

/// Puts a removed person back, with all their entries.
Future<void> restoreRemovedPerson(
  BuildContext context,
  LedgerViewModel ledger,
  DeletedAccount removed,
) => _restore(
  ScaffoldMessenger.of(context),
  context.l10n,
  ledger,
  removed.summary.account,
);

Future<void> _restore(
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
  LedgerViewModel ledger,
  TrackedAccount account,
) {
  // Someone with the same name is in the list: the server would refuse.
  // This also covers two people with one name from before that rule.
  final other = personWithName(
    ledger.accountList?.accounts.map((s) => s.account) ?? const [],
    account.displayName,
    except: account.id,
  );
  if (other != null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(l10n.personRestoreNameTaken(other.displayName))),
      );
    return Future.value();
  }
  return runWithFeedback(
    messenger,
    l10n,
    ledger,
    () => ledger.restoreAccount(account.id),
    done: l10n.personRestored(account.displayName),
  );
}
