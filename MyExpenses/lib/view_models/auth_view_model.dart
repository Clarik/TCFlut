import 'package:flutter/foundation.dart';

import '../repositories/auth_repository.dart';

enum AuthStatus { checking, signedOut, signedIn }

/// Sign-in, session recovery, and sign-out.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository);

  final AuthRepository _repository;

  AuthStatus _status = AuthStatus.checking;
  AuthUser? _user;
  bool _busy = false;
  String? _errorMessage;

  AuthStatus get status => _status;
  AuthUser? get user => _user;
  bool get busy => _busy;
  String? get errorMessage => _errorMessage;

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
      _errorMessage = 'Enter your email and password.';
      notifyListeners();
      return;
    }
    _busy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _user = await _repository.signIn(email: email, password: password);
      _status = AuthStatus.signedIn;
    } on AuthException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Sign-in failed. Try again.';
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    try {
      await _repository.signOut();
    } finally {
      _user = null;
      _status = AuthStatus.signedOut;
      _errorMessage = null;
      notifyListeners();
    }
  }
}
