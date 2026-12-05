import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';

enum AuthStatus { loading, unauthenticated, authenticated }

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service);

  final AuthService _service;

  AuthStatus _status = AuthStatus.loading;
  AppUser? _user;
  bool _busy = false;

  AuthStatus get status => _status;
  AppUser? get user => _user;
  bool get busy => _busy;
  bool get isDemo => _service.isDemo;

  Future<void> init() async {
    try {
      _user = await _service.restoreSession();
    } catch (_) {
      _user = null;
    }
    _status =
        _user == null ? AuthStatus.unauthenticated : AuthStatus.authenticated;
    notifyListeners();
  }

  /// Each action returns `null` on success, or a message to show the user.
  Future<String?> signIn({
    required String email,
    required String password,
  }) {
    return _run(() => _service.signIn(email: email, password: password));
  }

  Future<String?> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
  }) {
    return _run(() => _service.signUp(
          fullName: fullName,
          email: email,
          phone: phone,
          password: password,
          role: role,
        ));
  }

  Future<String?> sendPasswordReset(String email) async {
    _setBusy(true);
    try {
      await _service.sendPasswordReset(email);
      return null;
    } on AuthFailure catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signOut() async {
    await _service.signOut();
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<String?> _run(Future<AppUser> Function() action) async {
    _setBusy(true);
    try {
      _user = await action();
      _status = AuthStatus.authenticated;
      return null;
    } on AuthFailure catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    } finally {
      _setBusy(false);
    }
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }
}
