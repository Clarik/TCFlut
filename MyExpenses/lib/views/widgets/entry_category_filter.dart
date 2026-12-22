import 'package:material_ui/material_ui.dart';

import '../../models/category.dart';
import '../../repositories/ledger_repository.dart';
import 'category_icon.dart';
import 'l10n.dart';
import 'note_box.dart';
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
      // From the start of the names: 24 padding, the 32 icon, a 16 gap.
      indent: 72,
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
            secondary: CategoryBadge(choice.group, choice.name),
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

/// Above the entries once categories are chosen: one bubble per chosen
/// category. A tap turns it off or on; it stays in its place either way.
/// With all of them off, a note says that no filter is on.
/// The button after the last one takes them all away.
class CategoryBubbles extends StatelessWidget {
  const CategoryBubbles({
    super.key,
    required this.chosen,
    required this.active,
    required this.onToggle,
    required this.onClear,
  });

  /// In the order they show.
  final List<CategoryFilter> chosen;

  /// The ones that are on.
  final Set<CategoryFilter> active;
  final ValueChanged<CategoryFilter> onToggle;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final c in chosen) _bubble(context, c, active.contains(c)),
              TextButton(
                key: const Key('entry-filter-clear'),
                onPressed: onClear,
                child: Text(l10n.filterClearAll),
              ),
            ],
          ),
          if (active.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              // Read aloud when it comes up.
              child: Semantics(
                liveRegion: true,
                child: NoteBox(
                  key: const Key('no-filter-note'),
                  icon: Icons.info_outline,
                  text: l10n.noFilterOn,
                  background: colors.secondaryContainer,
                  foreground: colors.onSecondaryContainer,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Drawn like the date choices in the entry form: no fill when off; a
  /// light tint of the main color, with text and border in it, when on.
  Widget _bubble(BuildContext context, CategoryFilter c, bool on) {
    final colors = Theme.of(context).colorScheme;
    final tone = on ? colors.primary : colors.onSurfaceVariant;
    return FilterChip(
      key: ValueKey('bubble-${c.group.name}-${c.name ?? ''}'),
      shape: const StadiumBorder(),
      // A full touch target on every device.
      materialTapTargetSize: MaterialTapTargetSize.padded,
      avatar: CategorySign(c.group, c.name, size: 18, color: tone),
      label: Text(context.l10n.categoryGroupName(c.group, c.name)),
      labelStyle: TextStyle(color: tone),
      color: WidgetStatePropertyAll(
        on ? colors.primary.withValues(alpha: 0.14) : Colors.transparent,
      ),
      side: BorderSide(color: on ? colors.primary : colors.outlineVariant),
      selected: on,
      // The icon keeps its place; the color says on or off.
      showCheckmark: false,
      onSelected: (_) => onToggle(c),
    );
  }
}
