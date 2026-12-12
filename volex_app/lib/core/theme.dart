import 'package:flutter/material.dart';

import '../widgets/page_loader.dart';

/// Volex brand colours, matched to thevolex.com: a near-black base
/// (the site's theme colour #0B0C0F) with a signal-red accent.
/// Change them here and the whole app follows.
class VolexColors {
  static const brand = Color(0xFF0B0C0F); // near-black, from the website
  static const brandDark = Color(0xFF000000);
  static const brandSoft = Color(0xFFECECEF);
  static const accent = Color(0xFFE11D2A); // Volex red
  static const accentSoft = Color(0xFFFDECEC);

  static const ink = Color(0xFF111827);
  static const mute = Color(0xFF6B7280);
  static const hint = Color(0xFF9CA3AF);
  static const line = Color(0xFFD1D5DB);
  static const soft = Color(0xFFF4F4F5);

  static const error = Color(0xFFD92D20);
  static const errorSoft = Color(0xFFFEF3F2);
  static const success = Color(0xFF12B76A);
  static const successSoft = Color(0xFFECFDF3);
}

ThemeData buildVolexTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: VolexColors.brand,
    brightness: Brightness.light,
  ).copyWith(
    primary: VolexColors.brand,
    onPrimary: Colors.white,
    secondary: VolexColors.accent,
    onSecondary: Colors.white,
    error: VolexColors.error,
    surface: Colors.white,
  );

  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: color, width: width),
      );

  // Every platform uses the loader transition (old page → white → new page).
  const loaderTransition = LoaderPageTransitionsBuilder();
  return ThemeData(
    useMaterial3: true,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: loaderTransition,
        TargetPlatform.iOS: loaderTransition,
        TargetPlatform.linux: loaderTransition,
        TargetPlatform.macOS: loaderTransition,
        TargetPlatform.windows: loaderTransition,
        TargetPlatform.fuchsia: loaderTransition,
      },
    ),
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
      focusedBorder: border(VolexColors.brand, 1.6),
      errorBorder: border(VolexColors.error),
      focusedErrorBorder: border(VolexColors.error, 1.6),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: VolexColors.brand,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: VolexColors.brand,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: VolexColors.brand, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: VolexColors.accent,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: VolexColors.brand,
      behavior: SnackBarBehavior.floating,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: VolexColors.accent,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
  );
}
