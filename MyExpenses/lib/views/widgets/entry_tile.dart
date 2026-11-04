import 'package:material_ui/material_ui.dart';

import '../../models/entry_kind.dart';
import '../../repositories/ledger_repository.dart';
import 'entry_labels.dart';
import 'formatting.dart';

/// One entry in a history list.
class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.item,
    required this.ownerView,
    required this.ownerName,
    this.accountName,
    this.onVoid,
  });

  final HistoryItem item;
  final bool ownerView;
  final String ownerName;

  /// Shown when the list mixes accounts.
  final String? accountName;

  /// Shown as a menu action when set and the entry is not voided.
  final VoidCallback? onVoid;

  @override
  Widget build(BuildContext context) {
    final entry = item.entry;
    final theme = Theme.of(context);
    final title = entryTitle(
      entry.kind,
      ownerView: ownerView,
      ownerName: ownerName,
    );
    final details = [
      entry.occurredOn == null
          ? 'Date not recorded'
          : formatDate(entry.occurredOn!),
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
              Text(formatAmount(entry.amountMinor), style: amountStyle),
              if (item.voided)
                Text(
                  'Voided',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
            ],
          ),
          if (onVoid != null && !item.voided)
            PopupMenuButton<String>(
              tooltip: 'More',
              onSelected: (_) => onVoid!(),
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'void', child: Text('Void this entry')),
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
