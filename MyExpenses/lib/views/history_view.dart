import 'package:material_ui/material_ui.dart';

import '../repositories/ledger_repository.dart';
import '../view_models/ledger_view_model.dart';
import 'entry_form_view.dart';
import 'widgets/entry_tile.dart';
import 'widgets/l10n.dart';
import 'widgets/section_header.dart';
import 'widgets/entry_actions.dart';

/// Purchases, advances, repayments, and corrections of one account.
/// Undated entries are listed apart from the monthly totals.
class HistoryView extends StatelessWidget {
  const HistoryView({super.key, required this.ledger, required this.accountId});

  final LedgerViewModel ledger;
  final String accountId;

  static const _allMonths = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final history = ledger.history?.summary.account.id == accountId
            ? ledger.history
            : null;
        final account =
            history?.summary.account ?? ledger.accountFor(accountId);
        final name = account == null ? '' : l10n.accountName(account);
        final month = ledger.month;
        final amountStyle = Theme.of(context).textTheme.titleSmall;

        Widget tile(HistoryItem item) => EntryTile(
          item: item,
          ownerView: ledger.isOwner,
          ownerName: ledger.ownerName,
          accountName: _otherAccountName(l10n, item.entry.accountId),
          onFix: canFix(ledger, item.entry)
              ? () => openFixForm(context, ledger, item.entry)
              : null,
          onVoid: ledger.isOwner
              ? () => confirmAndVoid(context, ledger, item.entry)
              : null,
          onRemove: ledger.isOwner
              ? () => confirmAndRemove(context, ledger, item.entry)
              : null,
        );

        Widget note(String text) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(text),
        );

        return Scaffold(
          appBar: AppBar(title: Text(l10n.historyTitle(name))),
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
                                  Text(l10n.historyShow),
                                  const SizedBox(width: 12),
                                  DropdownButton<String>(
                                    key: const Key('month'),
                                    value: month ?? _allMonths,
                                    items: [
                                      DropdownMenuItem(
                                        value: _allMonths,
                                        child: Text(l10n.allMonths),
                                      ),
                                      for (final m in history.months)
                                        DropdownMenuItem(
                                          value: m,
                                          child: Text(l10n.formatMonth(m)),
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
                                  l10n.ledgerProblem(ledger.historyError!),
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                            SectionHeader(l10n.spendingByMonth),
                            if (history.monthlySpendingMinor.isEmpty &&
                                history.undatedSpendingMinor == 0)
                              note(l10n.noSpending),
                            for (final e
                                in history.monthlySpendingMinor.entries)
                              ListTile(
                                title: Text(l10n.formatMonth(e.key)),
                                trailing: Text(
                                  context.amounts.format(e.value),
                                  style: amountStyle,
                                ),
                              ),
                            if (history.undatedSpendingMinor > 0)
                              ListTile(
                                title: Text(l10n.dateNotRecorded),
                                subtitle: Text(l10n.notInMonthlyTotals),
                                trailing: Text(
                                  context.amounts.format(
                                    history.undatedSpendingMinor,
                                  ),
                                  style: amountStyle,
                                ),
                              ),
                            SectionHeader(
                              month == null
                                  ? l10n.entries
                                  : l10n.entriesInMonth(
                                      l10n.formatMonth(month),
                                    ),
                            ),
                            if (history.entries.isEmpty)
                              note(l10n.noDatedEntries),
                            for (final item in history.entries) tile(item),
                            SectionHeader(l10n.dateNotRecorded),
                            if (history.undatedEntries.isEmpty)
                              note(l10n.everyEntryHasDate),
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

  String? _otherAccountName(AppLocalizations l10n, String entryAccountId) {
    if (entryAccountId == accountId) return null;
    final account = ledger.accountFor(entryAccountId);
    return account == null ? null : l10n.accountName(account);
  }
}
