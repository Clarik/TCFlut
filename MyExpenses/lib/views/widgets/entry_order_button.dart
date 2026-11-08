import 'package:material_ui/material_ui.dart';

import '../../view_models/settings_view_model.dart';
import 'l10n.dart';
import 'settings_scope.dart';

/// The name of an entry order, such as "Newest date first".
String entryOrderLabel(AppLocalizations l10n, EntryOrder order) =>
    switch (order) {
      EntryOrder.newestDate => l10n.sortNewestDate,
      EntryOrder.oldestDate => l10n.sortOldestDate,
      EntryOrder.recentlyAdded => l10n.sortRecentlyAdded,
    };

/// The sort button next to an entry list. The choice is saved on the
/// device and used by every entry list.
class EntryOrderButton extends StatelessWidget {
  const EntryOrderButton({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = SettingsScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final current = scope.entryOrder;
    return PopupMenuButton<EntryOrder>(
      key: const Key('sort'),
      tooltip: l10n.sortTooltip,
      icon: const Icon(Icons.sort),
      initialValue: current,
      onSelected: scope.settings.setEntryOrder,
      itemBuilder: (context) => [
        for (final order in EntryOrder.values)
          CheckedPopupMenuItem(
            key: Key('sort-${order.name}'),
            value: order,
            checked: order == current,
            child: Text(entryOrderLabel(l10n, order)),
          ),
      ],
    );
  }
}
