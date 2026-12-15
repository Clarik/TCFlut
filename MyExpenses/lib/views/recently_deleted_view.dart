import 'package:material_ui/material_ui.dart';

import '../repositories/ledger_repository.dart';
import '../view_models/ledger_view_model.dart';
import 'widgets/balance_label.dart';
import 'widgets/entry_actions.dart';
import 'widgets/entry_labels.dart';
import 'widgets/l10n.dart';
import 'widgets/person_actions.dart';
import 'widgets/section_header.dart';

/// People and entries removed in the last 24 hours, with Restore.
class RecentlyDeletedView extends StatefulWidget {
  const RecentlyDeletedView({super.key, required this.ledger});

  final LedgerViewModel ledger;

  @override
  State<RecentlyDeletedView> createState() => _RecentlyDeletedViewState();
}

class _RecentlyDeletedViewState extends State<RecentlyDeletedView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.ledger.loadDeleted(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final now = DateTime.now();
        // The server deletes expired ones on its next call. Hide them now.
        final deleted = ledger.deleted
            ?.where((d) => d.expiresAt.isAfter(now))
            .toList();
        final people =
            ledger.deletedPeople
                ?.where((d) => d.expiresAt.isAfter(now))
                .toList() ??
            const <DeletedAccount>[];
        final error = ledger.deletedError;
        return Scaffold(
          appBar: AppBar(title: Text(l10n.recentlyDeleted)),
          body: RefreshIndicator(
            onRefresh: ledger.loadDeleted,
            child: ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                PageWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Text(l10n.recentlyDeletedHint),
                      ),
                      if (error != null)
                        ListTile(
                          title: Text(
                            l10n.ledgerProblem(error),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                          trailing: TextButton(
                            onPressed: ledger.loadDeleted,
                            child: Text(l10n.tryAgain),
                          ),
                        ),
                      if (deleted == null && error == null)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (deleted != null &&
                          deleted.isEmpty &&
                          people.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(l10n.noDeletedEntries),
                        ),
                      if (people.isNotEmpty) ...[
                        SectionHeader(l10n.deletedPeople),
                        for (final p in people)
                          _DeletedPersonTile(
                            removed: p,
                            ledger: ledger,
                            now: now,
                          ),
                        if (deleted != null && deleted.isNotEmpty)
                          SectionHeader(l10n.entries),
                      ],
                      for (final d in deleted ?? const <DeletedEntry>[])
                        _DeletedTile(deleted: d, ledger: ledger, now: now),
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

/// "3 hours left" or "Less than 1 hour left".
String _timeLeft(AppLocalizations l10n, DateTime expiresAt, DateTime now) {
  final left = expiresAt.difference(now);
  return left < const Duration(hours: 1)
      ? l10n.deletedUnderAnHour
      : l10n.deletedHoursLeft((left.inMinutes / 60).ceil());
}

/// A removed person: the balance they had, how many entries come back,
/// and the time left.
class _DeletedPersonTile extends StatelessWidget {
  const _DeletedPersonTile({
    required this.removed,
    required this.ledger,
    required this.now,
  });

  final DeletedAccount removed;
  final LedgerViewModel ledger;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final summary = removed.summary;
    final details = [
      balanceText(l10n, context.amounts, summary.balanceMinor),
      l10n.deletedPersonEntries(removed.entryCount),
    ];
    return ListTile(
      key: ValueKey('deleted-person-${summary.account.id}'),
      leading: const Icon(Icons.person_outline),
      title: Text(summary.account.displayName),
      subtitle: Text(
        '${details.join(' · ')}\n${_timeLeft(l10n, removed.expiresAt, now)}',
      ),
      isThreeLine: true,
      trailing: TextButton(
        onPressed: ledger.saving
            ? null
            : () => restoreRemovedPerson(context, ledger, removed),
        child: Text(l10n.restore),
      ),
    );
  }
}

class _DeletedTile extends StatelessWidget {
  const _DeletedTile({
    required this.deleted,
    required this.ledger,
    required this.now,
  });

  final DeletedEntry deleted;
  final LedgerViewModel ledger;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final entry = deleted.item.entry;
    final title = entryTitle(l10n, entry.kind, deleted.accountName);
    final category = l10n.categoryOf(deleted.item);
    final details = [
      entry.occurredOn == null
          ? l10n.dateNotRecorded
          : l10n.formatDate(entry.occurredOn!),
      context.amounts.format(entry.amountMinor),
    ];
    final timeLeft = _timeLeft(l10n, deleted.expiresAt, now);

    return ListTile(
      key: ValueKey('deleted-${entry.id}'),
      title: EntryTitleLine(
        category == null ? title : '$title · $category',
        settlement: entry.settlement,
      ),
      subtitle: Text('${details.join(' · ')}\n$timeLeft'),
      isThreeLine: true,
      trailing: TextButton(
        onPressed: ledger.saving
            ? null
            : () => restoreRemovedEntry(context, ledger, entry.id),
        child: Text(l10n.restore),
      ),
    );
  }
}
