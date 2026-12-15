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
    required this.personName,
    this.onEdit,
    this.onRemove,
  });

  final HistoryItem item;

  /// The name of the entry's person.
  final String personName;

  /// Menu actions, shown when set. A tap on the entry also edits it.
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

    // Money out (you sent) is red with "−", money in (they sent) is green
    // with "+", so the two read apart at a glance.
    final sent = entry.kind == EntryKind.sent;
    final tone = sent ? theme.colorScheme.error : moneyInColor(theme);
    final highlight = tone.withValues(alpha: 0.12);
    final amountStyle = theme.textTheme.titleSmall?.copyWith(color: tone);

    return ListTile(
      key: ValueKey('entry-${entry.id}'),
      // A tap opens the entry, as people expect of a row. On the person
      // screen, hold still starts a drag (the tap ends before that).
      onTap: onEdit,
      leading: CircleAvatar(
        backgroundColor: highlight,
        foregroundColor: tone,
        child: Icon(kindIcon(entry.kind), size: 20),
      ),
      title: EntryTitleLine(
        category == null ? title : '$title · $category',
        settlement: entry.settlement,
      ),
      subtitle: Text(details.join(' · ')),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The largest amounts shrink a little on a narrow phone, so the
          // title keeps its room.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.4,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
                key: ValueKey('amount-${entry.id}'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: highlight,
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Its own text, so the amount alone can still be found.
                    Text(sent ? '−' : '+', style: amountStyle),
                    Text(
                      context.amounts.format(entry.amountMinor),
                      style: amountStyle,
                    ),
                  ],
                ),
              ),
            ),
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

/// The green of money that came in. The red of money that went out is the
/// theme's error color.
Color moneyInColor(ThemeData theme) => theme.brightness == Brightness.dark
    ? const Color(0xFF4CC38A)
    : const Color(0xFF15803D);
