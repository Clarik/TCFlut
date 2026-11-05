import 'package:material_ui/material_ui.dart';

import '../repositories/local/local_test_tools.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/settings_view_model.dart';
import 'widgets/l10n.dart';
import 'widgets/settings_button.dart';

class SignInView extends StatefulWidget {
  const SignInView({
    super.key,
    required this.viewModel,
    required this.settings,
    this.localTools,
  });

  final AuthViewModel viewModel;
  final SettingsViewModel settings;

  /// Set in local mode: shows the test logins.
  final LocalTestTools? localTools;

  @override
  State<SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<SignInView> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _showPassword = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _submit() => widget.viewModel.signIn(_email.text, _password.text);

  String _roleLabel(AppLocalizations l10n, String? role) => switch (role) {
    'owner' => l10n.roleOwner,
    'member' => l10n.roleMember,
    _ => l10n.roleNoAccess,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final tools = widget.localTools;
    return Scaffold(
      appBar: AppBar(actions: [SettingsButton(settings: widget.settings)]),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: AutofillGroup(
                  child: ListenableBuilder(
                    listenable: widget.viewModel,
                    builder: (context, _) {
                      final vm = widget.viewModel;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 48,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'MyExpenses',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.signInSubtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 24),
                          TextField(
                            key: const Key('email'),
                            controller: _email,
                            enabled: !vm.busy,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            textInputAction: TextInputAction.next,
                            // Enter moves on to the password.
                            onSubmitted: (_) => _passwordFocus.requestFocus(),
                            decoration: InputDecoration(
                              labelText: l10n.emailLabel,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            key: const Key('password'),
                            controller: _password,
                            focusNode: _passwordFocus,
                            enabled: !vm.busy,
                            obscureText: !_showPassword,
                            autofillHints: const [AutofillHints.password],
                            textInputAction: TextInputAction.done,
                            // Enter signs in.
                            onSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: l10n.passwordLabel,
                              border: const OutlineInputBorder(),
                              suffixIcon: IconButton(
                                key: const Key('show-password'),
                                tooltip: _showPassword
                                    ? l10n.hidePassword
                                    : l10n.showPassword,
                                icon: Icon(
                                  _showPassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                                onPressed: () => setState(
                                  () => _showPassword = !_showPassword,
                                ),
                              ),
                            ),
                          ),
                          if (vm.error != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              l10n.authProblem(vm.error!),
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ],
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: vm.busy ? null : _submit,
                            child: vm.busy
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(l10n.signInButton),
                          ),
                          if (tools != null) ...[
                            const SizedBox(height: 24),
                            const Divider(),
                            const SizedBox(height: 8),
                            Text(
                              l10n.testLoginsTitle,
                              style: theme.textTheme.labelLarge,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final login in tools.logins)
                                  ActionChip(
                                    label: Text(
                                      l10n.testLogin(
                                        _roleLabel(l10n, login.role),
                                        login.email,
                                      ),
                                    ),
                                    onPressed: vm.busy
                                        ? null
                                        : () {
                                            _email.text = login.email;
                                            _password.text = login.password;
                                          },
                                  ),
                              ],
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
