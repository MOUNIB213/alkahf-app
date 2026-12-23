import 'package:flutter/material.dart';

final caveThemeMode = ValueNotifier<ThemeMode>(ThemeMode.system);
final caveReduceMotion = ValueNotifier<bool>(false);

/// هوية «الكهف منيب» v4: أبيض نظيف + كحلي عميق + لمسة نعناعية.
/// لا بنفسجي ولا وردي، تدرّجات قليلة، الأخضر للتأكيد فقط.
abstract final class CaveColors {
  static const bg = Color(0xFFF6F8FC);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF0A1F44);
  static const muted = Color(0xFF64748F);
  static const primary = Color(0xFF1565D8);
  static const primaryDark = Color(0xFF0A1F44);
  static const accent = Color(0xFF2EC4A6);
  static const sand = Color(0xFFDCE9F8);
  static const line = Color(0xFFE2EAF4);
  static const danger = Color(0xFFD92D20);
  static const confirm = Color(0xFF12805C);
  static const coral = Color(0xFF1565D8);
  static const mint = Color(0xFF2EC4A6);
  static const sky = Color(0xFF38BDF8);
  static const cream = Color(0xFFFFFFFF);
  static const navy = Color(0xFF0A1F44);
  static const navySoft = Color(0xFF122C5C);
  static const mintSoft = Color(0xFFE2F7F1);
  static const blueSoft = Color(0xFFE7F0FD);
}

abstract final class CaveSpace {
  static const xs = 6.0, sm = 10.0, md = 16.0, lg = 22.0, xl = 30.0;
  static const radiusCard = 20.0, radiusInput = 16.0, radiusPill = 999.0;
}

ThemeData caveTheme({bool dark = false}) {
  final bg = dark ? const Color(0xFF06142B) : CaveColors.bg;
  final surface = dark ? const Color(0xFF0D2145) : CaveColors.surface;
  final surface2 = dark ? const Color(0xFF132C59) : const Color(0xFFEFF4FB);
  final ink = dark ? const Color(0xFFF2F6FD) : CaveColors.ink;
  final muted = dark ? const Color(0xFFA9BCD6) : CaveColors.muted;
  final line = dark ? const Color(0xFF1E3A68) : CaveColors.line;
  final scheme = ColorScheme(
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: CaveColors.primary,
    onPrimary: Colors.white,
    primaryContainer: dark ? CaveColors.navySoft : CaveColors.blueSoft,
    onPrimaryContainer: ink,
    secondary: CaveColors.mint,
    onSecondary: CaveColors.navy,
    secondaryContainer: dark ? const Color(0xFF0C3B34) : CaveColors.mintSoft,
    onSecondaryContainer: ink,
    error: CaveColors.danger,
    onError: Colors.white,
    surface: surface,
    onSurface: ink,
    onSurfaceVariant: muted,
    outline: line,
    outlineVariant: line,
    surfaceContainerHighest: surface2,
  );
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Tajawal',
    scaffoldBackgroundColor: bg,
    colorScheme: scheme,
  );
  final text = base.textTheme.apply(bodyColor: ink, displayColor: ink);
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(CaveSpace.radiusInput),
    borderSide: BorderSide(color: c, width: w),
  );
  return base.copyWith(
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      elevation: 0,
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: dark ? const Color(0xFF1F4680) : CaveColors.blueSoft,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: 23,
          color: s.contains(WidgetState.selected) ? ink : muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? ink : muted,
        ),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: ink,
      unselectedLabelColor: muted,
      indicatorColor: CaveColors.mint,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: line,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: CaveColors.mint,
      foregroundColor: CaveColors.navy,
      elevation: 2,
    ),
    textTheme: text.copyWith(
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      bodyMedium: text.bodyMedium?.copyWith(height: 1.55),
      bodyLarge: text.bodyLarge?.copyWith(height: 1.6),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      shadowColor: line,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Tajawal',
        fontSize: 21,
        fontWeight: FontWeight.w800,
        color: ink,
      ),
      iconTheme: IconThemeData(color: ink, size: 24),
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CaveSpace.radiusCard),
        side: BorderSide(color: line),
      ),
      margin: EdgeInsets.zero,
    ),
    dividerTheme: DividerThemeData(color: line, thickness: 1, space: 1),
    listTileTheme: ListTileThemeData(
      iconColor: CaveColors.primary,
      textColor: ink,
      subtitleTextStyle: TextStyle(
        fontFamily: 'Tajawal',
        color: muted,
        fontSize: 13,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      minTileHeight: 56,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface2,
      labelStyle: TextStyle(
        fontFamily: 'Tajawal',
        color: ink,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: TextStyle(fontFamily: 'Tajawal', color: muted),
      prefixIconColor: muted,
      suffixIconColor: muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border(line),
      enabledBorder: border(line),
      focusedBorder: border(CaveColors.primary, 1.8),
      errorBorder: border(CaveColors.danger),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: CaveColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 52),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CaveSpace.radiusInput),
        ),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        minimumSize: const Size(0, 52),
        side: BorderSide(color: line),
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CaveSpace.radiusInput),
        ),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: CaveColors.primary,
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: ink,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: surface,
      selectedColor: CaveColors.blueSoft,
      side: BorderSide(color: line),
      labelStyle: TextStyle(
        fontFamily: 'Tajawal',
        color: ink,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CaveSpace.radiusPill),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: surface2,
        foregroundColor: muted,
        selectedBackgroundColor: CaveColors.navy,
        selectedForegroundColor: Colors.white,
        side: BorderSide(color: line),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: CaveColors.navy,
      contentTextStyle: const TextStyle(
        fontFamily: 'Tajawal',
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: TextStyle(
        fontFamily: 'Tajawal',
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: ink,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: CaveColors.primary,
    ),
  );
}
