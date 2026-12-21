import 'package:material_ui/material_ui.dart';

import '../models/account_summary.dart';
import '../repositories/local/local_test_tools.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/ledger_view_model.dart';
import '../view_models/settings_view_model.dart';
import '../view_models/sync_view_model.dart';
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
import 'widgets/sync_button.dart';
import 'widgets/welcome_card.dart';

/// The report: one line per person with the balance, such as "Mom owes
/// you 500,000".
class DashboardView extends StatelessWidget {
  const DashboardView({
    super.key,
    required this.auth,
    required this.ledger,
    required this.settings,
    required this.sync,
    this.localTools,
  });

  final AuthViewModel auth;
  final LedgerViewModel ledger;
  final SettingsViewModel settings;
  final SyncViewModel sync;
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
              SyncButton(sync: sync, settings: settings),
              IconButton(
                key: const Key('open-search'),
                tooltip: l10n.searchTooltip,
                icon: const Icon(Icons.search),
                onPressed: () => _push(context, SearchView(ledger: ledger)),
              ),
              // Sign out is inside Settings, with a question first: here,
              // next to the gear, one slip of the thumb signed you out.
              SettingsButton(
                settings: settings,
                ledger: ledger,
                sync: sync,
                signedInAs: auth.user?.email,
                onSignOut: auth.signOut,
              ),
            ],
          ),
          // One floating button: the main action. Add person is the last
          // line of the people card.
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('quick-add'),
            heroTag: 'quick-add',
            onPressed: () => openQuickAdd(context, ledger),
            icon: const Icon(Icons.add),
            label: Text(l10n.newEntryTitle),
          ),
          floatingActionButtonLocation: const _PageEndFloat(),
          body: list == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: ledger.loadAccounts,
                  child: ListView(
                    // Room for the button at the bottom.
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
                            if (list.accounts.isNotEmpty)
                              _TotalsCard(
                                list: list,
                                onReports: () =>
                                    _push(context, ReportsView(ledger: ledger)),
                              ),
                            // A new, empty app: a welcome with the steps,
                            // instead of an empty people card.
                            if (list.accounts.isEmpty)
                              WelcomeCard(
                                onAddPerson: () =>
                                    showAddPersonDialog(context, ledger),
                              )
                            else
                              _PeopleCard(
                                ledger: ledger,
                                people: list.accounts,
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

/// The usual bottom-right place, but on a wide screen it stays at the right
/// edge of the page column (720 wide, cards inset 16) instead of the far
/// corner of the window.
class _PageEndFloat extends FloatingActionButtonLocation {
  const _PageEndFloat();

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) {
    final corner = FloatingActionButtonLocation.endFloat.getOffset(geometry);
    final width = geometry.scaffoldSize.width;
    if (width <= 720) return corner;
    final pageRight = (width + 720) / 2 - 16;
    return Offset(
      pageRight - geometry.floatingActionButtonSize.width,
      corner.dy,
    );
  }
}

/// Everyone, one line each, on one card like a page of a ledger. The last
/// line adds a person.
class _PeopleCard extends StatelessWidget {
  const _PeopleCard({required this.ledger, required this.people});

  final LedgerViewModel ledger;
  final List<AccountSummary> people;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // A hairline between people, from the start of the names: 16 padding,
    // the 40 avatar, a 12 gap.
    final rule = Divider(height: 1, indent: 68, color: colors.outlineVariant);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final s in people) ...[
            ListTile(
              key: ValueKey('account-${s.account.id}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              horizontalTitleGap: 12,
              leading: PersonAvatar(name: s.account.displayName),
              title: Text(s.account.displayName),
              // The name is the title, so the balance does not repeat it.
              subtitle: BalanceLabel(balanceMinor: s.balanceMinor),
              trailing: s.balanceMinor == 0
                  ? Icon(Icons.chevron_right, color: colors.onSurfaceVariant)
                  : SettleButton(
                      key: ValueKey('settle-${s.account.id}'),
                      ledger: ledger,
                      summary: s,
                    ),
              onTap: () => openAccount(context, ledger, s.account.id),
            ),
            rule,
          ],
          ListTile(
            key: const Key('add-person'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            horizontalTitleGap: 12,
            leading: SizedBox(
              width: 40,
              child: Icon(Icons.person_add_alt, color: colors.primary),
            ),
            title: Text(
              context.l10n.addPerson,
              style: TextStyle(color: colors.primary),
            ),
            onTap: () => showAddPersonDialog(context, ledger),
          ),
        ],
      ),
    );
  }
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

enum _Tool { loseReply, reset, empty }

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
        final confirmed = await confirmDialog(
          context,
          title: l10n.testResetTitle,
          body: l10n.testResetBody,
          cancel: l10n.cancel,
          confirm: l10n.testResetConfirm,
        );
        if (!confirmed) return;
        await tools.resetData();
        await Future.wait([ledger.loadAccounts(), ledger.loadCategories()]);
        messenger.showSnackBar(SnackBar(content: Text(l10n.testResetDone)));
      case _Tool.empty:
        final confirmed = await confirmDialog(
          context,
          title: l10n.testEmptyTitle,
          body: l10n.testEmptyBody,
          cancel: l10n.cancel,
          confirm: l10n.testEmptyConfirm,
          destructive: true,
        );
        if (!confirmed) return;
        var done = true;
        try {
          await tools.startEmpty();
        } on LedgerException {
          done = false;
        }
        // Shows what is stored now, also after a failed save.
        await Future.wait([ledger.loadAccounts(), ledger.loadCategories()]);
        messenger.showSnackBar(
          SnackBar(
            content: Text(done ? l10n.testEmptyDone : l10n.problemStorageFull),
          ),
        );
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
        PopupMenuItem(
          key: const Key('start-empty'),
          value: _Tool.empty,
          child: Text(l10n.testToolEmpty),
        ),
      ],
    );
  }
}
