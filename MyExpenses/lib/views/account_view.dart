import 'package:material_ui/material_ui.dart';

import '../models/account_summary.dart';
import '../models/entry_kind.dart';
import '../repositories/ledger_repository.dart';
import '../view_models/ledger_view_model.dart';
import 'entry_form_view.dart';
import 'history_view.dart';
import 'widgets/balance_label.dart';
import 'widgets/entry_actions.dart';
import 'widgets/entry_labels.dart';
import 'widgets/entry_tile.dart';
import 'widgets/l10n.dart';
import 'widgets/section_header.dart';

/// One person's balance, the two entry buttons, and the latest entries.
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

  void _openForm(AccountSummary summary, EntryKind kind, {int? amountMinor}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EntryFormView(
          ledger: widget.ledger,
          account: summary.account,
          initialKind: kind,
          initialAmountMinor: amountMinor,
        ),
      ),
    );
  }

  /// Opens the entry that brings the balance to zero: they send you the
  /// money when they owe you, you send it when you owe them.
  void _settleUp(AccountSummary summary) {
    final balance = summary.balanceMinor;
    _openForm(
      summary,
      balance > 0 ? EntryKind.received : EntryKind.sent,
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
                            _SummaryCard(summary: summary),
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
  const _SummaryCard({required this.summary});

  final AccountSummary summary;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.balanceTitle, style: text.labelLarge),
            const SizedBox(height: 4),
            BalanceLabel(
              key: const Key('balance'),
              balanceMinor: summary.balanceMinor,
              name: summary.account.displayName,
              style: text.headlineSmall,
            ),
          ],
        ),
      ),
    );
  }
}
