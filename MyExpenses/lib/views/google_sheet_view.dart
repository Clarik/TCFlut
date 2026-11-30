import 'package:material_ui/material_ui.dart';

import '../view_models/settings_view_model.dart';
import 'widgets/l10n.dart';
import 'widgets/section_header.dart';

/// The Google Sheet link (an Apps Script web app) and the sync buttons.
///
/// Sync is not built yet: the link and key are only saved on this device,
/// and the buttons say that sync is not available.
class GoogleSheetView extends StatefulWidget {
  const GoogleSheetView({super.key, required this.settings});

  final SettingsViewModel settings;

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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final saved = await widget.settings.saveSheetLink(_link.text, _key.text);
    if (saved && mounted) _say(context.l10n.googleSheetSaved);
  }

  Future<void> _remove() async {
    await widget.settings.removeSheetLink();
    if (!mounted) return;
    _link.clear();
    _key.clear();
    _say(context.l10n.googleSheetRemoved);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final saved = widget.settings.sheetLink != null;
        return Scaffold(
          appBar: AppBar(title: Text(l10n.googleSheetTitle)),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                PageWidth(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l10n.googleSheetIntro),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Icon(
                            saved ? Icons.link : Icons.link_off,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              saved
                                  ? l10n.googleSheetStatusSaved
                                  : l10n.googleSheetStatusNone,
                              key: const Key('sheet-status'),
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
                          border: const OutlineInputBorder(),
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
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            tooltip: _showKey
                                ? l10n.hideSecretKey
                                : l10n.showSecretKey,
                            icon: Icon(
                              _showKey
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                            onPressed: () =>
                                setState(() => _showKey = !_showKey),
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
                            onPressed: _save,
                            child: Text(l10n.googleSheetSaveLink),
                          ),
                          if (saved)
                            TextButton(
                              key: const Key('sheet-remove'),
                              onPressed: _remove,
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
                            onPressed: () => _say(l10n.googleSheetNotReady),
                            icon: const Icon(Icons.sync),
                            label: Text(l10n.googleSheetSyncNow),
                          ),
                          OutlinedButton.icon(
                            key: const Key('sheet-restore'),
                            onPressed: () => _say(l10n.googleSheetNotReady),
                            icon: const Icon(Icons.cloud_download_outlined),
                            label: Text(l10n.googleSheetRestore),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
