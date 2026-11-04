import 'package:material_ui/material_ui.dart';

import '../repositories/ledger_repository.dart';
import '../view_models/ledger_view_model.dart';
import 'widgets/entry_tile.dart';
import 'widgets/formatting.dart';
import 'widgets/section_header.dart';
import 'widgets/void_entry.dart';

/// Purchases, advances, repayments, and corrections of one account.
/// Undated entries are listed apart from the monthly totals.
class HistoryView extends StatelessWidget {
  const HistoryView({super.key, required this.ledger, required this.accountId});

  final LedgerViewModel ledger;
  final String accountId;

  static const _allMonths = '';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final history = ledger.history?.summary.account.id == accountId
            ? ledger.history
            : null;
        final name =
            history?.summary.account.displayName ??
            ledger.accountName(accountId);
        final month = ledger.month;
        final amountStyle = Theme.of(context).textTheme.titleSmall;

        Widget tile(HistoryItem item) => EntryTile(
          item: item,
          ownerView: ledger.isOwner,
          ownerName: ledger.ownerName,
          accountName: item.entry.accountId == accountId
              ? null
              : ledger.accountName(item.entry.accountId),
          onVoid: ledger.isOwner
              ? () => confirmAndVoid(context, ledger, item.entry)
              : null,
        );

        Widget note(String text) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(text),
        );

        return Scaffold(
          appBar: AppBar(title: Text('History · $name')),
          body: history == null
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
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                              child: Row(
                                children: [
                                  const Text('Show'),
                                  const SizedBox(width: 12),
                                  DropdownButton<String>(
                                    key: const Key('month'),
                                    value: month ?? _allMonths,
                                    items: [
                                      const DropdownMenuItem(
                                        value: _allMonths,
                                        child: Text('All months'),
                                      ),
                                      for (final m in history.months)
                                        DropdownMenuItem(
                                          value: m,
                                          child: Text(formatMonth(m)),
                                        ),
                                    ],
                                    onChanged: (m) => ledger.setMonth(
                                      m == null || m == _allMonths ? null : m,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (ledger.historyError != null)
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  ledger.historyError!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                            const SectionHeader('Spending by month'),
                            if (history.monthlySpendingMinor.isEmpty &&
                                history.undatedSpendingMinor == 0)
                              note('No spending yet.'),
                            for (final e
                                in history.monthlySpendingMinor.entries)
                              ListTile(
                                title: Text(formatMonth(e.key)),
                                trailing: Text(
                                  formatAmount(e.value),
                                  style: amountStyle,
                                ),
                              ),
                            if (history.undatedSpendingMinor > 0)
                              ListTile(
                                title: const Text('Date not recorded'),
                                subtitle: const Text(
                                  'Not in the monthly totals',
                                ),
                                trailing: Text(
                                  formatAmount(history.undatedSpendingMinor),
                                  style: amountStyle,
                                ),
                              ),
                            SectionHeader(
                              month == null
                                  ? 'Entries'
                                  : 'Entries in ${formatMonth(month)}',
                            ),
                            if (history.entries.isEmpty)
                              note('No dated entries.'),
                            for (final item in history.entries) tile(item),
                            const SectionHeader('Date not recorded'),
                            if (history.undatedEntries.isEmpty)
                              note('Every entry has a date.'),
                            for (final item in history.undatedEntries)
                              tile(item),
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
