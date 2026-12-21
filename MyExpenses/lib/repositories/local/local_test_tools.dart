import 'local_ledger_repository.dart';
import 'local_store.dart';
import 'sample_data.dart';

class TestLogin {
  const TestLogin({
    required this.isOwner,
    required this.email,
    required this.password,
  });

  final bool isOwner;
  final String email;
  final String password;
}

/// Helpers that only exist in local mode, to run the checks by hand.
class LocalTestTools {
  LocalTestTools({
    required this._store,
    required this._ledger,
    this._onDataReplaced,
  });

  final LocalStore _store;
  final LocalLedgerRepository _ledger;

  /// Called after all data was replaced, which also ends the connection
  /// with the Google Sheet.
  final void Function()? _onDataReplaced;

  List<TestLogin> get logins => [
    for (final user in testUsers)
      TestLogin(
        isOwner: user.id == ownerUserId,
        email: user.email,
        password: user.password,
      ),
  ];

  /// The next save is stored, but the app gets no reply, as after a timeout.
  void loseNextReply() => _ledger.loseNextReply = true;

  /// Puts the sample people, entries, and categories back.
  Future<void> resetData() async {
    await _store.resetData();
    _onDataReplaced?.call();
  }

  /// Deletes every person, entry, and category, for real use with no
  /// sample data.
  Future<void> startEmpty() async {
    try {
      await _store.clearData();
    } finally {
      _onDataReplaced?.call();
    }
  }
}
