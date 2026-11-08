import 'package:flutter/widgets.dart';

import '../../view_models/settings_view_model.dart';

/// Passes the settings down to every screen, so lists can read and change
/// the entry order.
class SettingsScope extends InheritedWidget {
  SettingsScope({super.key, required this.settings, required super.child})
    : entryOrder = settings.entryOrder;

  final SettingsViewModel settings;

  /// A copy taken at build time, so screens rebuild when it changes.
  final EntryOrder entryOrder;

  /// Null outside the app, for example in a widget test of one screen.
  static SettingsScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsScope>();

  @override
  bool updateShouldNotify(SettingsScope oldWidget) =>
      oldWidget.settings != settings || oldWidget.entryOrder != entryOrder;
}

extension SettingsContext on BuildContext {
  /// How entry lists are sorted.
  EntryOrder get entryOrder =>
      SettingsScope.maybeOf(this)?.entryOrder ?? EntryOrder.newestDate;
}
