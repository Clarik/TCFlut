import 'package:material_ui/material_ui.dart';

import '../view_models/settings_view_model.dart';
import '../view_models/sync_view_model.dart';
import 'widgets/entry_actions.dart' show confirmDialog;
import 'widgets/l10n.dart';
import 'widgets/panel_dialog.dart';
import 'widgets/sync_button.dart';

/// The Google Sheet link (an Apps Script web app), how the copy is doing,
/// and the sync buttons.
class GoogleSheetView extends StatefulWidget {
  const GoogleSheetView({
    super.key,
    required this.settings,
    required this.sync,
  });

  final SettingsViewModel settings;
  final SyncViewModel sync;

  @override
  State<GoogleSheetView> createState() => _GoogleSheetViewState();
}

class _GoogleSheetViewState extends State<GoogleSheetView> {
  final _formKey = GlobalKey<FormState>();
  late final _link = TextEditingController(
    text: widget.settings.sheetLink?.link ?? '',
  );
  late final _key = TextEditingController(
    text: widget.settings.sheetLink?.key ?? '',
  );
  bool _showKey = false;

  @override
  void dispose() {
    _link.dispose();
    _key.dispose();
    super.dispose();
  }

  void _say(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  SyncViewModel get _sync => widget.sync;

  String _countsText(({int people, int entries}) counts) =>
      context.l10n.syncCounts(counts.people, counts.entries);

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final saved = await _sync.saveLink(_link.text, _key.text);
    if (saved && mounted) await _connect();
  }

  Future<void> _remove() async {
    await _sync.removeLink();
    if (!mounted) return;
    _link.clear();
    _key.clear();
    _say(context.l10n.googleSheetRemoved);
  }

  Future<void> _syncNow() async {
    final status = _sync.status;
    if (status == SyncStatus.conflict ||
        status == SyncStatus.needsConnect ||
        !_sync.connected) {
      return _connect();
    }
    final done = await _sync.syncNow();
    if (!mounted) return;
    if (done) {
      _say(context.l10n.syncDone);
    } else if (_sync.status == SyncStatus.conflict) {
      await _connect();
    }
  }

  /// Looks at the Sheet, and asks which data to keep when it is not clear.
  /// A failure shows in the status line.
  Future<void> _connect() async {
    final result = await _sync.connect();
    if (!mounted) return;
    switch (result) {
      case ConnectFailed():
        return;
      case Connected():
        _say(context.l10n.syncDone);
      case NeedsChoice(:final sheet) when sheet.isEmpty:
        final l10n = context.l10n;
        final copy = await confirmDialog(
          context,
          title: l10n.syncCopyTitle,
          body: l10n.syncCopyBody(_countsText(_sync.deviceCounts)),
          cancel: l10n.syncChooseLater,
          confirm: l10n.syncCopyConfirm,
        );
        if (copy && mounted) await _replaceSheet(sheet);
      case NeedsChoice(:final sheet):
        await _choose(sheet);
    }
  }

  Future<void> _choose(SheetInfo sheet) async {
    final l10n = context.l10n;
    final sheetText = _countsText((
      people: sheet.people,
      entries: sheet.entries,
    ));
    final deviceText = _countsText(_sync.deviceCounts);
    final load = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.syncChooseTitle),
        content: Text(l10n.syncChooseBody(sheetText, deviceText)),
        actions: [
          TextButton(
            key: const Key('sync-later'),
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.syncChooseLater),
          ),
          TextButton(
            key: const Key('sync-replace'),
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.syncChooseReplace),
          ),
          FilledButton(
            key: const Key('sync-load'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.syncChooseLoad),
          ),
        ],
      ),
    );
    if (load == null || !mounted) return;
    if (load) return _load();
    final replace = await confirmDialog(
      context,
      title: l10n.syncReplaceTitle,
      body: l10n.syncReplaceBody(sheetText, deviceText),
      cancel: l10n.cancel,
      confirm: l10n.syncChooseReplace,
      destructive: true,
    );
    if (replace && mounted) await _replaceSheet(sheet);
  }

  Future<void> _replaceSheet(SheetInfo sheet) async {
    final done = await _sync.replaceSheet(sheet);
    if (done && mounted) _say(context.l10n.syncDone);
  }

  Future<void> _restore() async {
    final l10n = context.l10n;
    final yes = await confirmDialog(
      context,
      title: l10n.syncRestoreTitle,
      body: l10n.syncRestoreBody(_countsText(_sync.deviceCounts)),
      cancel: l10n.cancel,
      confirm: l10n.syncRestoreConfirm,
      destructive: true,
    );
    if (yes && mounted) await _load();
  }

  Future<void> _load() async {
    final done = await _sync.loadSheet();
    if (!done || !mounted) return;
    _say(context.l10n.syncRestored(_countsText(_sync.deviceCounts)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: _sync,
      builder: (context, _) {
        final status = _sync.status;
        final saved = status != SyncStatus.off;
        final busy = status == SyncStatus.running;
        final wrong = syncNeedsUser(status);
        return PanelDialog(
          title: l10n.googleSheetTitle,
          children: [
            Form(
              key: _formKey,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.googleSheetIntro,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          syncIcon(status),
                          color: wrong
                              ? theme.colorScheme.error
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.syncStatus(_sync),
                            key: const Key('sheet-status'),
                            style: wrong
                                ? TextStyle(color: theme.colorScheme.error)
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('sheet-link'),
                      controller: _link,
                      keyboardType: TextInputType.url,
                      decoration: InputDecoration(
                        labelText: l10n.googleSheetLinkLabel,
                        helperText: l10n.googleSheetLinkHint,
                        helperMaxLines: 2,
                        errorMaxLines: 3,
                      ),
                      validator: (text) => isSheetLink(text ?? '')
                          ? null
                          : l10n.googleSheetLinkInvalid,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('sheet-key'),
                      controller: _key,
                      obscureText: !_showKey,
                      decoration: InputDecoration(
                        labelText: l10n.googleSheetKeyLabel,
                        suffixIcon: IconButton(
                          tooltip: _showKey
                              ? l10n.hideSecretKey
                              : l10n.showSecretKey,
                          icon: Icon(
                            _showKey
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () => setState(() => _showKey = !_showKey),
                        ),
                      ),
                      validator: (text) => (text ?? '').trim().isEmpty
                          ? l10n.googleSheetKeyRequired
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          key: const Key('sheet-save'),
                          onPressed: busy ? null : _save,
                          child: Text(l10n.googleSheetSaveLink),
                        ),
                        if (saved)
                          TextButton(
                            key: const Key('sheet-remove'),
                            onPressed: busy ? null : _remove,
                            child: Text(l10n.googleSheetRemove),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          key: const Key('sheet-sync'),
                          onPressed: saved && !busy ? _syncNow : null,
                          icon: const Icon(Icons.sync),
                          label: Text(l10n.googleSheetSyncNow),
                        ),
                        OutlinedButton.icon(
                          key: const Key('sheet-restore'),
                          onPressed: saved && !busy ? _restore : null,
                          icon: const Icon(Icons.cloud_download_outlined),
                          label: Text(l10n.googleSheetRestore),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
