import 'package:material_ui/material_ui.dart';

import '../../models/tracked_account.dart';
import '../../repositories/ledger_repository.dart';
import '../../view_models/ledger_view_model.dart';
import 'l10n.dart';
import 'text_limit.dart';

/// Asks for a name and adds the person.
Future<void> showAddPersonDialog(
  BuildContext context,
  LedgerViewModel ledger,
) => _showPersonDialog(context, ledger, null);

/// Asks for a new name for [account] and saves it.
Future<void> showRenamePersonDialog(
  BuildContext context,
  LedgerViewModel ledger,
  TrackedAccount account,
) => _showPersonDialog(context, ledger, account);

Future<void> _showPersonDialog(
  BuildContext context,
  LedgerViewModel ledger,
  TrackedAccount? account,
) async {
  await showDialog<void>(
    context: context,
    // A tap outside would leave a save without its Retry button.
    barrierDismissible: false,
    builder: (_) => _PersonNameDialog(ledger: ledger, account: account),
  );
  // Closed with Back after a lost reply: forget that write, so the screen
  // below (such as the entry form) does not show its Retry.
  ledger.discardPending();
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

  /// The name of the person who already has the typed name, if any.
  String? _taken;

  /// Add or Save was pressed with no name.
  bool _empty = false;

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
    if (name.isEmpty) {
      setState(() => _empty = true);
      return;
    }
    final account = widget.account;
    if (account != null && name == account.displayName) {
      Navigator.of(context).pop();
      return;
    }
    // Two people may not have the same name. The server checks it too.
    final other = personWithName(
      widget.ledger.accountList?.accounts.map((s) => s.account) ?? const [],
      name,
      except: account?.id,
    );
    if (other != null) {
      setState(() => _taken = other.displayName);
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
        return PopScope(
          canPop: !saving,
          child: AlertDialog(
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
                  inputFormatters: const [
                    Utf16LengthLimit(maxPersonNameLength),
                  ],
                  decoration: InputDecoration(
                    labelText: l10n.personNameLabel,
                    border: const OutlineInputBorder(),
                    errorText: _empty
                        ? l10n.nameRequired
                        : _taken == null
                        ? null
                        : l10n.personNameTaken(_taken!),
                    errorMaxLines: 3,
                  ),
                  onChanged: (_) {
                    if (_taken != null || _empty) {
                      setState(() {
                        _taken = null;
                        _empty = false;
                      });
                    }
                  },
                  onSubmitted: (_) => _save(),
                ),
                if (ledger.saveError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    l10n.ledgerProblem(ledger.saveError!),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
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
          ),
        );
      },
    );
  }
}
