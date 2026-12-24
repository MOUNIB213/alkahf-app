import 'package:material_ui/material_ui.dart';

/// ألوان «الكهف» الدلالية. هذا هو المكان الوحيد الذي تُكتب فيه قيمة لون.
///
/// - [go] للتأكيد والنجاح والإرسال فقط، و[stop] للخطر والحذف فقط.
/// - [amber] ضوء الفانوس: شيء جديد ينتظرك (قصة لم تُشاهد، تثبيت المدير).
/// - [mint] الحياة داخل الكهف: متصل الآن، التبويب الحالي.
/// - [rock] طبقات الحجر من الخارج إلى الداخل، ولا تحمل نصًا أبدًا.
///
/// كل زوج نص/خلفية مفحوص على WCAG AA في test/design/tokens_test.dart.
@immutable
class CaveTokens extends ThemeExtension<CaveTokens> {
  const CaveTokens({
    required this.brightness,
    required this.canvas,
    required this.surface,
    required this.sunken,
    required this.line,
    required this.lineStrong,
    required this.ink,
    required this.inkSoft,
    required this.inkMute,
    required this.primary,
    required this.primaryHover,
    required this.onPrimary,
    required this.steel,
    required this.tint,
    required this.onTint,
    required this.mint,
    required this.amber,
    required this.amberInk,
    required this.amberTint,
    required this.go,
    required this.goHover,
    required this.onGo,
    required this.goTint,
    required this.stop,
    required this.onStop,
    required this.stopInk,
    required this.stopTint,
    required this.rail,
    required this.railInk,
    required this.railMute,
    required this.ring,
    required this.shadow,
    required this.glow,
    required this.bubble,
    required this.onBubble,
    required this.bubbleMute,
    required this.rock,
  });

  final Brightness brightness;
  final Color canvas, surface, sunken, line, lineStrong;
  final Color ink, inkSoft, inkMute;
  final Color primary, primaryHover, onPrimary, steel;
  final Color tint, onTint, mint;
  final Color amber, amberInk, amberTint;
  final Color go, goHover, onGo, goTint;
  final Color stop, onStop, stopInk, stopTint;
  final Color rail, railInk, railMute, ring, shadow;

  /// ضوء الفانوس على الجدار، ورسالتي أنا وحبرها.
  final Color glow, bubble, onBubble, bubbleMute;
  final List<Color> rock;

  bool get isDark => brightness == Brightness.dark;

  /// نهار: حجر جيري فاتح، وداخل أبيض مضاء.
  static const light = CaveTokens(
    brightness: Brightness.light,
    canvas: Color(0xFFF1F3F2),
    surface: Color(0xFFFFFFFF),
    sunken: Color(0xFFE5E9E8),
    line: Color(0xFFD8DDDD),
    lineStrong: Color(0xFF7F8996),
    ink: Color(0xFF0A1F44),
    inkSoft: Color(0xFF3A4964),
    inkMute: Color(0xFF566279),
    primary: Color(0xFF0A1F44),
    primaryHover: Color(0xFF17325F),
    onPrimary: Color(0xFFFFFFFF),
    steel: Color(0xFF27598A),
    tint: Color(0xFFDDF4EF),
    onTint: Color(0xFF0A5748),
    mint: Color(0xFF2EC4A6),
    amber: Color(0xFFE8A33D),
    amberInk: Color(0xFF74470A),
    amberTint: Color(0xFFFBEBCF),
    go: Color(0xFF13754A),
    goHover: Color(0xFF0E5F3B),
    onGo: Color(0xFFFFFFFF),
    goTint: Color(0xFFDCF1E5),
    stop: Color(0xFFCC3530),
    onStop: Color(0xFFFFFFFF),
    stopInk: Color(0xFFA02320),
    stopTint: Color(0xFFFBE5E3),
    rail: Color(0xFF0A1F44),
    railInk: Color(0xFFFFFFFF),
    railMute: Color(0xFFA9B8D0),
    ring: Color(0xFF0E8570),
    shadow: Color(0x240A1F44),
    glow: Color(0xFFFBEBCF),
    bubble: Color(0xFF0A1F44),
    onBubble: Color(0xFFFFFFFF),
    bubbleMute: Color(0xFFA9B8D0),
    rock: [
      Color(0xFFE4E3DD),
      Color(0xFFD9D7CE),
      Color(0xFFCBC8BD),
      Color(0xFFBAB6A9),
      Color(0xFFA5A093),
    ],
  );

  /// ليل: كحلي عميق، والضوء من الداخل فقط.
  static const dark = CaveTokens(
    brightness: Brightness.dark,
    canvas: Color(0xFF0A1424),
    surface: Color(0xFF12203A),
    sunken: Color(0xFF070F1C),
    line: Color(0xFF22334F),
    lineStrong: Color(0xFF6C7E9B),
    ink: Color(0xFFEDF1F6),
    inkSoft: Color(0xFFC0CBDB),
    inkMute: Color(0xFF95A4BB),
    primary: Color(0xFFE4EAF2),
    primaryHover: Color(0xFFFFFFFF),
    onPrimary: Color(0xFF0A1F44),
    steel: Color(0xFF8FBCE6),
    tint: Color(0xFF113B3B),
    onTint: Color(0xFF8FE6D3),
    mint: Color(0xFF2EC4A6),
    amber: Color(0xFFF0B252),
    amberInk: Color(0xFFF6CB85),
    amberTint: Color(0xFF3A2C14),
    go: Color(0xFF3CC385),
    goHover: Color(0xFF56D299),
    onGo: Color(0xFF04190F),
    goTint: Color(0xFF11382B),
    stop: Color(0xFFD13B36),
    onStop: Color(0xFFFFFFFF),
    stopInk: Color(0xFFFF9F9A),
    stopTint: Color(0xFF42191C),
    rail: Color(0xFF070F1C),
    railInk: Color(0xFFEDF1F6),
    railMute: Color(0xFF8C9BB3),
    ring: Color(0xFF2EC4A6),
    shadow: Color(0x66030812),
    glow: Color(0x38F0B252),
    bubble: Color(0xFF264B7C),
    onBubble: Color(0xFFFFFFFF),
    bubbleMute: Color(0xFFC3D3EA),
    rock: [
      Color(0xFF060D19),
      Color(0xFF0A1526),
      Color(0xFF0F1D33),
      Color(0xFF162742),
      Color(0xFF1F3454),
    ],
  );

  @override
  CaveTokens copyWith() => this;

  /// المظهران لوحتان كاملتان؛ الانتقال بينهما تبديل لا مزج.
  @override
  CaveTokens lerp(covariant CaveTokens? other, double t) =>
      t < .5 || other == null ? this : other;
}

/// مسافات وزوايا موحدة. الزاوية الداخلية = الخارجية − الحشوة.
abstract final class CaveSpace {
  static const gutter = 16.0;
  static const touch = 48.0;
  static const rSmall = 10.0;
  static const rControl = 16.0;
  static const rSheet = 24.0;
}

/// سلم الخط: كوفي للعناوين الكبيرة فقط، وبلكس لكل ما يُقرأ.
/// أرقام بلكس متساوية العرض أصلًا، فلا تهتز العدادات والأوقات.
abstract final class CaveType {
  static const kufi = 'ReemKufi';
  static const sans = 'IBMPlexSansArabic';

  static const display = TextStyle(
    fontFamily: kufi,
    fontSize: 34,
    height: 1.35,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
  );
  static const heading = TextStyle(
    fontFamily: kufi,
    fontSize: 23,
    height: 1.35,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
  );
  static const title = TextStyle(
    fontFamily: sans,
    fontSize: 16,
    height: 1.5,
    fontWeight: FontWeight.w600,
  );
  static const body = TextStyle(fontFamily: sans, fontSize: 16, height: 1.65);
  static const label = TextStyle(
    fontFamily: sans,
    fontSize: 14,
    height: 1.4,
    fontWeight: FontWeight.w600,
  );
  static const caption = TextStyle(fontFamily: sans, fontSize: 13, height: 1.5);
  static const micro = TextStyle(
    fontFamily: sans,
    fontSize: 11.5,
    height: 1.35,
    fontWeight: FontWeight.w500,
  );
}

extension CaveThemeContext on BuildContext {
  CaveTokens get cave => Theme.of(this).extension<CaveTokens>()!;
}

ThemeData caveTheme(CaveTokens t) {
  final scheme = ColorScheme(
    brightness: t.brightness,
    primary: t.primary,
    onPrimary: t.onPrimary,
    secondary: t.steel,
    onSecondary: t.surface,
    error: t.stop,
    onError: t.onStop,
    surface: t.surface,
    onSurface: t.ink,
    onSurfaceVariant: t.inkSoft,
    outline: t.lineStrong,
    outlineVariant: t.line,
    shadow: t.shadow,
  );
  OutlineInputBorder border(Color c, [double w = 1.2]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(CaveSpace.rControl),
    borderSide: BorderSide(color: c, width: w),
  );
  return ThemeData(
    brightness: t.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: t.canvas,
    fontFamily: CaveType.sans,
    extensions: [t],
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textTheme: TextTheme(
      bodyLarge: CaveType.body.copyWith(color: t.ink),
      bodyMedium: CaveType.body.copyWith(color: t.ink),
      titleMedium: CaveType.title.copyWith(color: t.ink),
      labelLarge: CaveType.label.copyWith(color: t.ink),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: t.ring,
      selectionColor: t.tint,
      selectionHandleColor: t.ring,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.surface,
      hintStyle: CaveType.body.copyWith(color: t.inkMute),
      labelStyle: CaveType.body.copyWith(color: t.inkSoft),
      errorStyle: CaveType.caption.copyWith(color: t.stopInk),
      contentPadding: const EdgeInsetsDirectional.fromSTEB(14, 13, 14, 13),
      prefixIconColor: t.inkMute,
      suffixIconColor: t.inkSoft,
      border: border(t.lineStrong),
      enabledBorder: border(t.lineStrong),
      focusedBorder: border(t.ring, 2),
      errorBorder: border(t.stop),
      focusedErrorBorder: border(t.stop, 2),
    ),
  );
}
