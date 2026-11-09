import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/tracked_account.dart';
import '../../repositories/ledger_repository.dart';
import '../../view_models/ledger_view_model.dart';
import 'l10n.dart';

/// Asks for a name and adds the person.
Future<void> showAddPersonDialog(BuildContext context, LedgerViewModel ledger) {
  return showDialog<void>(
    context: context,
    builder: (_) => _PersonNameDialog(ledger: ledger),
  );
}

/// Asks for a new name for [account] and saves it.
Future<void> showRenamePersonDialog(
  BuildContext context,
  LedgerViewModel ledger,
  TrackedAccount account,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _PersonNameDialog(ledger: ledger, account: account),
  );
}

/// Adds a person, or renames [account] when it is set.
class _PersonNameDialog extends StatefulWidget {
  const _PersonNameDialog({required this.ledger, this.account});

  final LedgerViewModel ledger;
  final TrackedAccount? account;

  @override
  State<_PersonNameDialog> createState() => _PersonNameDialogState();
}

class _PersonNameDialogState extends State<_PersonNameDialog> {
  late final _name = TextEditingController(
    text: widget.account?.displayName ?? '',
  );

  bool get _renaming => widget.account != null;

  @override
  void initState() {
    super.initState();
    // Forget an old failed write, so its error is not shown here.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.ledger.discardPending(),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final account = widget.account;
    if (account != null && name == account.displayName) {
      Navigator.of(context).pop();
      return;
    }
    await _finish(
      () => account == null
          ? widget.ledger.addAccount(name)
          : widget.ledger.renameAccount(account.id, name),
    );
  }

  Future<void> _finish(Future<bool> Function() action) async {
    final done = await action();
    if (done && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final saving = ledger.saving;
        final canRetry = ledger.canRetry;
        return AlertDialog(
          title: Text(_renaming ? l10n.editPersonName : l10n.addPerson),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!_renaming) ...[
                Text(l10n.addPersonHint),
                const SizedBox(height: 16),
              ],
              TextField(
                key: const Key('account-name'),
                controller: _name,
                enabled: !saving && !canRetry,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(maxPersonNameLength),
                ],
                decoration: InputDecoration(
                  labelText: l10n.personNameLabel,
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (_) => _save(),
              ),
              if (ledger.saveError != null) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.ledgerProblem(ledger.saveError!),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (canRetry && !_renaming) ...[
                const SizedBox(height: 8),
                Text(l10n.addPersonRetryNote),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving
                  ? null
                  : () {
                      ledger.discardPending();
                      Navigator.of(context).pop();
                    },
              child: Text(l10n.cancel),
            ),
            if (canRetry)
              FilledButton(
                onPressed: () => _finish(ledger.retry),
                child: Text(l10n.retry),
              )
            else
              FilledButton(
                key: const Key('save-person'),
                onPressed: saving ? null : _save,
                child: Text(
                  saving
                      ? l10n.saving
                      : _renaming
                      ? l10n.save
                      : l10n.add,
                ),
              ),
          ],
        );
      },
    );
  }
}
