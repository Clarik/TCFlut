import 'package:material_ui/material_ui.dart';

import '../repositories/ledger_repository.dart';
import '../view_models/ledger_view_model.dart';
import 'widgets/entry_actions.dart';
import 'widgets/entry_labels.dart';
import 'widgets/l10n.dart';
import 'widgets/section_header.dart';

void openRecentlyDeleted(BuildContext context, LedgerViewModel ledger) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => RecentlyDeletedView(ledger: ledger),
    ),
  );
}

/// Entries the owner removed in the last 24 hours, with Restore.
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
                      else if (deleted != null && deleted.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(l10n.noDeletedEntries),
                        ),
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
    final title = entryTitle(
      l10n,
      entry.kind,
      ownerView: true,
      ownerName: ledger.ownerName,
    );
    final account = ledger.accountFor(entry.accountId);
    final details = [
      if (account != null) l10n.accountName(account),
      entry.occurredOn == null
          ? l10n.dateNotRecorded
          : l10n.formatDate(entry.occurredOn!),
      context.amounts.format(entry.amountMinor),
      if (deleted.item.voided) l10n.entryVoided,
    ];
    final left = deleted.expiresAt.difference(now);
    final timeLeft = left < const Duration(hours: 1)
        ? l10n.deletedUnderAnHour
        : l10n.deletedHoursLeft((left.inMinutes / 60).ceil());

    return ListTile(
      key: ValueKey('deleted-${entry.id}'),
      title: Text(
        entry.category == null ? title : '$title · ${entry.category}',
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
