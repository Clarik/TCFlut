import 'package:material_ui/material_ui.dart';

import '../models/account_summary.dart';
import '../models/entry_kind.dart';
import '../repositories/ledger_repository.dart';
import '../view_models/entry_order.dart';
import '../view_models/ledger_view_model.dart';
import 'entry_form_view.dart';
import 'history_view.dart';
import 'widgets/balance_label.dart';
import 'widgets/entry_actions.dart';
import 'widgets/entry_labels.dart';
import 'widgets/entry_order_button.dart';
import 'widgets/entry_tile.dart';
import 'widgets/l10n.dart';
import 'widgets/person_actions.dart';
import 'widgets/person_avatar.dart';
import 'widgets/person_dialog.dart';
import 'widgets/section_header.dart';
import 'widgets/settings_scope.dart';

/// One person's balance with Settle, the two entry buttons, and the first
/// entries in the chosen order. The pencil and trash next to the name edit
/// the name or remove the person.
class AccountView extends StatefulWidget {
  const AccountView({super.key, required this.ledger, required this.accountId});

  final LedgerViewModel ledger;
  final String accountId;

  @override
  State<AccountView> createState() => _AccountViewState();
}

class _AccountViewState extends State<AccountView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.ledger.openAccount(widget.accountId),
    );
  }

  void _openForm(AccountSummary summary, EntryKind kind) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EntryFormView(
          ledger: widget.ledger,
          account: summary.account,
          initialKind: kind,
        ),
      ),
    );
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            HistoryView(ledger: widget.ledger, accountId: widget.accountId),
      ),
    );
    // The history screen may have picked a period. Show everything here.
    if (widget.ledger.hasPeriod) await widget.ledger.showAllPeriods();
  }

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final history = ledger.history?.summary.account.id == widget.accountId
            ? ledger.history
            : null;
        final summary = history?.summary ?? ledger.summaryFor(widget.accountId);
        // Removed, for example in another tab, and the list is up to date.
        final gone =
            summary == null &&
            ledger.accountList != null &&
            !ledger.loadingAccounts;
        final latest = history == null
            ? const <HistoryItem>[]
            : sortEntries([
                ...history.entries,
                ...history.undatedEntries,
              ], context.entryOrder).take(5).toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(summary?.account.displayName ?? ''),
            actions: [
              if (summary != null) ...[
                IconButton(
                  tooltip: l10n.fullHistory,
                  icon: const Icon(Icons.history),
                  onPressed: _openHistory,
                ),
              ],
            ],
          ),
          body: summary == null
              ? Center(
                  child: gone
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            l10n.personGone,
                            textAlign: TextAlign.center,
                          ),
                        )
                      : const CircularProgressIndicator(),
                )
              : RefreshIndicator(
                  onRefresh: ledger.refreshHistory,
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 32),
                    children: [
                      PageWidth(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _SummaryCard(summary: summary, ledger: ledger),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _actions(l10n, summary),
                              ),
                            ),
                            if (ledger.historyError != null)
                              ListTile(
                                title: Text(
                                  l10n.ledgerProblem(ledger.historyError!),
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                                trailing: TextButton(
                                  onPressed: ledger.refreshHistory,
                                  child: Text(l10n.tryAgain),
                                ),
                              ),
                            SectionHeader(
                              l10n.entries,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const EntryOrderButton(),
                                  TextButton(
                                    onPressed: _openHistory,
                                    child: Text(l10n.fullHistory),
                                  ),
                                ],
                              ),
                            ),
                            if (history == null)
                              const Padding(
                                padding: EdgeInsets.all(24),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else if (latest.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Text(l10n.noEntries),
                              ),
                            for (final item in latest)
                              EntryTile(
                                item: item,
                                personName: summary.account.displayName,
                                onEdit: () =>
                                    openEditForm(context, ledger, item.entry),
                                onRemove: () => confirmAndRemove(
                                  context,
                                  ledger,
                                  item.entry,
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

  List<Widget> _actions(AppLocalizations l10n, AccountSummary summary) {
    final name = summary.account.displayName;
    return [
      FilledButton.icon(
        key: const Key('send'),
        onPressed: () => _openForm(summary, EntryKind.sent),
        icon: Icon(kindIcon(EntryKind.sent)),
        label: Text(kindChoice(l10n, EntryKind.sent, name)),
      ),
      FilledButton.tonalIcon(
        key: const Key('receive'),
        onPressed: () => _openForm(summary, EntryKind.received),
        icon: Icon(kindIcon(EntryKind.received)),
        label: Text(kindChoice(l10n, EntryKind.received, name)),
      ),
    ];
  }
}

/// Who this screen is about. The first line has the name, with Edit name
/// (pencil) and Remove person (trash) at its right end. The second line has
/// the balance, with Settle at its right end while the balance is not 0.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary, required this.ledger});

  final AccountSummary summary;
  final LedgerViewModel ledger;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final name = summary.account.displayName;
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 12, 16),
        child: Row(
          children: [
            PersonAvatar(name: name, radius: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          key: const Key('person-name'),
                          style: text.titleLarge,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        key: const Key('edit-person'),
                        tooltip: l10n.editPersonName,
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => showRenamePersonDialog(
                          context,
                          ledger,
                          summary.account,
                        ),
                      ),
                      IconButton(
                        key: const Key('remove-person'),
                        tooltip: l10n.removePerson,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: ledger.saving
                            ? null
                            : () => confirmAndRemovePerson(
                                context,
                                ledger,
                                summary,
                              ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: BalanceLabel(
                            key: const Key('balance'),
                            balanceMinor: summary.balanceMinor,
                            style: text.titleMedium,
                          ),
                        ),
                        if (summary.balanceMinor != 0) ...[
                          const SizedBox(width: 12),
                          SettleButton(
                            key: const Key('settle'),
                            ledger: ledger,
                            summary: summary,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
