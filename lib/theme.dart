import 'package:flutter/material.dart';

/// هوية «الكهف»: رمل دافئ + أخضر مزرقّ عميق + كهرماني.
/// لا بنفسجي ولا وردي. الأخضر للتأكيد فقط.
abstract final class CaveColors {
  static const bg = Color(0xFFFFF4DF);
  static const surface = Color(0xFFFFFCF5);
  static const ink = Color(0xFF17323B);
  static const muted = Color(0xFF6B7B80);
  static const primary = Color(0xFF0E6B7A);
  static const primaryDark = Color(0xFF0A3D4A);
  static const accent = Color(0xFFD99A2B);
  static const sand = Color(0xFFE8C991);
  static const line = Color(0xFFE4D9C4);
  static const danger = Color(0xFFB3261E);
  static const confirm = Color(0xFF1E7D46);
  static const coral = Color(0xFFF0643C);
  static const mint = Color(0xFF2EC4A6);
  static const sky = Color(0xFF38BDF8);
  static const cream = Color(0xFFFFF7E6);
}

ThemeData caveTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Tajawal',
    scaffoldBackgroundColor: CaveColors.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: CaveColors.primary,
      brightness: Brightness.light,
      surface: CaveColors.surface,
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: CaveColors.ink,
      displayColor: CaveColors.ink,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: CaveColors.bg,
      foregroundColor: CaveColors.ink,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Tajawal',
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: CaveColors.ink,
      ),
    ),
    cardTheme: CardThemeData(
      color: CaveColors.surface,
      elevation: 3,
      shadowColor: const Color(0xFF0A3D4A).withValues(alpha: 0.14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: CaveColors.line),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CaveColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: CaveColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: CaveColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: CaveColors.primary, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: CaveColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: CaveColors.surface,
      side: const BorderSide(color: CaveColors.line),
    ),
  );
}
