/// `local`: data on this device and test logins.
/// `remote` (later): Supabase Auth and the `ledger` Edge Function.
enum AppMode { local, remote }

abstract final class AppConfig {
  /// Set with `--dart-define=MODE=remote`. Default: local.
  static const _mode = String.fromEnvironment('MODE', defaultValue: 'local');

  static AppMode get mode => _mode == 'remote' ? AppMode.remote : AppMode.local;
}
