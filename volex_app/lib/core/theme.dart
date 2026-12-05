import 'package:flutter/material.dart';

/// Volex brand colours. Change them here and the whole app follows.
class VolexColors {
  static const navy = Color(0xFF0B2545);
  static const navyDark = Color(0xFF071A33);
  static const orange = Color(0xFFFF7A1A);
  static const orangeSoft = Color(0xFFFFF1E6);

  static const ink = Color(0xFF111827);
  static const mute = Color(0xFF6B7280);
  static const hint = Color(0xFF9CA3AF);
  static const line = Color(0xFFD1D5DB);
  static const soft = Color(0xFFF3F4F6);

  static const error = Color(0xFFD92D20);
  static const errorSoft = Color(0xFFFEF3F2);
  static const success = Color(0xFF12B76A);
  static const successSoft = Color(0xFFECFDF3);
}

ThemeData buildVolexTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: VolexColors.navy,
    brightness: Brightness.light,
  ).copyWith(
    primary: VolexColors.navy,
    onPrimary: Colors.white,
    secondary: VolexColors.orange,
    onSecondary: Colors.white,
    error: VolexColors.error,
    surface: Colors.white,
  );

  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: VolexColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: VolexColors.ink,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: const TextStyle(color: VolexColors.hint, fontSize: 14),
      border: border(VolexColors.line),
      enabledBorder: border(VolexColors.line),
      focusedBorder: border(VolexColors.navy, 1.6),
      errorBorder: border(VolexColors.error),
      focusedErrorBorder: border(VolexColors.error, 1.6),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: VolexColors.navy,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: VolexColors.navy,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: VolexColors.navy, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: VolexColors.navy,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
  );
}
