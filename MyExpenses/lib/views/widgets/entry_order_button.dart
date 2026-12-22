import 'package:material_ui/material_ui.dart';

import '../../view_models/settings_view_model.dart';
import 'l10n.dart';
import 'settings_scope.dart';

/// The name of an entry order, such as "Newest date first".
String entryOrderLabel(AppLocalizations l10n, EntryOrder order) =>
    switch (order) {
      EntryOrder.newestDate => l10n.sortNewestDate,
      EntryOrder.oldestDate => l10n.sortOldestDate,
    };

/// The sort button next to an entry list. The order is saved on the
/// device and used by every entry list. The last line of its menu opens the
/// category choice, which belongs to the open screen only.
class EntryOrderButton extends StatelessWidget {
  const EntryOrderButton({
    super.key,
    required this.filtered,
    required this.onChooseCategories,
  });

  /// Whether only some categories show now.
  final bool filtered;
  final VoidCallback onChooseCategories;

  /// The menu value of "Choose categories…".
  static const _categories = 'categories';

  @override
  Widget build(BuildContext context) {
    final scope = SettingsScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final current = scope.entryOrder;
    return PopupMenuButton<Object>(
      key: const Key('sort'),
      tooltip: l10n.sortTooltip,
      icon: const Icon(Icons.sort),
      initialValue: current,
      onSelected: (value) => value is EntryOrder
          ? scope.settings.setEntryOrder(value)
          : onChooseCategories(),
      itemBuilder: (context) => [
        for (final order in EntryOrder.values)
          CheckedPopupMenuItem(
            key: Key('sort-${order.name}'),
            value: order,
            checked: order == current,
            child: Text(entryOrderLabel(l10n, order)),
          ),
        const PopupMenuDivider(),
        CheckedPopupMenuItem(
          key: const Key('sort-categories'),
          value: _categories,
          checked: filtered,
          child: Text(l10n.chooseCategories),
        ),
      ],
    );
  }
}
