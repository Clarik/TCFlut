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
