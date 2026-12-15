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
  LocalTestTools({required this._store, required this._ledger});

  final LocalStore _store;
  final LocalLedgerRepository _ledger;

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
  Future<void> resetData() => _store.resetData();

  /// Deletes every person, entry, and category, for real use with no
  /// sample data.
  Future<void> startEmpty() => _store.clearData();
}
