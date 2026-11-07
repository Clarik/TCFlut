import 'package:material_ui/material_ui.dart';

import '../../repositories/ledger_repository.dart';
import 'entry_labels.dart';
import 'l10n.dart';

/// One entry in a history list.
class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.item,
    required this.personName,
    this.onEdit,
    this.onRemove,
  });

  final HistoryItem item;

  /// The name of the entry's person.
  final String personName;

  /// Menu actions, shown when set.
  final VoidCallback? onEdit;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final entry = item.entry;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final title = entryTitle(l10n, entry.kind, personName);
    final category = l10n.categoryOf(item);
    final details = [
      entry.occurredOn == null
          ? l10n.dateNotRecorded
          : l10n.formatDate(entry.occurredOn!),
      if (entry.detail != null) entry.detail!,
    ];
    final actions = [
      if (onEdit != null) (onEdit!, l10n.editThisEntry),
      if (onRemove != null) (onRemove!, l10n.removeThisEntry),
    ];

    return ListTile(
      key: ValueKey('entry-${entry.id}'),
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.secondaryContainer,
        foregroundColor: theme.colorScheme.onSecondaryContainer,
        child: Icon(kindIcon(entry.kind), size: 20),
      ),
      title: Text(category == null ? title : '$title · $category'),
      subtitle: Text(details.join(' · ')),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.amounts.format(entry.amountMinor),
            style: theme.textTheme.titleSmall,
          ),
          if (actions.isNotEmpty)
            PopupMenuButton<VoidCallback>(
              tooltip: l10n.moreActions,
              onSelected: (action) => action(),
              itemBuilder: (context) => [
                for (final (action, label) in actions)
                  PopupMenuItem(value: action, child: Text(label)),
              ],
            ),
        ],
      ),
    );
  }
}
