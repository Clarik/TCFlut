import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../view_models/ledger_view_model.dart';
import 'widgets/category_dialog.dart';
import 'widgets/category_icon.dart';
import 'widgets/entry_actions.dart';
import 'widgets/l10n.dart';
import 'widgets/panel_dialog.dart';

/// The one category list, most recently used first. Add, rename, and
/// delete here.
class CategoriesView extends StatefulWidget {
  const CategoriesView({super.key, required this.ledger});

  final LedgerViewModel ledger;

  @override
  State<CategoriesView> createState() => _CategoriesViewState();
}

class _CategoriesViewState extends State<CategoriesView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.ledger.loadCategories(),
    );
  }

  Future<void> _rename(Category category) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final renamed = await showRenameCategoryDialog(
      context,
      widget.ledger,
      category,
    );
    if (renamed == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(l10n.categoryRenamed)));
  }

  Future<void> _delete(Category category) async {
    final l10n = context.l10n;
    final confirmed = await confirmDialog(
      context,
      title: l10n.deleteCategoryTitle(category.name),
      body: l10n.deleteCategoryBody,
      cancel: l10n.cancel,
      confirm: l10n.deleteCategoryConfirm,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final deleted = await widget.ledger.deleteCategory(category.name);
    final error = widget.ledger.categoryError;
    messenger.hideCurrentSnackBar();
    if (deleted) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.categoryDeleted)));
    } else if (error != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.ledgerProblem(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: ledger,
      builder: (context, _) {
        final categories = ledger.categories;
        final error = ledger.categoryError;
        final busy = ledger.changingCategories;
        return PanelDialog(
          title: l10n.categoriesTitle,
          action: FilledButton.tonalIcon(
            key: const Key('new-category'),
            onPressed: busy
                ? null
                : () => showNewCategoryDialog(context, ledger),
            icon: const Icon(Icons.add),
            label: Text(l10n.newCategory),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(l10n.categoriesHint, style: _hint(context)),
                  ),
                  if (error != null && categories == null)
                    ListTile(
                      title: Text(
                        l10n.ledgerProblem(error),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      trailing: TextButton(
                        onPressed: ledger.loadCategories,
                        child: Text(l10n.tryAgain),
                      ),
                    ),
                  if (categories == null && error == null)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (categories != null && categories.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(l10n.noCategories),
                    ),
                  for (final c in categories ?? const <Category>[])
                    ListTile(
                      key: ValueKey('category-${c.name}'),
                      leading: CategoryBadge(CategoryGroup.named, c.name),
                      title: Text(c.name),
                      onTap: busy ? null : () => _rename(c),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            key: ValueKey('rename-category-${c.name}'),
                            tooltip: l10n.renameCategoryTooltip,
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: busy ? null : () => _rename(c),
                          ),
                          IconButton(
                            key: ValueKey('delete-category-${c.name}'),
                            tooltip: l10n.deleteCategoryTooltip,
                            icon: const Icon(Icons.delete_outline),
                            onPressed: busy ? null : () => _delete(c),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

TextStyle? _hint(BuildContext context) {
  final theme = Theme.of(context);
  return theme.textTheme.bodyMedium?.copyWith(
    color: theme.colorScheme.onSurfaceVariant,
  );
}
