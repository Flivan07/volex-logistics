import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../models/app_user.dart';
import 'auth_service.dart';

/// Firebase Authentication + Cloud Firestore.
///
/// Firestore layout (mirrors the ERD):
///   users/{uid}            full_name, email, phone, role, fcm_token,
///                          is_active, created_at, updated_at
///   driver_profiles/{uid}  user_id, status, is_available, average_rating
class FirebaseAuthService implements AuthService {
  final fb.FirebaseAuth _auth = fb.FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  bool get isDemo => false;

  @override
  Future<AppUser?> restoreSession() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      return await _loadProfile(user);
    } on AuthFailure {
      return null;
    } on FirebaseException {
      return null;
    }
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return await _loadProfile(cred.user!);
    } on fb.FirebaseAuthException catch (e) {
      throw AuthFailure(_messageFor(e));
    } on FirebaseException catch (e) {
      throw AuthFailure(e.message ?? 'Could not load your profile.');
    }
  }

  @override
  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
  }) async {
    fb.User? created;
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = created = cred.user!;
      await user.updateDisplayName(fullName.trim());

      final profile = AppUser(
        id: user.uid,
        fullName: fullName.trim(),
        email: email.trim(),
        phone: phone.trim(),
        role: role,
      );

      final batch = _db.batch();
      batch.set(_db.collection('users').doc(user.uid), {
        ...profile.toMap(),
        'fcm_token': null,
        'is_active': true,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
      if (role == UserRole.driver) {
        // Drivers must be approved by an admin before going online.
        batch.set(_db.collection('driver_profiles').doc(user.uid), {
          'user_id': user.uid,
          'full_name': fullName.trim(),
          'email': email.trim(),
          'phone': phone.trim(),
          'status': 'pending',
          'is_available': false,
          'average_rating': 0,
          'created_at': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      return profile;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthFailure(_messageFor(e));
    } on FirebaseException catch (e) {
      // Roll back the auth account so the user can try again cleanly.
      try {
        await created?.delete();
      } catch (_) {}
      throw AuthFailure(e.message ?? 'Could not create your profile.');
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on fb.FirebaseAuthException catch (e) {
      throw AuthFailure(_messageFor(e));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  Future<AppUser> _loadProfile(fb.User user) async {
    final doc = await _db.collection('users').doc(user.uid).get();
    final data = doc.data();
    if (data == null) {
      return AppUser(
        id: user.uid,
        fullName: user.displayName ?? '',
        email: user.email ?? '',
        phone: '',
        role: UserRole.customer,
      );
    }
    if (data['is_active'] == false) {
      await _auth.signOut();
      throw const AuthFailure(
        'This account has been deactivated. Please contact support.',
      );
    }
    return AppUser.fromMap(user.uid, data);
  }

  String _messageFor(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'That email address looks invalid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'weak-password':
        return 'Choose a stronger password.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and retry.';
      default:
        return e.message ?? 'Something went wrong. Please try again.';
    }
  }
}
