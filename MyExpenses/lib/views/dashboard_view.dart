import 'package:material_ui/material_ui.dart';

import '../models/account_summary.dart';
import '../repositories/local/local_test_tools.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/ledger_view_model.dart';
import '../view_models/settings_view_model.dart';
import 'account_view.dart';
import 'recently_deleted_view.dart';
import 'widgets/balance_label.dart';
import 'widgets/entry_tile.dart';
import 'widgets/l10n.dart';
import 'widgets/section_header.dart';
import 'widgets/settings_button.dart';

/// The owner's dashboard, or a member's list of accounts.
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
              isOwner
                  ? 'MyExpenses'
                  : l10n.greeting(auth.user?.displayName ?? ''),
            ),
            actions: [
              if (localTools != null)
                _LocalToolsMenu(tools: localTools!, ledger: ledger),
              SettingsButton(settings: settings),
              IconButton(
                tooltip: l10n.signOut,
                icon: const Icon(Icons.logout),
                onPressed: auth.signOut,
              ),
            ],
          ),
          floatingActionButton: isOwner
              ? FloatingActionButton.extended(
                  onPressed: () => showAddAccountDialog(context, ledger),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.addAccount),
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
                                  l10n.ledgerProblem(ledger.accountsError!),
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                            if (personal != null) ...[
                              SectionHeader(l10n.personalSpending),
                              Card(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: ListTile(
                                  key: const ValueKey('account-personal'),
                                  leading: const Icon(Icons.person_outline),
                                  title: Text(
                                    context.amounts.format(
                                      personal.spendingMinor,
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge,
                                  ),
                                  subtitle: Text(l10n.personalSpendingHint),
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
                              isOwner
                                  ? l10n.trackedAccounts
                                  : l10n.yourAccounts,
                            ),
                            if (tracked.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Text(
                                  isOwner
                                      ? l10n.noTrackedAccounts
                                      : l10n.noAccounts,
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
                                  title: Text(l10n.accountName(s.account)),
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
                            SectionHeader(
                              l10n.recentEntries,
                              trailing: isOwner
                                  ? TextButton.icon(
                                      key: const Key('recently-deleted'),
                                      onPressed: () =>
                                          openRecentlyDeleted(context, ledger),
                                      icon: const Icon(
                                        Icons.restore_from_trash_outlined,
                                      ),
                                      label: Text(l10n.recentlyDeleted),
                                    )
                                  : null,
                            ),
                            if (list.recentEntries.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Text(l10n.noEntries),
                              ),
                            for (final item in list.recentEntries)
                              EntryTile(
                                item: item,
                                ownerView: isOwner,
                                ownerName: ledger.ownerName,
                                accountName: _accountName(
                                  l10n,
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

  String? _accountName(AppLocalizations l10n, String accountId) {
    final account = ledger.accountFor(accountId);
    return account == null ? null : l10n.accountName(account);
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
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final saving = ledger.saving;
        final canRetry = ledger.canRetry;
        return AlertDialog(
          title: Text(l10n.addAccount),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.addAccountHint),
              const SizedBox(height: 16),
              TextField(
                key: const Key('account-name'),
                controller: _name,
                enabled: !saving && !canRetry,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.accountNameLabel,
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
                Text(l10n.addAccountRetryNote),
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
        await ledger.loadAccounts();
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
