import 'package:material_ui/material_ui.dart';

import 'l10n.dart';

/// The main screen of a new, empty app: what the app is for, the three
/// steps of using it, and the first step as a button.
class WelcomeCard extends StatelessWidget {
  const WelcomeCard({super.key, required this.onAddPerson});

  final VoidCallback onAddPerson;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      key: const Key('welcome'),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Lined up with the text below it.
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Icon(
                Icons.account_balance_wallet_outlined,
                size: 40,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(l10n.welcomeTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              l10n.welcomeBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            for (final (i, step) in [
              l10n.welcomeStep1,
              l10n.welcomeStep2,
              l10n.welcomeStep3,
            ].indexed) ...[
              _Step(number: i + 1, text: step),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 8),
            FilledButton.icon(
              // Same key as the people card's line: it is the same action.
              key: const Key('add-person'),
              onPressed: onAddPerson,
              icon: const Icon(Icons.person_add_alt),
              label: Text(l10n.welcomeAction),
            ),
          ],
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 12,
          backgroundColor: colors.primary.withValues(alpha: 0.10),
          foregroundColor: colors.primary,
          child: Text(
            '$number',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(text),
          ),
        ),
      ],
    );
  }
}
