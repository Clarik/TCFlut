import '../auth_repository.dart';
import 'local_store.dart';
import 'sample_data.dart';

/// Test logins from [testUsers]. The session survives a restart.
class LocalAuthRepository implements AuthRepository {
  LocalAuthRepository(this._store, {this._users = testUsers});

  final LocalStore _store;
  final List<TestUser> _users;
  AuthUser? _current;

  @override
  AuthUser? get currentUser => _current;

  /// The user the local ledger serves: the signed-in user, but only while
  /// the saved session still names them. Signing out in another browser
  /// tab, or signing in there as someone else, ends the session in this
  /// tab too, as Supabase does. The ledger reads the saved data again
  /// before every action, so this sees the other tab's change.
  String? get activeUserId {
    final user = _current;
    if (user == null) return null;
    return _store.loadSessionUserId() == user.id ? user.id : null;
  }

  @override
  Future<AuthUser?> restoreSession() async {
    final userId = _store.loadSessionUserId();
    final match = _users.where((u) => u.id == userId);
    _current = match.isEmpty ? null : _toAuthUser(match.first);
    return _current;
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final wanted = email.trim().toLowerCase();
    final match = _users.where(
      (u) => u.email == wanted && u.password == password,
    );
    if (match.isEmpty) {
      throw const AuthException('Wrong email or password.');
    }
    final user = _toAuthUser(match.first);
    await _store.saveSessionUserId(user.id);
    _current = user;
    return user;
  }

  @override
  Future<void> signOut() async {
    _current = null;
    await _store.saveSessionUserId(null);
  }

  AuthUser _toAuthUser(TestUser user) =>
      AuthUser(id: user.id, email: user.email, displayName: user.displayName);
}
