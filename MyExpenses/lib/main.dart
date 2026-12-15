import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'app_config.dart';
import 'repositories/auth_repository.dart';
import 'repositories/ledger_repository.dart';
import 'repositories/local/local_auth_repository.dart';
import 'repositories/local/local_ledger_repository.dart';
import 'repositories/local/local_store.dart';
import 'repositories/local/local_test_tools.dart';
import 'repositories/settings_store.dart';
import 'view_models/auth_view_model.dart';
import 'view_models/ledger_view_model.dart';
import 'view_models/settings_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final AuthRepository authRepository;
  final LedgerRepository ledgerRepository;
  LocalTestTools? localTools;

  switch (AppConfig.mode) {
    case AppMode.local:
      final store = await LocalStore.open();
      final localAuth = LocalAuthRepository(store);
      final localLedger = LocalLedgerRepository(
        store: store,
        currentUserId: () => localAuth.activeUserId,
      );
      authRepository = localAuth;
      ledgerRepository = localLedger;
      localTools = LocalTestTools(store: store, ledger: localLedger);
    case AppMode.remote:
      // Later: SupabaseAuthRepository and ApiLedgerRepository from remote/.
      runApp(const _RemoteNotReady());
      return;
  }

  final auth = AuthViewModel(authRepository);
  final ledger = LedgerViewModel(
    ledgerRepository,
    onSessionExpired: () => auth.signOut(expired: true),
  );
  final settings = SettingsViewModel(await SettingsStore.open());
  runApp(
    MyExpensesApp(
      auth: auth,
      ledger: ledger,
      settings: settings,
      localTools: localTools,
    ),
  );
  await auth.restoreSession();
}

class _RemoteNotReady extends StatelessWidget {
  const _RemoteNotReady();

  @override
  Widget build(BuildContext context) => const MaterialApp(
    home: Scaffold(
      body: Center(
        child: Text('Remote mode is not built yet. Run with MODE=local.'),
      ),
    ),
  );
}
