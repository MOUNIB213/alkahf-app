import 'package:flutter/material.dart';

import 'motion.dart';

final caveThemeMode = ValueNotifier<ThemeMode>(ThemeMode.system);
final caveReduceMotion = ValueNotifier<bool>(false);

/// لوحة التطبيق: أبيض وكحلي، أزرق للفعل، نعناعي للحياة (متصل، تأكيد، قصة).
/// لا بنفسجي ولا وردي. ألوان النص والأسطح تُؤخذ من [CaveContext] لا من هنا،
/// حتى تصح في الوضع الداكن.
abstract final class CaveColors {
  static const bg = Color(0xFFEFF3F8);
  static const surface = Color(0xFFFFFFFF);
  static const navy = Color(0xFF0A1F44);
  static const primary = Color(0xFF1B6FE8);
  static const sky = Color(0xFF38A8F8);
  static const mint = Color(0xFF2EC4A6);
  static const danger = Color(0xFFE0342B);
  static const confirm = Color(0xFF12855F);

  /// حلقات القصص وفقاعاتي وصور من لا صورة له.
  static const brand = [sky, primary, mint];
}

extension CaveContext on BuildContext {
  ColorScheme get c => Theme.of(this).colorScheme;
  Color get ink => c.onSurface;
  Color get muted => c.onSurfaceVariant;
  Color get line => c.outlineVariant;

  /// خلفية الحقول والأزرار الهادئة.
  Color get soft => c.surfaceContainerHighest;
  bool get isDark => c.brightness == Brightness.dark;
}

ThemeData caveTheme({bool dark = false}) {
  final bg = dark ? const Color(0xFF09111F) : CaveColors.bg;
  final surface = dark ? const Color(0xFF121D31) : CaveColors.surface;
  final soft = dark ? const Color(0xFF1E2C46) : const Color(0xFFEEF2F8);
  final ink = dark ? const Color(0xFFF1F5FC) : CaveColors.navy;
  final muted = dark ? const Color(0xFFA5B5CD) : const Color(0xFF5B6B85);
  final line = dark ? const Color(0xFF24344F) : const Color(0xFFE1E8F1);
  final primary = dark ? const Color(0xFF66A8FF) : CaveColors.primary;
  final scheme = ColorScheme(
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: primary,
    onPrimary: dark ? CaveColors.navy : Colors.white,
    primaryContainer: dark ? const Color(0xFF17345F) : const Color(0xFFE4EFFE),
    onPrimaryContainer: ink,
    secondary: CaveColors.mint,
    onSecondary: CaveColors.navy,
    secondaryContainer: dark
        ? const Color(0xFF0E3B36)
        : const Color(0xFFDDF6F0),
    onSecondaryContainer: ink,
    error: dark ? const Color(0xFFFF7A70) : CaveColors.danger,
    onError: dark ? CaveColors.navy : Colors.white,
    surface: surface,
    onSurface: ink,
    onSurfaceVariant: muted,
    outline: line,
    outlineVariant: line,
    surfaceContainerHighest: soft,
  );
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Tajawal',
    scaffoldBackgroundColor: bg,
    colorScheme: scheme,
  );
  final text = base.textTheme.apply(bodyColor: ink, displayColor: ink);
  TextStyle style(double size, FontWeight weight, Color color) => TextStyle(
    fontFamily: 'Tajawal',
    fontSize: size,
    fontWeight: weight,
    color: color,
  );
  OutlineInputBorder border([Color? color]) => _PillBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: color == null
        ? BorderSide.none
        : BorderSide(color: color, width: 1.8),
  );
  return base.copyWith(
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final p in TargetPlatform.values) p: const CaveTransitions(),
      },
    ),
    textTheme: text.copyWith(
      bodyMedium: text.bodyMedium?.copyWith(height: 1.5),
      bodyLarge: text.bodyLarge?.copyWith(height: 1.55),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: line,
      centerTitle: false,
      titleTextStyle: style(21, FontWeight.w800, ink),
      iconTheme: IconThemeData(color: ink, size: 24),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      elevation: 0,
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primaryContainer,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? style(12, FontWeight.w800, primary)
            : style(12, FontWeight.w500, muted),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: ink,
      unselectedLabelColor: muted,
      labelStyle: style(15, FontWeight.w800, ink),
      unselectedLabelStyle: style(15, FontWeight.w500, muted),
      indicatorColor: CaveColors.mint,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: line,
    ),
    dividerTheme: DividerThemeData(color: line, thickness: 1, space: 1),
    listTileTheme: ListTileThemeData(
      iconColor: primary,
      titleTextStyle: style(16, FontWeight.w700, ink),
      subtitleTextStyle: style(13.5, FontWeight.w400, muted),
      minTileHeight: 60,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: soft,
      labelStyle: style(15, FontWeight.w500, muted),
      hintStyle: style(15.5, FontWeight.w400, muted),
      helperStyle: style(12.5, FontWeight.w400, muted),
      prefixIconColor: muted,
      suffixIconColor: muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      border: border(),
      enabledBorder: border(),
      disabledBorder: border(),
      focusedBorder: border(primary),
      errorBorder: border(scheme.error),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        minimumSize: const Size(48, 48),
        textStyle: style(15, FontWeight.w700, primary),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: ink,
        minimumSize: const Size(48, 48),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: soft,
      selectedColor: scheme.primaryContainer,
      side: BorderSide.none,
      labelStyle: style(14, FontWeight.w700, ink),
      shape: const StadiumBorder(),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? soft : CaveColors.navy,
      contentTextStyle: style(15, FontWeight.w500, Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: style(19, FontWeight.w800, ink),
      contentTextStyle: style(15, FontWeight.w400, muted),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: line,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? primary
            : muted.withValues(alpha: dark ? .45 : .5),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: primary),
  );
}

/// حقل مدوّر يبقى عنوانه داخله؛ الإطار العادي يرفع العنوان فوق حافته.
class _PillBorder extends OutlineInputBorder {
  const _PillBorder({super.borderRadius, super.borderSide});
  @override
  bool get isOutline => false;
  @override
  _PillBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) => _PillBorder(
    borderSide: borderSide ?? this.borderSide,
    borderRadius: borderRadius ?? this.borderRadius,
  );
}
