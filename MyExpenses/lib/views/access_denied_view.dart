import 'package:material_ui/material_ui.dart';

import '../view_models/auth_view_model.dart';

/// A valid login with no entry in the access list.
class AccessDeniedView extends StatelessWidget {
  const AccessDeniedView({super.key, required this.auth});

  final AuthViewModel auth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('MyExpenses')),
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
                Text('No access', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  'You are signed in as ${auth.user?.email ?? 'this user'}, '
                  'but this login has no access to any expense records. '
                  'Ask the owner to give you access.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton.tonalIcon(
                  onPressed: auth.signOut,
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
