/// A signed-in login.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.displayName,
  });

  final String id;
  final String email;
  final String displayName;
}

/// The email or password is wrong. Other failures use other exceptions.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => 'AuthException: $message';
}

/// Sign-in, session recovery, and sign-out.
///
/// Local mode: test logins. Remote mode (later): Supabase Auth.
abstract interface class AuthRepository {
  AuthUser? get currentUser;

  /// Returns the saved session's user, or null when nobody is signed in.
  Future<AuthUser?> restoreSession();

  /// Throws [AuthException] when the email or password is wrong.
  Future<AuthUser> signIn({required String email, required String password});

  Future<void> signOut();
}
