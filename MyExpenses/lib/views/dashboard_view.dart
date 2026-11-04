import 'package:material_ui/material_ui.dart';

import '../models/account_summary.dart';
import '../repositories/local/local_test_tools.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/ledger_view_model.dart';
import 'account_view.dart';
import 'widgets/balance_label.dart';
import 'widgets/entry_tile.dart';
import 'widgets/formatting.dart';
import 'widgets/section_header.dart';

/// The owner's dashboard, or a member's list of accounts.
class DashboardView extends StatelessWidget {
  const DashboardView({
    super.key,
    required this.auth,
    required this.ledger,
    this.localTools,
  });

  final AuthViewModel auth;
  final LedgerViewModel ledger;
  final LocalTestTools? localTools;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final list = ledger.accountList;
        final isOwner = ledger.isOwner;
        final personal = list?.accounts
            .where((s) => s.account.isPersonal)
            .firstOrNull;
        final tracked = [
          for (final s in list?.accounts ?? const <AccountSummary>[])
            if (!s.account.isPersonal) s,
        ];
        return Scaffold(
          appBar: AppBar(
            title: Text(
              isOwner ? 'MyExpenses' : 'Hi, ${auth.user?.displayName ?? ''}',
            ),
            actions: [
              if (localTools != null)
                _LocalToolsMenu(tools: localTools!, ledger: ledger),
              IconButton(
                tooltip: 'Sign out',
                icon: const Icon(Icons.logout),
                onPressed: auth.signOut,
              ),
            ],
          ),
          floatingActionButton: isOwner
              ? FloatingActionButton.extended(
                  onPressed: () => showAddAccountDialog(context, ledger),
                  icon: const Icon(Icons.add),
                  label: const Text('Add account'),
                )
              : null,
          body: list == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: ledger.loadAccounts,
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 96),
                    children: [
                      PageWidth(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (ledger.accountsError != null)
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  ledger.accountsError!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                            if (personal != null) ...[
                              const SectionHeader('Personal spending'),
                              Card(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: ListTile(
                                  key: const ValueKey('account-personal'),
                                  leading: const Icon(Icons.person_outline),
                                  title: Text(
                                    formatAmount(personal.spendingMinor),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge,
                                  ),
                                  subtitle: const Text(
                                    'Your expenses and bills others paid '
                                    'for you',
                                  ),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => openAccount(
                                    context,
                                    ledger,
                                    personal.account.id,
                                  ),
                                ),
                              ),
                            ],
                            SectionHeader(
                              isOwner ? 'Tracked accounts' : 'Your accounts',
                            ),
                            if (tracked.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Text(
                                  isOwner
                                      ? 'No tracked accounts yet. Use Add '
                                            'account to track a person or group.'
                                      : 'No accounts yet.',
                                ),
                              ),
                            for (final s in tracked)
                              Card(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                child: ListTile(
                                  key: ValueKey('account-${s.account.id}'),
                                  leading: const Icon(Icons.group_outlined),
                                  title: Text(s.account.displayName),
                                  subtitle: BalanceLabel(
                                    balanceMinor: s.balanceMinor,
                                    ownerView: isOwner,
                                    ownerName: ledger.ownerName,
                                  ),
                                  trailing: const Icon(Icons.chevron_right),
                                  onTap: () => openAccount(
                                    context,
                                    ledger,
                                    s.account.id,
                                  ),
                                ),
                              ),
                            const SectionHeader('Recent entries'),
                            if (list.recentEntries.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16),
                                child: Text('No entries yet.'),
                              ),
                            for (final item in list.recentEntries)
                              EntryTile(
                                item: item,
                                ownerView: isOwner,
                                ownerName: ledger.ownerName,
                                accountName: ledger.accountName(
                                  item.entry.accountId,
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

Future<void> showAddAccountDialog(
  BuildContext context,
  LedgerViewModel ledger,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _AddAccountDialog(ledger: ledger),
  );
}

class _AddAccountDialog extends StatefulWidget {
  const _AddAccountDialog({required this.ledger});

  final LedgerViewModel ledger;

  @override
  State<_AddAccountDialog> createState() => _AddAccountDialogState();
}

class _AddAccountDialogState extends State<_AddAccountDialog> {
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
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final saving = ledger.saving;
        final canRetry = ledger.canRetry;
        return AlertDialog(
          title: const Text('Add account'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('A person or group to track, such as Travel group.'),
              const SizedBox(height: 16),
              TextField(
                key: const Key('account-name'),
                controller: _name,
                enabled: !saving && !canRetry,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) =>
                    _finish(() => ledger.addAccount(_name.text)),
              ),
              if (ledger.saveError != null) ...[
                const SizedBox(height: 12),
                Text(
                  ledger.saveError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (canRetry) ...[
                const SizedBox(height: 8),
                const Text(
                  'Retry sends the same request. '
                  'The account is added only once.',
                ),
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
              child: const Text('Cancel'),
            ),
            if (canRetry)
              FilledButton(
                onPressed: () => _finish(ledger.retry),
                child: const Text('Retry'),
              )
            else
              FilledButton(
                onPressed: saving
                    ? null
                    : () => _finish(() => ledger.addAccount(_name.text)),
                child: Text(saving ? 'Saving…' : 'Add'),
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
    switch (tool) {
      case _Tool.loseReply:
        tools.loseNextReply();
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'The next save is stored, but the app gets no reply. '
              'Then use Retry.',
            ),
          ),
        );
      case _Tool.reset:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Reset sample data?'),
            content: const Text(
              'This deletes every local account and entry on this device '
              'and puts the sample data back.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Reset'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        await tools.resetData();
        await ledger.loadAccounts();
        messenger.showSnackBar(
          const SnackBar(content: Text('Sample data restored.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_Tool>(
      tooltip: 'Local test tools',
      icon: const Icon(Icons.science_outlined),
      onSelected: (tool) => _onSelected(context, tool),
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: _Tool.loseReply,
          child: Text('Test: lose the next reply'),
        ),
        PopupMenuItem(
          value: _Tool.reset,
          child: Text('Test: reset sample data'),
        ),
      ],
    );
  }
}
