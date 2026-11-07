import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../repositories/ledger_repository.dart';
import '../view_models/ledger_view_model.dart';
import 'entry_form_view.dart';
import 'widgets/entry_actions.dart';
import 'widgets/entry_tile.dart';
import 'widgets/l10n.dart';
import 'widgets/section_header.dart';

/// One person's entries for a month or for all months, with what was sent
/// each way per category. Undated entries are listed apart.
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
        final name = account?.displayName ?? '';
        final month = ledger.month;

        Widget tile(HistoryItem item) => EntryTile(
          item: item,
          personName: name,
          onEdit: () => openEditForm(context, ledger, item.entry),
          onRemove: () => confirmAndRemove(context, ledger, item.entry),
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
                            SectionHeader(l10n.byCategory),
                            if (history.categoryTotals.isEmpty)
                              note(l10n.noTotals),
                            for (final total in history.categoryTotals)
                              _TotalTile(total: total, personName: name),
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
}

/// One category: what you sent and what they sent.
class _TotalTile extends StatelessWidget {
  const _TotalTile({required this.total, required this.personName});

  final CategoryTotal total;
  final String personName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final amounts = context.amounts;
    final title = switch (total.group) {
      CategoryGroup.named => total.name!,
      CategoryGroup.none => l10n.noCategory,
      CategoryGroup.deleted => l10n.deletedCategory,
    };
    final parts = [
      if (total.sentMinor > 0)
        l10n.youSentAmount(amounts.format(total.sentMinor)),
      if (total.receivedMinor > 0)
        l10n.theySentAmount(personName, amounts.format(total.receivedMinor)),
    ];
    return ListTile(
      key: ValueKey('total-${total.group.name}-${total.name ?? ''}'),
      leading: const Icon(Icons.label_outline),
      title: Text(title),
      subtitle: Text(parts.join(' · ')),
    );
  }
}
