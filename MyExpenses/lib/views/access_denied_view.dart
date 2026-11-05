import 'package:material_ui/material_ui.dart';

import '../view_models/auth_view_model.dart';
import '../view_models/settings_view_model.dart';
import 'widgets/l10n.dart';
import 'widgets/settings_button.dart';

/// A valid login with no entry in the access list.
class AccessDeniedView extends StatelessWidget {
  const AccessDeniedView({
    super.key,
    required this.auth,
    required this.settings,
  });

  final AuthViewModel auth;
  final SettingsViewModel settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: const Text('MyExpenses'),
        actions: [SettingsButton(settings: settings)],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 56,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(l10n.noAccessTitle, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  l10n.noAccessBody(auth.user?.email ?? ''),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton.tonalIcon(
                  onPressed: auth.signOut,
                  icon: const Icon(Icons.logout),
                  label: Text(l10n.signOut),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
