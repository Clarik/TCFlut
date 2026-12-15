import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../models/entry_kind.dart';

/// "You sent Mom" or "Mom sent you", for lists.
String entryTitle(AppLocalizations l10n, EntryKind kind, String name) =>
    switch (kind) {
      EntryKind.sent => l10n.entrySentTitle(name),
      EntryKind.received => l10n.entryReceivedTitle(name),
    };

/// "I sent Mom" or "Mom sent me", for the buttons and the form.
String kindChoice(AppLocalizations l10n, EntryKind kind, String name) =>
    switch (kind) {
      EntryKind.sent => l10n.kindSentChoice(name),
      EntryKind.received => l10n.kindReceivedChoice(name),
    };

/// How the entry changes the balance, shown on the entry form.
String entryEffect(AppLocalizations l10n, EntryKind kind, String name) =>
    switch (kind) {
      EntryKind.sent => l10n.effectSent(name),
      EntryKind.received => l10n.effectReceived(name),
    };

IconData kindIcon(EntryKind kind) => switch (kind) {
  EntryKind.sent => Icons.call_made,
  EntryKind.received => Icons.call_received,
};

/// The small "Settled" mark on an entry recorded with Settle.
class SettledTag extends StatelessWidget {
  const SettledTag({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Tooltip(
      message: l10n.settledTagTooltip,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 2, 8, 2),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: const BorderRadius.all(Radius.circular(6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.handshake_outlined,
              size: 14,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(
              l10n.settledTag,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// An entry's title line, with the "Settled" mark when it has one.
class EntryTitleLine extends StatelessWidget {
  const EntryTitleLine(this.text, {super.key, required this.settlement});

  final String text;
  final bool settlement;

  @override
  Widget build(BuildContext context) {
    if (!settlement) return Text(text);
    return Row(
      children: [
        Flexible(child: Text(text)),
        const SizedBox(width: 8),
        const SettledTag(key: Key('settled-tag')),
      ],
    );
  }
}
