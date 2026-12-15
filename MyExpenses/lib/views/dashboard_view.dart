import 'package:material_ui/material_ui.dart';

import '../repositories/local/local_test_tools.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/ledger_view_model.dart';
import '../view_models/settings_view_model.dart';
import '../repositories/ledger_repository.dart';
import 'account_view.dart';
import 'entry_form_view.dart';
import 'reports_view.dart';
import 'search_view.dart';
import 'widgets/balance_label.dart';
import 'widgets/entry_actions.dart';
import 'widgets/l10n.dart';
import 'widgets/person_avatar.dart';
import 'widgets/person_dialog.dart';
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
              IconButton(
                key: const Key('open-search'),
                tooltip: l10n.searchTooltip,
                icon: const Icon(Icons.search),
                onPressed: () => _push(context, SearchView(ledger: ledger)),
              ),
              SettingsButton(settings: settings, ledger: ledger),
              IconButton(
                tooltip: l10n.signOut,
                icon: const Icon(Icons.logout),
                onPressed: auth.signOut,
              ),
            ],
          ),
          floatingActionButton: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FloatingActionButton.extended(
                key: const Key('add-person'),
                heroTag: 'add-person',
                backgroundColor: Theme.of(context)
                    .colorScheme
                    .secondaryContainer,
                foregroundColor: Theme.of(context)
                    .colorScheme
                    .onSecondaryContainer,
                onPressed: () => showAddPersonDialog(context, ledger),
                icon: const Icon(Icons.person_add_alt),
                label: Text(l10n.addPerson),
              ),
              const SizedBox(height: 12),
              FloatingActionButton.extended(
                key: const Key('quick-add'),
                heroTag: 'quick-add',
                onPressed: () => openQuickAdd(context, ledger),
                icon: const Icon(Icons.add),
                label: Text(l10n.newEntryTitle),
              ),
            ],
          ),
          body: list == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: ledger.loadAccounts,
                  child: ListView(
                    // Room for the two buttons at the bottom.
                    padding: const EdgeInsets.fromLTRB(0, 8, 0, 168),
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
                            if (list.accounts.isNotEmpty)
                              _TotalsCard(
                                list: list,
                                onReports: () =>
                                    _push(context, ReportsView(ledger: ledger)),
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
                                  leading: PersonAvatar(
                                    name: s.account.displayName,
                                  ),
                                  title: Text(s.account.displayName),
                                  // The name is the title, so the
                                  // balance does not repeat it.
                                  subtitle: BalanceLabel(
                                    balanceMinor: s.balanceMinor,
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

  static void _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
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

/// "People owe you …" and "You owe …" for everyone together, with the
/// way to the reports.
class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.list, required this.onReports});

  final AccountList list;
  final VoidCallback onReports;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final amounts = context.amounts;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    Widget total(String label, int amount, Color color, Key key) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          // The two figures that matter most in the app, set large: the
          // head of the ledger.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              amounts.format(amount),
              key: key,
              style: theme.textTheme.headlineMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                total(
                  l10n.totalsOwedToYou,
                  list.owedToYouMinor,
                  list.owedToYouMinor == 0
                      ? colors.onSurfaceVariant
                      : colors.onSurface,
                  const Key('total-owed-to-you'),
                ),
                const SizedBox(width: 16),
                total(
                  l10n.totalsYouOwe,
                  list.youOweMinor,
                  list.youOweMinor == 0
                      ? colors.onSurfaceVariant
                      : colors.error,
                  const Key('total-you-owe'),
                ),
              ],
            ),
          ),
          // The way to the reports is the card's last line, like the foot
          // of a ledger page.
          Divider(height: 1, color: colors.outlineVariant),
          InkWell(
            key: const Key('open-reports'),
            onTap: onReports,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    Icon(Icons.bar_chart, size: 18, color: colors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.openReports,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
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
