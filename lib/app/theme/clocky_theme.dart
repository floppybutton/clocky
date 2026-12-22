import 'package:material_ui/material_ui.dart';

class ClockyPalette extends ThemeExtension<ClockyPalette> {
  const ClockyPalette({
    required this.isDark,
    required this.canvasTop,
    required this.canvasMid,
    required this.canvasBottom,
    required this.acrylicFillTop,
    required this.acrylicFillBottom,
    required this.acrylicBorder,
    required this.highlightCardBg,
    required this.highlightCardInk,
    required this.highlightCardMuted,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.peachAccent,
    required this.peachAccentInk,
    required this.accentStrong,
    required this.lavenderAccent,
    required this.successAccent,
    required this.dangerAccent,
    required this.ringTrack,
    required this.navBarBg,
    required this.dailyRingStart,
    required this.dailyRingEnd,
    required this.weeklyRingStart,
    required this.weeklyRingEnd,
    required this.goalMetRingStart,
    required this.goalMetRingEnd,
  });

  final bool isDark;
  final Color canvasTop;
  final Color canvasMid;
  final Color canvasBottom;
  final Color acrylicFillTop;
  final Color acrylicFillBottom;
  final Color acrylicBorder;
  final Color highlightCardBg;
  final Color highlightCardInk;
  final Color highlightCardMuted;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color peachAccent;
  final Color peachAccentInk;
  final Color accentStrong;
  final Color lavenderAccent;
  final Color successAccent;
  final Color dangerAccent;
  final Color ringTrack;
  final Color navBarBg;
  final Color dailyRingStart;
  final Color dailyRingEnd;
  final Color weeklyRingStart;
  final Color weeklyRingEnd;
  final Color goalMetRingStart;
  final Color goalMetRingEnd;

  /// Dark Mode ("Cool Night"): cohesive deep plum-indigo canvas, frosted acrylic
  /// bento cards, elevated plum-violet highlight cards, soft light-purple
  /// buttons & accents, and cool tonal progress rings.
  static const twilight = ClockyPalette(
    isDark: true,
    canvasTop: Color(0xFF1F1B33),
    canvasMid: Color(0xFF2B2444),
    canvasBottom: Color(0xFF1C182E),
    acrylicFillTop: Color(0x8C433A66),
    acrylicFillBottom: Color(0x732E274A),
    acrylicBorder: Color(0x2EFFFFFF),
    highlightCardBg: Color(0xFF3C335E),
    highlightCardInk: Color(0xFFF6F3FC),
    highlightCardMuted: Color(0xFFBDB5D6),
    inkPrimary: Color(0xFFF6F3FC),
    inkSecondary: Color(0xFFB6AED0),
    peachAccent: Color(0xFFC2B2EC),
    peachAccentInk: Color(0xFF1F1936),
    accentStrong: Color(0xFFCBBDF2),
    lavenderAccent: Color(0xFFA795DC),
    successAccent: Color(0xFF7AD0B0),
    dangerAccent: Color(0xFFE88D9C),
    ringTrack: Color(0x2EFFFFFF),
    navBarBg: Color(0xE6251F3A),
    dailyRingStart: Color(0xFFB3A1E3),
    dailyRingEnd: Color(0xFFD5C8F5),
    weeklyRingStart: Color(0xFFB3A1E3),
    weeklyRingEnd: Color(0xFFD5C8F5),
    goalMetRingStart: Color(0xFFB3A1E3),
    goalMetRingEnd: Color(0xFFD5C8F5),
  );

  /// Light Mode ("Morning Mist / Sunrise"): cohesive warm linen & soft blush
  /// sunrise palette with frosted ivory cards, warm apricot-blush highlight cards,
  /// terracotta accents, and clean tonal progress rings (no clashing dark purple).
  static const morningMist = ClockyPalette(
    isDark: false,
    canvasTop: Color(0xFFFDF7F2),
    canvasMid: Color(0xFFF9EFE8),
    canvasBottom: Color(0xFFF5E7DD),
    acrylicFillTop: Color(0xE6FFFFFF),
    acrylicFillBottom: Color(0xCCFFF9F5),
    acrylicBorder: Color(0xB3FFFFFF),
    highlightCardBg: Color(0xFFF5DFD2),
    highlightCardInk: Color(0xFF3A272D),
    highlightCardMuted: Color(0xFF7D5F66),
    inkPrimary: Color(0xFF33232A),
    inkSecondary: Color(0xFF7B636A),
    peachAccent: Color(0xFFE49D82),
    peachAccentInk: Color(0xFF331F23),
    accentStrong: Color(0xFFB85D43),
    lavenderAccent: Color(0xFFD88A74),
    successAccent: Color(0xFF3E9474),
    dangerAccent: Color(0xFFC8575E),
    ringTrack: Color(0x1C8E5B4C),
    navBarBg: Color(0xF0FFFBF8),
    dailyRingStart: Color(0xFFD67E64),
    dailyRingEnd: Color(0xFFECAC95),
    weeklyRingStart: Color(0xFFD67E64),
    weeklyRingEnd: Color(0xFFECAC95),
    goalMetRingStart: Color(0xFFD67E64),
    goalMetRingEnd: Color(0xFFECAC95),
  );

  static ClockyPalette of(BuildContext context) {
    return Theme.of(context).extension<ClockyPalette>() ?? twilight;
  }

  @override
  ClockyPalette copyWith({
    bool? isDark,
    Color? canvasTop,
    Color? canvasMid,
    Color? canvasBottom,
    Color? acrylicFillTop,
    Color? acrylicFillBottom,
    Color? acrylicBorder,
    Color? highlightCardBg,
    Color? highlightCardInk,
    Color? highlightCardMuted,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? peachAccent,
    Color? peachAccentInk,
    Color? accentStrong,
    Color? lavenderAccent,
    Color? successAccent,
    Color? dangerAccent,
    Color? ringTrack,
    Color? navBarBg,
    Color? dailyRingStart,
    Color? dailyRingEnd,
    Color? weeklyRingStart,
    Color? weeklyRingEnd,
    Color? goalMetRingStart,
    Color? goalMetRingEnd,
  }) {
    return ClockyPalette(
      isDark: isDark ?? this.isDark,
      canvasTop: canvasTop ?? this.canvasTop,
      canvasMid: canvasMid ?? this.canvasMid,
      canvasBottom: canvasBottom ?? this.canvasBottom,
      acrylicFillTop: acrylicFillTop ?? this.acrylicFillTop,
      acrylicFillBottom: acrylicFillBottom ?? this.acrylicFillBottom,
      acrylicBorder: acrylicBorder ?? this.acrylicBorder,
      highlightCardBg: highlightCardBg ?? this.highlightCardBg,
      highlightCardInk: highlightCardInk ?? this.highlightCardInk,
      highlightCardMuted: highlightCardMuted ?? this.highlightCardMuted,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      peachAccent: peachAccent ?? this.peachAccent,
      peachAccentInk: peachAccentInk ?? this.peachAccentInk,
      accentStrong: accentStrong ?? this.accentStrong,
      lavenderAccent: lavenderAccent ?? this.lavenderAccent,
      successAccent: successAccent ?? this.successAccent,
      dangerAccent: dangerAccent ?? this.dangerAccent,
      ringTrack: ringTrack ?? this.ringTrack,
      navBarBg: navBarBg ?? this.navBarBg,
      dailyRingStart: dailyRingStart ?? this.dailyRingStart,
      dailyRingEnd: dailyRingEnd ?? this.dailyRingEnd,
      weeklyRingStart: weeklyRingStart ?? this.weeklyRingStart,
      weeklyRingEnd: weeklyRingEnd ?? this.weeklyRingEnd,
      goalMetRingStart: goalMetRingStart ?? this.goalMetRingStart,
      goalMetRingEnd: goalMetRingEnd ?? this.goalMetRingEnd,
    );
  }

  @override
  ClockyPalette lerp(ThemeExtension<ClockyPalette>? other, double t) {
    if (other is! ClockyPalette) return this;
    return ClockyPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      canvasTop: Color.lerp(canvasTop, other.canvasTop, t)!,
      canvasMid: Color.lerp(canvasMid, other.canvasMid, t)!,
      canvasBottom: Color.lerp(canvasBottom, other.canvasBottom, t)!,
      acrylicFillTop: Color.lerp(acrylicFillTop, other.acrylicFillTop, t)!,
      acrylicFillBottom:
          Color.lerp(acrylicFillBottom, other.acrylicFillBottom, t)!,
      acrylicBorder: Color.lerp(acrylicBorder, other.acrylicBorder, t)!,
      highlightCardBg: Color.lerp(highlightCardBg, other.highlightCardBg, t)!,
      highlightCardInk:
          Color.lerp(highlightCardInk, other.highlightCardInk, t)!,
      highlightCardMuted:
          Color.lerp(highlightCardMuted, other.highlightCardMuted, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      peachAccent: Color.lerp(peachAccent, other.peachAccent, t)!,
      peachAccentInk: Color.lerp(peachAccentInk, other.peachAccentInk, t)!,
      accentStrong: Color.lerp(accentStrong, other.accentStrong, t)!,
      lavenderAccent: Color.lerp(lavenderAccent, other.lavenderAccent, t)!,
      successAccent: Color.lerp(successAccent, other.successAccent, t)!,
      dangerAccent: Color.lerp(dangerAccent, other.dangerAccent, t)!,
      ringTrack: Color.lerp(ringTrack, other.ringTrack, t)!,
      navBarBg: Color.lerp(navBarBg, other.navBarBg, t)!,
      dailyRingStart: Color.lerp(dailyRingStart, other.dailyRingStart, t)!,
      dailyRingEnd: Color.lerp(dailyRingEnd, other.dailyRingEnd, t)!,
      weeklyRingStart: Color.lerp(weeklyRingStart, other.weeklyRingStart, t)!,
      weeklyRingEnd: Color.lerp(weeklyRingEnd, other.weeklyRingEnd, t)!,
      goalMetRingStart:
          Color.lerp(goalMetRingStart, other.goalMetRingStart, t)!,
      goalMetRingEnd: Color.lerp(goalMetRingEnd, other.goalMetRingEnd, t)!,
    );
  }
}

class ClockyTheme {
  const ClockyTheme._();

  static const tabularFeatures = [FontFeature.tabularFigures()];

  static ThemeData build(ClockyPalette palette) {
    final brightness = palette.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: palette.peachAccent,
      onPrimary: palette.peachAccentInk,
      secondary: palette.lavenderAccent,
      onSecondary: palette.isDark ? const Color(0xFF1F1A30) : Colors.white,
      error: palette.dangerAccent,
      onError: Colors.white,
      surface: palette.canvasMid,
      onSurface: palette.inkPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.canvasTop,
      extensions: [palette],
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          color: palette.inkPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: palette.inkPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: palette.inkPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: palette.inkPrimary,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          color: palette.inkSecondary,
        ),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: palette.inkPrimary,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.isDark
            ? const Color(0xFF2B2542)
            : const Color(0xFFFCF6F2),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.isDark
            ? const Color(0xFF2D2745)
            : const Color(0xFFFCF6F2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.peachAccentInk;
          }
          return palette.inkSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.peachAccent;
          }
          return palette.ringTrack;
        }),
      ),
    );
  }
}
