import 'package:http/http.dart' as http;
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
import 'repositories/sync/sheet_client.dart';
import 'repositories/sync/sheet_sync_service.dart';
import 'repositories/sync/synced_ledger_repository.dart';
import 'view_models/auth_view_model.dart';
import 'view_models/ledger_view_model.dart';
import 'view_models/settings_view_model.dart';
import 'view_models/sync_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final AuthRepository authRepository;
  final LedgerRepository ledgerRepository;
  final SheetSyncService syncService;
  LocalTestTools? localTools;
  final settings = SettingsViewModel(await SettingsStore.open());

  switch (AppConfig.mode) {
    case AppMode.local:
      final store = await LocalStore.open();
      final localAuth = LocalAuthRepository(store);
      final localLedger = LocalLedgerRepository(
        store: store,
        currentUserId: () => localAuth.activeUserId,
      );
      final network = http.Client();
      syncService = SheetSyncService(
        store: store,
        client: () => switch (settings.sheetLink) {
          null => null,
          (:final link, :final key) => SheetClient(
            link: link,
            key: key,
            http: network,
          ),
        },
      );
      authRepository = localAuth;
      ledgerRepository = SyncedLedgerRepository(
        localLedger,
        onChanged: syncService.changed,
      );
      localTools = LocalTestTools(
        store: store,
        ledger: localLedger,
        onDataReplaced: syncService.refresh,
      );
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
  final sync = SyncViewModel(
    service: syncService,
    settings: settings,
    onDataLoaded: ledger.reloadAll,
  );
  runApp(
    MyExpensesApp(
      auth: auth,
      ledger: ledger,
      settings: settings,
      sync: sync,
      localTools: localTools,
    ),
  );
  await auth.restoreSession();
  // Changes from last time that were not sent yet.
  await sync.resume();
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
