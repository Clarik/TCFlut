import 'package:material_ui/material_ui.dart';

import 'app_themes.dart';
import 'repositories/local/local_test_tools.dart';
import 'view_models/auth_view_model.dart';
import 'view_models/ledger_view_model.dart';
import 'view_models/settings_view_model.dart';
import 'view_models/sync_view_model.dart';
import 'views/access_denied_view.dart';
import 'views/dashboard_view.dart';
import 'views/sign_in_view.dart';
import 'views/widgets/l10n.dart';
import 'views/widgets/settings_scope.dart';

/// Shows sign-in, access denied, or the dashboard. Loads the accounts after
/// sign-in and clears every record on sign-out. Shows the language, the
/// theme, and the other choices from [settings].
class MyExpensesApp extends StatefulWidget {
  const MyExpensesApp({
    super.key,
    required this.auth,
    required this.ledger,
    required this.settings,
    required this.sync,
    this.localTools,
  });

  final AuthViewModel auth;
  final LedgerViewModel ledger;
  final SettingsViewModel settings;
  final SyncViewModel sync;
  final LocalTestTools? localTools;

  @override
  State<MyExpensesApp> createState() => _MyExpensesAppState();
}

class _MyExpensesAppState extends State<MyExpensesApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  AuthStatus? _lastStatus;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Changes that could not be sent before are tried again.
    _lifecycle = AppLifecycleListener(onResume: widget.sync.resume);
    widget.auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    widget.auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    final status = widget.auth.status;
    if (status == _lastStatus) return;
    _lastStatus = status;
    switch (status) {
      case AuthStatus.signedIn:
        widget.ledger.loadAccounts();
      case AuthStatus.signedOut:
        widget.ledger.clear();
        _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      case AuthStatus.checking:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final themes = themesFor(widget.settings.theme);
        return MaterialApp(
          title: 'MyExpenses',
          navigatorKey: _navigatorKey,
          debugShowCheckedModeBanner: false,
          theme: themes.theme,
          darkTheme: themes.darkTheme,
          themeMode: themes.mode,
          // Null follows the device. Other device languages get English.
          locale: switch (widget.settings.language) {
            null => null,
            final language => Locale(language.code),
          },
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (context, child) => SettingsScope(
            settings: widget.settings,
            child: AmountSettings(
              showCents: widget.settings.showCents,
              child: child!,
            ),
          ),
          home: ListenableBuilder(
            listenable: widget.auth,
            builder: (context, _) => switch (widget.auth.status) {
              AuthStatus.checking => const _Loading(),
              AuthStatus.signedOut => SignInView(
                viewModel: widget.auth,
                settings: widget.settings,
                localTools: widget.localTools,
              ),
              AuthStatus.signedIn => ListenableBuilder(
                listenable: widget.ledger,
                builder: (context, _) => _signedInHome(context),
              ),
            },
          ),
        );
      },
    );
  }

  Widget _signedInHome(BuildContext context) {
    final ledger = widget.ledger;
    if (ledger.accessDenied) {
      return AccessDeniedView(auth: widget.auth, settings: widget.settings);
    }
    if (ledger.accountList != null) {
      return DashboardView(
        auth: widget.auth,
        ledger: ledger,
        settings: widget.settings,
        sync: widget.sync,
        localTools: widget.localTools,
      );
    }
    if (ledger.accountsError != null) {
      return _LoadFailed(
        message: context.l10n.ledgerProblem(ledger.accountsError!),
        onRetry: ledger.loadAccounts,
        onSignOut: widget.auth.signOut,
      );
    }
    return const _Loading();
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({
    required this.message,
    required this.onRetry,
    required this.onSignOut,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: Text(l10n.tryAgain)),
              TextButton(onPressed: onSignOut, child: Text(l10n.signOut)),
            ],
          ),
        ),
      ),
    );
  }
}
