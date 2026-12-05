class Validators {
  static String? required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label is required';
    return null;
  }

  static String? fullName(String? value) {
    final err = required(value, 'Full name');
    if (err != null) return err;
    if (value!.trim().length < 3) return 'Enter your full name';
    return null;
  }

  static String? email(String? value) {
    final err = required(value, 'Email');
    if (err != null) return err;
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value!.trim());
    return ok ? null : 'Enter a valid email address';
  }

  static String? phone(String? value) {
    final err = required(value, 'Phone');
    if (err != null) return err;
    final digits = value!.replaceAll(RegExp(r'[\s\-()]'), '');
    final ok = RegExp(r'^\+?[0-9]{10,15}$').hasMatch(digits);
    return ok ? null : 'Enter a valid phone number';
  }

  /// At least 8 characters, with a letter and a number.
  static String? newPassword(String? value) {
    final err = required(value, 'Password');
    if (err != null) return err;
    if (value!.length < 8) return 'Use at least 8 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(value) ||
        !RegExp(r'[0-9]').hasMatch(value)) {
      return 'Include at least one letter and one number';
    }
    return null;
  }
}
