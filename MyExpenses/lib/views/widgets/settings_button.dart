import 'package:material_ui/material_ui.dart';

import '../../view_models/ledger_view_model.dart';
import '../../view_models/settings_view_model.dart';
import '../categories_view.dart';
import '../google_sheet_view.dart';
import '../recently_deleted_view.dart';
import 'l10n.dart';
import 'panel_dialog.dart';

/// The gear at the top right. Opens the settings: the app language, the
/// theme, whether amounts show cents, and, when [ledger] is set, the
/// categories and recently deleted entries.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key, required this.settings, this.ledger});

  final SettingsViewModel settings;

  /// Set on screens of a signed-in owner.
  final LedgerViewModel? ledger;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('settings'),
      tooltip: context.l10n.settingsTitle,
      icon: const Icon(Icons.settings_outlined),
      onPressed: () => showDialog<void>(
        context: context,
        builder: (_) => _SettingsDialog(settings: settings, ledger: ledger),
      ),
    );
  }
}

String _themeName(AppLocalizations l10n, AppTheme theme) => switch (theme) {
  AppTheme.system => l10n.themeSystem,
  AppTheme.light => l10n.themeLight,
  AppTheme.dark => l10n.themeDark,
  AppTheme.ocean => l10n.themeOcean,
};

class _SettingsDialog extends StatelessWidget {
  const _SettingsDialog({required this.settings, this.ledger});

  final SettingsViewModel settings;
  final LedgerViewModel? ledger;

  /// Closes the settings, then opens [panel] as a popup in their place.
  void _open(BuildContext context, Widget panel) {
    final navigator = Navigator.of(context);
    navigator.pop();
    showPanel(navigator.context, panel);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ledger = this.ledger;
    // What the app shows now, also while it follows the device.
    final current =
        settings.language ??
        AppLanguage.fromCode(l10n.localeName) ??
        AppLanguage.english;
    final heading = Theme.of(context).textTheme.titleSmall;
    return AlertDialog(
      title: Text(l10n.settingsTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.settingsLanguage, style: heading),
            const SizedBox(height: 8),
            RadioGroup<AppLanguage>(
              groupValue: current,
              onChanged: (language) {
                if (language != null) settings.setLanguage(language);
                Navigator.of(context).pop();
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final language in AppLanguage.values)
                    RadioListTile<AppLanguage>(
                      key: Key('language-${language.code}'),
                      value: language,
                      contentPadding: EdgeInsets.zero,
                      title: Text(language.nativeName),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(l10n.settingsTheme, style: heading),
            // Stays open, so the user can try each theme.
            ListenableBuilder(
              listenable: settings,
              builder: (context, _) => RadioGroup<AppTheme>(
                groupValue: settings.theme,
                onChanged: (theme) {
                  if (theme != null) settings.setTheme(theme);
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final theme in AppTheme.values)
                      RadioListTile<AppTheme>(
                        key: Key('theme-${theme.name}'),
                        value: theme,
                        contentPadding: EdgeInsets.zero,
                        title: Text(_themeName(l10n, theme)),
                        subtitle: theme == AppTheme.ocean
                            ? Text(l10n.themeOceanHint)
                            : null,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(l10n.settingsAmounts, style: heading),
            ListenableBuilder(
              listenable: settings,
              builder: (context, _) => SwitchListTile(
                key: const Key('show-cents'),
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.settingsShowCents),
                subtitle: Text(l10n.settingsShowCentsHint),
                value: settings.showCents,
                onChanged: settings.setShowCents,
              ),
            ),
            if (ledger != null) ...[
              const SizedBox(height: 16),
              Text(l10n.settingsData, style: heading),
              ListTile(
                key: const Key('open-categories'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.label_outline),
                title: Text(l10n.categoriesTitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _open(context, CategoriesView(ledger: ledger)),
              ),
              ListTile(
                key: const Key('recently-deleted'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.restore_from_trash_outlined),
                title: Text(l10n.recentlyDeleted),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    _open(context, RecentlyDeletedView(ledger: ledger)),
              ),
              ListTile(
                key: const Key('open-google-sheet'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.cloud_sync_outlined),
                title: Text(l10n.googleSheetTitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    _open(context, GoogleSheetView(settings: settings)),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}
