import '../models/app_user.dart';
import 'auth_service.dart';

/// Offline demo service used automatically when Firebase is not configured.
/// Accounts live in memory only and reset when the app restarts.
class MockAuthService implements AuthService {
  MockAuthService({this.onDriverSignup}) {
    _seed('Volex Admin', 'admin@volex.com', '+96890000001', 'Admin@123',
        UserRole.admin);
    _seed('Anika Rahman', 'customer@volex.com', '+96890000002',
        'Customer@123', UserRole.customer);
    _seed('Rahim Uddin', 'driver@volex.com', '+96890000003', 'Driver@123',
        UserRole.driver);
  }

  /// Lets the demo fleet list new drivers so the admin can approve them.
  final void Function(AppUser driver)? onDriverSignup;

  final Map<String, _Account> _accounts = {};
  int _nextId = 1;

  @override
  bool get isDemo => true;

  void _seed(String name, String email, String phone, String password,
      UserRole role) {
    final key = email.toLowerCase();
    _accounts[key] = _Account(
      password,
      AppUser(
        id: 'demo-${_nextId++}',
        fullName: name,
        email: email,
        phone: phone,
        role: role,
      ),
    );
  }

  Future<void> _latency() => Future<void>.delayed(
        const Duration(milliseconds: 700),
      );

  @override
  Future<AppUser?> restoreSession() async => null;

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    await _latency();
    final account = _accounts[email.trim().toLowerCase()];
    if (account == null || account.password != password) {
      throw const AuthFailure('Incorrect email or password.');
    }
    return account.user;
  }

  @override
  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
  }) async {
    await _latency();
    final key = email.trim().toLowerCase();
    if (_accounts.containsKey(key)) {
      throw const AuthFailure('An account with this email already exists.');
    }
    _seed(fullName.trim(), email.trim(), phone.trim(), password, role);
    final user = _accounts[key]!.user;
    if (role == UserRole.driver) onDriverSignup?.call(user);
    return user;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await _latency();
  }

  @override
  Future<void> signOut() async {}
}

class _Account {
  _Account(this.password, this.user);
  final String password;
  final AppUser user;
}
