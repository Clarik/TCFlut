import 'package:material_ui/material_ui.dart';

import '../models/account_summary.dart';
import '../models/entry_kind.dart';
import '../models/tracked_account.dart';
import '../repositories/ledger_repository.dart';
import '../view_models/ledger_view_model.dart';
import 'entry_form_view.dart';
import 'history_view.dart';
import 'widgets/balance_label.dart';
import 'widgets/entry_tile.dart';
import 'widgets/formatting.dart';
import 'widgets/section_header.dart';
import 'widgets/void_entry.dart';

/// What the owner can record in a tracked account.
const ownerPartyKinds = [
  EntryKind.paidForParty,
  EntryKind.advanceToParty,
  EntryKind.repaymentReceived,
  EntryKind.partyPaidForMe,
  EntryKind.repaymentSent,
  EntryKind.spentFromAdvance,
];

/// One account's balance, actions, and latest entries.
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

  void _openForm(
    TrackedAccount account,
    List<EntryKind> kinds, [
    EntryKind? initial,
  ]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EntryFormView(
          ledger: widget.ledger,
          account: account,
          kinds: kinds,
          initialKind: initial ?? kinds.first,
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
    // The history screen may have picked a month. Show everything here.
    if (widget.ledger.month != null) await widget.ledger.setMonth(null);
  }

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final history = ledger.history?.summary.account.id == widget.accountId
            ? ledger.history
            : null;
        final summary = history?.summary ?? ledger.summaryFor(widget.accountId);
        final isOwner = ledger.isOwner;
        final latest = history == null
            ? const <HistoryItem>[]
            : ([...history.entries, ...history.undatedEntries]..sort(
                    (a, b) => b.entry.recordedAt.compareTo(a.entry.recordedAt),
                  ))
                  .take(5)
                  .toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(summary?.account.displayName ?? ''),
            actions: [
              IconButton(
                tooltip: 'Full history',
                icon: const Icon(Icons.history),
                onPressed: _openHistory,
              ),
            ],
          ),
          body: summary == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: ledger.refreshHistory,
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 32),
                    children: [
                      PageWidth(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _SummaryCard(
                              summary: summary,
                              ownerView: isOwner,
                              ownerName: ledger.ownerName,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _actions(summary.account, isOwner),
                              ),
                            ),
                            if (ledger.historyError != null)
                              ListTile(
                                title: Text(
                                  ledger.historyError!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                                trailing: TextButton(
                                  onPressed: ledger.refreshHistory,
                                  child: const Text('Try again'),
                                ),
                              ),
                            SectionHeader(
                              'Latest entries',
                              trailing: TextButton(
                                onPressed: _openHistory,
                                child: const Text('Full history'),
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
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16),
                                child: Text('No entries yet.'),
                              ),
                            for (final item in latest)
                              EntryTile(
                                item: item,
                                ownerView: isOwner,
                                ownerName: ledger.ownerName,
                                accountName:
                                    item.entry.accountId == widget.accountId
                                    ? null
                                    : ledger.accountName(item.entry.accountId),
                                onVoid: isOwner
                                    ? () => confirmAndVoid(
                                        context,
                                        ledger,
                                        item.entry,
                                      )
                                    : null,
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

  List<Widget> _actions(TrackedAccount account, bool isOwner) {
    if (!isOwner) {
      return [
        FilledButton.icon(
          onPressed: () => _openForm(account, [EntryKind.spentFromAdvance]),
          icon: const Icon(Icons.add_shopping_cart),
          label: const Text('Add spending'),
        ),
      ];
    }
    if (account.isPersonal) {
      return [
        FilledButton.icon(
          onPressed: () => _openForm(account, [EntryKind.personalExpense]),
          icon: const Icon(Icons.add),
          label: const Text('Add expense'),
        ),
      ];
    }
    return [
      FilledButton.icon(
        onPressed: () => _openForm(account, ownerPartyKinds),
        icon: const Icon(Icons.add),
        label: const Text('Add entry'),
      ),
      OutlinedButton.icon(
        onPressed: () =>
            _openForm(account, ownerPartyKinds, EntryKind.repaymentReceived),
        icon: const Icon(Icons.payments_outlined),
        label: const Text('Paid me back'),
      ),
    ];
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.summary,
    required this.ownerView,
    required this.ownerName,
  });

  final AccountSummary summary;
  final bool ownerView;
  final String ownerName;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: summary.account.isPersonal
              ? [
                  Text('Your spending', style: text.labelLarge),
                  const SizedBox(height: 4),
                  Text(
                    formatAmount(summary.spendingMinor),
                    key: const Key('spending'),
                    style: text.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  const Text('Your expenses, plus bills others paid for you.'),
                ]
              : [
                  Text('Balance', style: text.labelLarge),
                  const SizedBox(height: 4),
                  BalanceLabel(
                    key: const Key('balance'),
                    balanceMinor: summary.balanceMinor,
                    ownerView: ownerView,
                    ownerName: ownerName,
                    style: text.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Spending: ${formatAmount(summary.spendingMinor)}',
                    key: const Key('spending'),
                  ),
                ],
        ),
      ),
    );
  }
}
