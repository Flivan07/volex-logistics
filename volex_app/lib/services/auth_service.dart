import '../models/app_user.dart';

/// A user-friendly error that the UI can show as-is.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// The app talks only to this interface, so Firebase and the offline demo
/// service are interchangeable.
abstract class AuthService {
  /// True when running without Firebase (offline demo accounts).
  bool get isDemo;

  /// Returns the signed-in user if a session already exists.
  Future<AppUser?> restoreSession();

  Future<AppUser> signIn({required String email, required String password});

  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
  });

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}
