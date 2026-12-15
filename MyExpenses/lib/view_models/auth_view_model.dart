import 'package:flutter/foundation.dart';

import '../repositories/auth_repository.dart';

enum AuthStatus { checking, signedOut, signedIn }

/// Why sign-in failed, or why the user is on the sign-in screen again. The
/// view shows it in the user's language.
enum AuthProblem {
  missingFields,
  wrongLogin,
  failed,

  /// The session ended without the user signing out here, for example a
  /// sign-out in another tab or an expired login.
  sessionEnded,
}

/// Sign-in, session recovery, and sign-out.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository);

  final AuthRepository _repository;

  AuthStatus _status = AuthStatus.checking;
  AuthUser? _user;
  bool _busy = false;
  AuthProblem? _error;

  AuthStatus get status => _status;
  AuthUser? get user => _user;
  bool get busy => _busy;
  AuthProblem? get error => _error;

  Future<void> restoreSession() async {
    try {
      _user = await _repository.restoreSession();
    } catch (_) {
      _user = null;
    }
    _status = _user == null ? AuthStatus.signedOut : AuthStatus.signedIn;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    if (_busy) return;
    if (email.trim().isEmpty || password.isEmpty) {
      _error = AuthProblem.missingFields;
      notifyListeners();
      return;
    }
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _repository.signIn(email: email, password: password);
      _status = AuthStatus.signedIn;
    } on AuthException {
      _error = AuthProblem.wrongLogin;
    } catch (_) {
      _error = AuthProblem.failed;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// [expired]: the server ended the session, not the user. The sign-in
  /// screen then says so.
  Future<void> signOut({bool expired = false}) async {
    try {
      await _repository.signOut();
    } finally {
      _user = null;
      _status = AuthStatus.signedOut;
      _error = expired ? AuthProblem.sessionEnded : null;
      notifyListeners();
    }
  }
}
