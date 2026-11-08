import 'package:material_ui/material_ui.dart';

import '../repositories/local/local_test_tools.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/ledger_view_model.dart';
import '../view_models/settings_view_model.dart';
import 'account_view.dart';
import 'widgets/balance_label.dart';
import 'widgets/entry_actions.dart';
import 'widgets/l10n.dart';
import 'widgets/section_header.dart';
import 'widgets/settings_button.dart';

/// The report: one line per person with the balance, such as "Mom owes
/// you 500,000".
class DashboardView extends StatelessWidget {
  const DashboardView({
    super.key,
    required this.auth,
    required this.ledger,
    required this.settings,
    this.localTools,
  });

  final AuthViewModel auth;
  final LedgerViewModel ledger;
  final SettingsViewModel settings;
  final LocalTestTools? localTools;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final list = ledger.accountList;
        return Scaffold(
          appBar: AppBar(
            title: const Text('MyExpenses'),
            actions: [
              if (localTools != null)
                _LocalToolsMenu(tools: localTools!, ledger: ledger),
              SettingsButton(settings: settings, ledger: ledger),
              IconButton(
                tooltip: l10n.signOut,
                icon: const Icon(Icons.logout),
                onPressed: auth.signOut,
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('add-person'),
            onPressed: () => showAddPersonDialog(context, ledger),
            icon: const Icon(Icons.person_add_alt),
            label: Text(l10n.addPerson),
          ),
          body: list == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: ledger.loadAccounts,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(0, 8, 0, 96),
                    children: [
                      PageWidth(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (ledger.accountsError != null)
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  l10n.ledgerProblem(ledger.accountsError!),
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                            if (list.accounts.isEmpty)
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(l10n.noPeople),
                              ),
                            for (final s in list.accounts)
                              Card(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                child: ListTile(
                                  key: ValueKey('account-${s.account.id}'),
                                  leading: CircleAvatar(
                                    child: Text(
                                      _initial(s.account.displayName),
                                    ),
                                  ),
                                  title: Text(s.account.displayName),
                                  subtitle: BalanceLabel(
                                    balanceMinor: s.balanceMinor,
                                    name: s.account.displayName,
                                  ),
                                  trailing: s.balanceMinor == 0
                                      ? const Icon(Icons.chevron_right)
                                      : SettleButton(
                                          key: ValueKey(
                                            'settle-${s.account.id}',
                                          ),
                                          ledger: ledger,
                                          summary: s,
                                        ),
                                  onTap: () => openAccount(
                                    context,
                                    ledger,
                                    s.account.id,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }

  static String _initial(String name) {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '?' : trimmed.characters.first.toUpperCase();
  }
}

void openAccount(
  BuildContext context,
  LedgerViewModel ledger,
  String accountId,
) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => AccountView(ledger: ledger, accountId: accountId),
    ),
  );
}

Future<void> showAddPersonDialog(BuildContext context, LedgerViewModel ledger) {
  return showDialog<void>(
    context: context,
    builder: (_) => _AddPersonDialog(ledger: ledger),
  );
}

class _AddPersonDialog extends StatefulWidget {
  const _AddPersonDialog({required this.ledger});

  final LedgerViewModel ledger;

  @override
  State<_AddPersonDialog> createState() => _AddPersonDialogState();
}

class _AddPersonDialogState extends State<_AddPersonDialog> {
  final _name = TextEditingController();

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

  Future<void> _finish(Future<bool> Function() action) async {
    final added = await action();
    if (added && mounted) Navigator.of(context).pop();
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
          title: Text(l10n.addPerson),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.addPersonHint),
              const SizedBox(height: 16),
              TextField(
                key: const Key('account-name'),
                controller: _name,
                enabled: !saving && !canRetry,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.personNameLabel,
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (_) =>
                    _finish(() => ledger.addAccount(_name.text)),
              ),
              if (ledger.saveError != null) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.ledgerProblem(ledger.saveError!),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (canRetry) ...[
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
                onPressed: saving
                    ? null
                    : () => _finish(() => ledger.addAccount(_name.text)),
                child: Text(saving ? l10n.saving : l10n.add),
              ),
          ],
        );
      },
    );
  }
}

enum _Tool { loseReply, reset }

class _LocalToolsMenu extends StatelessWidget {
  const _LocalToolsMenu({required this.tools, required this.ledger});

  final LocalTestTools tools;
  final LedgerViewModel ledger;

  Future<void> _onSelected(BuildContext context, _Tool tool) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    switch (tool) {
      case _Tool.loseReply:
        tools.loseNextReply();
        messenger.showSnackBar(SnackBar(content: Text(l10n.testLoseReplyDone)));
      case _Tool.reset:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.testResetTitle),
            content: Text(l10n.testResetBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.testResetConfirm),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        await tools.resetData();
        await Future.wait([ledger.loadAccounts(), ledger.loadCategories()]);
        messenger.showSnackBar(SnackBar(content: Text(l10n.testResetDone)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopupMenuButton<_Tool>(
      tooltip: l10n.testToolsTooltip,
      icon: const Icon(Icons.science_outlined),
      onSelected: (tool) => _onSelected(context, tool),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: _Tool.loseReply,
          child: Text(l10n.testToolLoseReply),
        ),
        PopupMenuItem(value: _Tool.reset, child: Text(l10n.testToolReset)),
      ],
    );
  }
}
