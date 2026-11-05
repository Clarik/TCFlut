import 'package:material_ui/material_ui.dart';

import '../../models/entry_kind.dart';
import '../../repositories/ledger_repository.dart';
import 'entry_labels.dart';
import 'l10n.dart';

/// One entry in a history list.
class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.item,
    required this.ownerView,
    required this.ownerName,
    this.accountName,
    this.onFix,
    this.onVoid,
  });

  final HistoryItem item;
  final bool ownerView;
  final String ownerName;

  /// Shown when the list mixes accounts.
  final String? accountName;

  /// Menu actions, shown when set and the entry is not voided.
  final VoidCallback? onFix;
  final VoidCallback? onVoid;

  @override
  Widget build(BuildContext context) {
    final entry = item.entry;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final title = entryTitle(
      l10n,
      entry.kind,
      ownerView: ownerView,
      ownerName: ownerName,
    );
    final details = [
      entry.occurredOn == null
          ? l10n.dateNotRecorded
          : l10n.formatDate(entry.occurredOn!),
      if (accountName != null && accountName!.isNotEmpty) accountName!,
      if (entry.detail != null) entry.detail!,
    ];
    final amountStyle = theme.textTheme.titleSmall?.copyWith(
      decoration: item.voided ? TextDecoration.lineThrough : null,
      color: item.voided ? theme.colorScheme.onSurfaceVariant : null,
    );

    return ListTile(
      key: ValueKey('entry-${entry.id}'),
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.secondaryContainer,
        foregroundColor: theme.colorScheme.onSecondaryContainer,
        child: Icon(_iconFor(entry.kind), size: 20),
      ),
      title: Text(
        entry.category == null ? title : '$title · ${entry.category}',
        style: item.voided
            ? const TextStyle(decoration: TextDecoration.lineThrough)
            : null,
      ),
      subtitle: Text(details.join(' · ')),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(l10n.formatAmount(entry.amountMinor), style: amountStyle),
              if (item.voided)
                Text(
                  l10n.entryVoided,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
            ],
          ),
          if ((onFix != null || onVoid != null) && !item.voided)
            PopupMenuButton<VoidCallback>(
              tooltip: l10n.moreActions,
              onSelected: (action) => action(),
              itemBuilder: (context) => [
                if (onFix != null)
                  PopupMenuItem(value: onFix, child: Text(l10n.fixThisEntry)),
                if (onVoid != null)
                  PopupMenuItem(value: onVoid, child: Text(l10n.voidThisEntry)),
              ],
            ),
        ],
      ),
    );
  }

  static IconData _iconFor(EntryKind kind) {
    if (kind.isPurchase) return Icons.shopping_bag_outlined;
    return switch (kind) {
      EntryKind.openingBalance || EntryKind.legacyEntry => Icons.history,
      _ => Icons.swap_horiz,
    };
  }
}
