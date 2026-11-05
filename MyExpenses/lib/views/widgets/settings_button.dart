import 'package:material_ui/material_ui.dart';

import '../../view_models/settings_view_model.dart';
import 'l10n.dart';

/// The gear at the top right. Opens the settings, where the user picks the
/// app language.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key, required this.settings});

  final SettingsViewModel settings;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('settings'),
      tooltip: context.l10n.settingsTitle,
      icon: const Icon(Icons.settings_outlined),
      onPressed: () => showDialog<void>(
        context: context,
        builder: (_) => _SettingsDialog(settings: settings),
      ),
    );
  }
}

class _SettingsDialog extends StatelessWidget {
  const _SettingsDialog({required this.settings});

  final SettingsViewModel settings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // What the app shows now, also while it follows the device.
    final current =
        settings.language ??
        AppLanguage.fromCode(l10n.localeName) ??
        AppLanguage.english;
    return AlertDialog(
      title: Text(l10n.settingsTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsLanguage,
            style: Theme.of(context).textTheme.titleSmall,
          ),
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
        ],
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
