import 'package:material_ui/material_ui.dart';

import '../../view_models/settings_view_model.dart';
import '../../view_models/sync_view_model.dart';
import '../google_sheet_view.dart';
import 'l10n.dart';
import 'panel_dialog.dart';

/// A cloud in the top bar: is the copy in the Google Sheet up to date? Opens
/// the Google Sheet popup. Hidden while no link is saved.
class SyncButton extends StatelessWidget {
  const SyncButton({super.key, required this.sync, required this.settings});

  final SyncViewModel sync;
  final SettingsViewModel settings;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: sync,
    builder: (context, _) {
      final status = sync.status;
      if (status == SyncStatus.off) return const SizedBox.shrink();
      return IconButton(
        key: const Key('sync-status'),
        tooltip: context.l10n.syncStatus(sync),
        icon: Icon(
          syncIcon(status),
          color: syncNeedsUser(status)
              ? Theme.of(context).colorScheme.error
              : null,
        ),
        onPressed: () =>
            showPanel(context, GoogleSheetView(settings: settings, sync: sync)),
      );
    },
  );
}

IconData syncIcon(SyncStatus status) => switch (status) {
  SyncStatus.off => Icons.link_off,
  SyncStatus.needsConnect => Icons.cloud_off_outlined,
  SyncStatus.running || SyncStatus.waiting => Icons.cloud_upload_outlined,
  SyncStatus.conflict || SyncStatus.failed => Icons.cloud_off_outlined,
  SyncStatus.done => Icons.cloud_done_outlined,
};

/// Something is wrong, so the icon and the text are red.
bool syncNeedsUser(SyncStatus status) =>
    status == SyncStatus.conflict || status == SyncStatus.failed;
