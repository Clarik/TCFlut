import 'package:material_ui/material_ui.dart';

import '../../models/category.dart';
import '../../view_models/ledger_view_model.dart';
import 'l10n.dart';

/// Asks for a category name and adds it to the list. Returns the category
/// with the list's spelling, or null when the user cancelled.
Future<Category?> showNewCategoryDialog(
  BuildContext context,
  LedgerViewModel ledger,
) => showDialog<Category>(
  context: context,
  builder: (_) => _NewCategoryDialog(ledger: ledger),
);

class _NewCategoryDialog extends StatefulWidget {
  const _NewCategoryDialog({required this.ledger});

  final LedgerViewModel ledger;

  @override
  State<_NewCategoryDialog> createState() => _NewCategoryDialogState();
}

class _NewCategoryDialogState extends State<_NewCategoryDialog> {
  final _name = TextEditingController();

  /// Only errors from this dialog are shown here.
  LedgerProblem? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_name.text.trim().isEmpty) return;
    final added = await widget.ledger.addCategory(_name.text);
    if (!mounted) return;
    if (added != null) {
      Navigator.of(context).pop(added);
    } else {
      setState(() => _error = widget.ledger.categoryError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: widget.ledger,
      builder: (context, _) {
        final busy = widget.ledger.changingCategories;
        return AlertDialog(
          title: Text(l10n.newCategory),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('category-name'),
                controller: _name,
                enabled: !busy,
                autofocus: true,
                maxLength: 50,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.categoryNameLabel,
                  helperText: l10n.newCategoryHint,
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (_) => _add(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.ledgerProblem(_error!),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              key: const Key('add-category'),
              onPressed: busy ? null : _add,
              child: Text(busy ? l10n.saving : l10n.add),
            ),
          ],
        );
      },
    );
  }
}
