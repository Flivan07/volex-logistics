/// Matches the `user_role` enum in the ERD.
enum UserRole {
  customer,
  driver,
  admin;

  String get label => switch (this) {
        UserRole.customer => 'Customer',
        UserRole.driver => 'Driver',
        UserRole.admin => 'Admin',
      };

  static UserRole fromString(String? value) {
    return UserRole.values.firstWhere(
      (r) => r.name == value?.toLowerCase(),
      orElse: () => UserRole.customer,
    );
  }
}

/// Matches the `users` table in the ERD.
class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.role,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final UserRole role;

  String get firstName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.first.isEmpty ? 'there' : parts.first;
  }

  Map<String, dynamic> toMap() => {
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'role': role.name,
      };

  factory AppUser.fromMap(String id, Map<String, dynamic> map) => AppUser(
        id: id,
        fullName: (map['full_name'] as String?) ?? '',
        email: (map['email'] as String?) ?? '',
        phone: (map['phone'] as String?) ?? '',
        role: UserRole.fromString(map['role'] as String?),
      );
}
