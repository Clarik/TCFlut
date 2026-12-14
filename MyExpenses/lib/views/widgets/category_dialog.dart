import 'package:material_ui/material_ui.dart';

import '../../models/category.dart';
import '../../repositories/ledger_repository.dart';
import '../../view_models/ledger_view_model.dart';
import 'l10n.dart';
import 'text_limit.dart';

/// Asks for a category name and adds it to the list. Returns the category
/// with the list's spelling, or null when the user cancelled.
Future<Category?> showNewCategoryDialog(
  BuildContext context,
  LedgerViewModel ledger,
) => showDialog<Category>(
  context: context,
  builder: (_) => _CategoryDialog(ledger: ledger),
);

/// Asks for a new name for [category]. Returns the renamed category, or
/// null when the user cancelled or kept the name.
Future<Category?> showRenameCategoryDialog(
  BuildContext context,
  LedgerViewModel ledger,
  Category category,
) => showDialog<Category>(
  context: context,
  builder: (_) => _CategoryDialog(ledger: ledger, original: category),
);

/// Adds a category, or renames [original] when it is set.
class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({required this.ledger, this.original});

  final LedgerViewModel ledger;
  final Category? original;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final _name = TextEditingController(text: widget.original?.name ?? '');

  /// Only errors from this dialog are shown here.
  LedgerProblem? _error;

  /// Another category already has the typed name.
  String? _taken;

  /// Add or Save was pressed with no name.
  bool _empty = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _empty = true);
      return;
    }
    final original = widget.original;
    if (original == null) {
      final added = await widget.ledger.addCategory(name);
      return _close(added);
    }
    if (name == original.name) return Navigator.of(context).pop();
    // Said here, before asking the server, so the message can be clear.
    // The server checks it too.
    final key = categoryKey(name);
    final other = widget.ledger.categories
        ?.where((c) => c.key == key && c.key != original.key)
        .firstOrNull;
    if (other != null) {
      setState(() {
        _taken = other.name;
        _error = null;
      });
      return;
    }
    final renamed = await widget.ledger.renameCategory(original.name, name);
    return _close(renamed);
  }

  void _close(Category? saved) {
    if (!mounted) return;
    if (saved != null) {
      Navigator.of(context).pop(saved);
    } else {
      setState(() {
        _error = widget.ledger.categoryError;
        _taken = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final renaming = widget.original != null;
    final errorStyle = TextStyle(color: Theme.of(context).colorScheme.error);
    return ListenableBuilder(
      listenable: widget.ledger,
      builder: (context, _) {
        final busy = widget.ledger.changingCategories;
        return AlertDialog(
          title: Text(renaming ? l10n.renameCategory : l10n.newCategory),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('category-name'),
                controller: _name,
                enabled: !busy,
                autofocus: true,
                maxLength: maxCategoryLength,
                inputFormatters: const [Utf16LengthLimit(maxCategoryLength)],
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.categoryNameLabel,
                  helperText: renaming
                      ? l10n.renameCategoryHint
                      : l10n.newCategoryHint,
                  helperMaxLines: 3,
                  errorText: _empty ? l10n.nameRequired : null,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) {
                  if (_taken != null || _empty) {
                    setState(() {
                      _taken = null;
                      _empty = false;
                    });
                  }
                },
                onSubmitted: (_) => _save(),
              ),
              if (_taken != null) ...[
                const SizedBox(height: 8),
                Text(l10n.categoryNameTaken(_taken!), style: errorStyle),
              ] else if (_error != null) ...[
                const SizedBox(height: 8),
                Text(l10n.ledgerProblem(_error!), style: errorStyle),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: Key(renaming ? 'save-category' : 'add-category'),
              onPressed: busy ? null : _save,
              child: Text(
                busy
                    ? l10n.saving
                    : renaming
                    ? l10n.save
                    : l10n.add,
              ),
            ),
          ],
        );
      },
    );
  }
}
