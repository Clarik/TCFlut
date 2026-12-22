import 'package:material_ui/material_ui.dart';

import '../../models/category.dart';
import '../../repositories/ledger_repository.dart';
import 'l10n.dart';
import 'panel_dialog.dart';

/// The categories to pick from: the ones in [totals], in their order, then
/// the [chosen] ones that have no entry in the period, so they can still be
/// unticked.
List<CategoryFilter> categoryChoices(
  Iterable<CategoryTotal> totals,
  Set<CategoryFilter> chosen,
) => {
  for (final total in totals)
    switch (total.group) {
      CategoryGroup.named => CategoryFilter.named(total.name!),
      CategoryGroup.none => const CategoryFilter.none(),
      CategoryGroup.deleted => const CategoryFilter.deleted(),
    },
  ...chosen,
}.toList();

/// The popup to tick one or more categories. Each tick changes the list
/// behind it at once, through [onChanged].
class CategoryFilterPanel extends StatefulWidget {
  const CategoryFilterPanel({
    super.key,
    required this.choices,
    required this.chosen,
    required this.onChanged,
  });

  final List<CategoryFilter> choices;

  /// The ticked ones when the popup opens.
  final Set<CategoryFilter> chosen;
  final ValueChanged<Set<CategoryFilter>> onChanged;

  @override
  State<CategoryFilterPanel> createState() => _CategoryFilterPanelState();
}

class _CategoryFilterPanelState extends State<CategoryFilterPanel> {
  late Set<CategoryFilter> _chosen = widget.chosen;

  void _choose(Set<CategoryFilter> chosen) {
    setState(() => _chosen = chosen);
    widget.onChanged(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rule = Divider(
      height: 1,
      indent: 24,
      endIndent: 24,
      color: Theme.of(context).colorScheme.outlineVariant,
    );
    return PanelDialog(
      title: l10n.chooseCategoriesTitle,
      action: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        children: [
          TextButton(
            key: const Key('categories-clear'),
            onPressed: _chosen.isEmpty ? null : () => _choose(const {}),
            child: Text(l10n.filterClearAll),
          ),
          FilledButton(
            key: const Key('categories-done'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.done),
          ),
        ],
      ),
      children: [
        for (final (i, choice) in widget.choices.indexed) ...[
          if (i > 0) rule,
          CheckboxListTile(
            key: ValueKey('choose-${choice.group.name}-${choice.name ?? ''}'),
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            title: Text(l10n.categoryGroupName(choice.group, choice.name)),
            value: _chosen.contains(choice),
            onChanged: (on) => _choose(
              on! ? {..._chosen, choice} : _chosen.difference({choice}),
            ),
          ),
        ],
      ],
    );
  }
}

/// Above the entries while a filter is on: which categories show, and a
/// button to show every entry again.
class CategoryFilterLine extends StatelessWidget {
  const CategoryFilterLine({
    super.key,
    required this.names,
    required this.onClear,
  });

  final List<String> names;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.onlyCategories(names.join(', ')),
              key: const Key('entry-filter'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            key: const Key('entry-filter-clear'),
            onPressed: onClear,
            child: Text(l10n.filterClearAll),
          ),
        ],
      ),
    );
  }
}
