import 'package:material_ui/material_ui.dart';

import 'repositories/local/local_test_tools.dart';
import 'view_models/auth_view_model.dart';
import 'view_models/ledger_view_model.dart';
import 'views/access_denied_view.dart';
import 'views/dashboard_view.dart';
import 'views/sign_in_view.dart';

/// Shows sign-in, access denied, or the dashboard. Loads the accounts after
/// sign-in and clears every record on sign-out.
class MyExpensesApp extends StatefulWidget {
  const MyExpensesApp({
    super.key,
    required this.auth,
    required this.ledger,
    this.localTools,
  });

  final AuthViewModel auth;
  final LedgerViewModel ledger;
  final LocalTestTools? localTools;

  @override
  State<MyExpensesApp> createState() => _MyExpensesAppState();
}

class _MyExpensesAppState extends State<MyExpensesApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  AuthStatus? _lastStatus;

  @override
  void initState() {
    super.initState();
    widget.auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  @override
  void dispose() {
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
    const seed = Color(0xFF2E7D6B);
    return MaterialApp(
      title: 'MyExpenses',
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: seed),
      darkTheme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.dark),
      home: ListenableBuilder(
        listenable: widget.auth,
        builder: (context, _) => switch (widget.auth.status) {
          AuthStatus.checking => const _Loading(),
          AuthStatus.signedOut => SignInView(
            viewModel: widget.auth,
            localTools: widget.localTools,
          ),
          AuthStatus.signedIn => ListenableBuilder(
            listenable: widget.ledger,
            builder: (context, _) => _signedInHome(),
          ),
        },
      ),
    );
  }

  Widget _signedInHome() {
    final ledger = widget.ledger;
    if (ledger.accessDenied) return AccessDeniedView(auth: widget.auth);
    if (ledger.accountList != null) {
      return DashboardView(
        auth: widget.auth,
        ledger: ledger,
        localTools: widget.localTools,
      );
    }
    if (ledger.accountsError != null) {
      return _LoadFailed(
        message: ledger.accountsError!,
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
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: const Text('Try again')),
              TextButton(onPressed: onSignOut, child: const Text('Sign out')),
            ],
          ),
        ),
      ),
    );
  }
}
