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
import 'widgets/l10n.dart';
import 'widgets/section_header.dart';
import 'widgets/entry_actions.dart';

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
    List<EntryKind> kinds, {
    EntryKind? initial,
    int? amountMinor,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EntryFormView(
          ledger: widget.ledger,
          account: account,
          kinds: kinds,
          initialKind: initial ?? kinds.first,
          initialAmountMinor: amountMinor,
        ),
      ),
    );
  }

  /// Opens the repayment that brings the balance to zero: Paid me back when
  /// they owe you, I paid them back when you owe them.
  void _settleUp(AccountSummary summary) {
    final balance = summary.balanceMinor;
    _openForm(
      summary.account,
      ownerPartyKinds,
      initial: balance > 0
          ? EntryKind.repaymentReceived
          : EntryKind.repaymentSent,
      amountMinor: balance.abs(),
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
    final l10n = context.l10n;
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
            title: Text(
              summary == null ? '' : l10n.accountName(summary.account),
            ),
            actions: [
              IconButton(
                tooltip: l10n.fullHistory,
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
                                children: _actions(l10n, summary, isOwner),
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
                              l10n.latestEntries,
                              trailing: TextButton(
                                onPressed: _openHistory,
                                child: Text(l10n.fullHistory),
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
                                ownerView: isOwner,
                                ownerName: ledger.ownerName,
                                accountName: _otherAccountName(
                                  l10n,
                                  item.entry.accountId,
                                ),
                                onFix: canFix(ledger, item.entry)
                                    ? () => openFixForm(
                                        context,
                                        ledger,
                                        item.entry,
                                      )
                                    : null,
                                onVoid: isOwner
                                    ? () => confirmAndVoid(
                                        context,
                                        ledger,
                                        item.entry,
                                      )
                                    : null,
                                onRemove: isOwner
                                    ? () => confirmAndRemove(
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

  /// The account name of an entry from another account, as in Personal,
  /// which also lists bills others paid for you.
  String? _otherAccountName(AppLocalizations l10n, String accountId) {
    if (accountId == widget.accountId) return null;
    final account = widget.ledger.accountFor(accountId);
    return account == null ? null : l10n.accountName(account);
  }

  List<Widget> _actions(
    AppLocalizations l10n,
    AccountSummary summary,
    bool isOwner,
  ) {
    final account = summary.account;
    if (!isOwner) {
      return [
        FilledButton.icon(
          onPressed: () => _openForm(account, [EntryKind.spentFromAdvance]),
          icon: const Icon(Icons.add_shopping_cart),
          label: Text(l10n.addSpending),
        ),
      ];
    }
    if (account.isPersonal) {
      return [
        FilledButton.icon(
          onPressed: () => _openForm(account, [EntryKind.personalExpense]),
          icon: const Icon(Icons.add),
          label: Text(l10n.addExpense),
        ),
      ];
    }
    return [
      FilledButton.icon(
        onPressed: () => _openForm(account, ownerPartyKinds),
        icon: const Icon(Icons.add),
        label: Text(l10n.addEntry),
      ),
      OutlinedButton.icon(
        onPressed: () => _openForm(
          account,
          ownerPartyKinds,
          initial: EntryKind.repaymentReceived,
        ),
        icon: const Icon(Icons.payments_outlined),
        label: Text(l10n.kindRepaymentReceived),
      ),
      if (summary.balanceMinor != 0)
        OutlinedButton.icon(
          key: const Key('settle-up'),
          onPressed: () => _settleUp(summary),
          icon: const Icon(Icons.handshake_outlined),
          label: Text(l10n.settleUp),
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
    final l10n = context.l10n;
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: summary.account.isPersonal
              ? [
                  Text(l10n.yourSpending, style: text.labelLarge),
                  const SizedBox(height: 4),
                  Text(
                    context.amounts.format(summary.spendingMinor),
                    key: const Key('spending'),
                    style: text.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(l10n.yourSpendingHint),
                ]
              : [
                  Text(l10n.balanceTitle, style: text.labelLarge),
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
                    l10n.spendingLine(
                      context.amounts.format(summary.spendingMinor),
                    ),
                    key: const Key('spending'),
                  ),
                ],
        ),
      ),
    );
  }
}
