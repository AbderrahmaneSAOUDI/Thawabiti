import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../preferences/display_preferences.dart';

const thawabitiEmeraldSeed = Color(0xFF008B68);

/// Visual tokens for Full Glass, Reduced Glass and Solid modes (SDD-04-J/N/O).
@immutable
final class GlassTheme extends ThemeExtension<GlassTheme> {
  const GlassTheme({
    required this.level,
    required this.blurSigma,
    required this.surfaceColor,
    required this.borderColor,
    required this.highlightColor,
    required this.borderRadius,
    required this.backdropColors,
  });

  final GlassLevel level;
  final double blurSigma;
  final Color surfaceColor;
  final Color borderColor;
  final Color highlightColor;
  final BorderRadius borderRadius;
  final List<Color> backdropColors;

  bool get usesBlur => level != GlassLevel.solid && blurSigma > 0;

  static GlassTheme from({
    required Brightness brightness,
    required GlassLevel level,
  }) {
    final radius = BorderRadius.circular(20);
    if (brightness == Brightness.dark) {
      return switch (level) {
        GlassLevel.full => GlassTheme(
          level: level,
          blurSigma: 16,
          surfaceColor: const Color(0xB3132621),
          borderColor: const Color(0x40A7F3D0),
          highlightColor: const Color(0x24A7F3D0),
          borderRadius: radius,
          backdropColors: const [
            Color(0xFF071310),
            Color(0xFF0E211C),
            Color(0xFF07120F),
          ],
        ),
        GlassLevel.reduced => GlassTheme(
          level: level,
          blurSigma: 6,
          surfaceColor: const Color(0xD9132621),
          borderColor: const Color(0x33A7F3D0),
          highlightColor: const Color(0x14A7F3D0),
          borderRadius: radius,
          backdropColors: const [
            Color(0xFF081411),
            Color(0xFF0D1D19),
            Color(0xFF081411),
          ],
        ),
        GlassLevel.solid => GlassTheme(
          level: level,
          blurSigma: 0,
          surfaceColor: const Color(0xFF142420),
          borderColor: const Color(0x2EA7F3D0),
          highlightColor: Colors.transparent,
          borderRadius: radius,
          backdropColors: const [Color(0xFF0C1714), Color(0xFF0C1714)],
        ),
      };
    }
    return switch (level) {
      GlassLevel.full => GlassTheme(
        level: level,
        blurSigma: 16,
        surfaceColor: const Color(0xC2FFFFFF),
        borderColor: const Color(0x99FFFFFF),
        highlightColor: const Color(0x52FFFFFF),
        borderRadius: radius,
        backdropColors: const [
          Color(0xFFE4F4EE),
          Color(0xFFF4FAF8),
          Color(0xFFDCEDE7),
        ],
      ),
      GlassLevel.reduced => GlassTheme(
        level: level,
        blurSigma: 6,
        surfaceColor: const Color(0xE0FFFFFF),
        borderColor: const Color(0x52006B51),
        highlightColor: const Color(0x2BFFFFFF),
        borderRadius: radius,
        backdropColors: const [
          Color(0xFFEAF6F1),
          Color(0xFFF5FAF8),
          Color(0xFFE6F2EE),
        ],
      ),
      GlassLevel.solid => GlassTheme(
        level: level,
        blurSigma: 0,
        surfaceColor: const Color(0xFFFFFFFF),
        borderColor: const Color(0x29004A42),
        highlightColor: Colors.transparent,
        borderRadius: radius,
        backdropColors: const [Color(0xFFF3F8F6), Color(0xFFF3F8F6)],
      ),
    };
  }

  static GlassTheme of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<GlassTheme>() ??
        GlassTheme.from(brightness: theme.brightness, level: GlassLevel.solid);
  }

  @override
  GlassTheme copyWith({
    GlassLevel? level,
    double? blurSigma,
    Color? surfaceColor,
    Color? borderColor,
    Color? highlightColor,
    BorderRadius? borderRadius,
    List<Color>? backdropColors,
  }) => GlassTheme(
    level: level ?? this.level,
    blurSigma: blurSigma ?? this.blurSigma,
    surfaceColor: surfaceColor ?? this.surfaceColor,
    borderColor: borderColor ?? this.borderColor,
    highlightColor: highlightColor ?? this.highlightColor,
    borderRadius: borderRadius ?? this.borderRadius,
    backdropColors: backdropColors ?? this.backdropColors,
  );

  @override
  GlassTheme lerp(ThemeExtension<GlassTheme>? other, double t) {
    if (other is! GlassTheme) return this;
    final fromStart = backdropColors.first;
    final fromEnd = backdropColors.last;
    final toStart = other.backdropColors.first;
    final toEnd = other.backdropColors.last;
    return GlassTheme(
      level: t < 0.5 ? level : other.level,
      blurSigma: lerpDouble(blurSigma, other.blurSigma, t) ?? blurSigma,
      surfaceColor: Color.lerp(surfaceColor, other.surfaceColor, t)!,
      borderColor: Color.lerp(borderColor, other.borderColor, t)!,
      highlightColor: Color.lerp(highlightColor, other.highlightColor, t)!,
      borderRadius: BorderRadius.lerp(borderRadius, other.borderRadius, t)!,
      backdropColors: [
        Color.lerp(fromStart, toStart, t)!,
        Color.lerp(fromEnd, toEnd, t)!,
      ],
    );
  }
}

/// Shared Material 3 theme configured with the selected Liquid Glass level.
ThemeData buildThawabitiTheme({
  required Brightness brightness,
  required GlassLevel glass,
  String language = 'ar',
}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: thawabitiEmeraldSeed,
    brightness: brightness,
  );
  final tokens = GlassTheme.from(brightness: brightness, level: glass);
  final primaryFont = language == 'en' ? 'NotoSans' : 'NotoSansArabic';
  final fallbackFonts = language == 'en'
      ? const ['NotoSansArabic']
      : const ['NotoSans'];
  final dialogColor = brightness == Brightness.dark
      ? (glass == GlassLevel.solid
            ? const Color(0xFF142420)
            : const Color(0xF2142420))
      : (glass == GlassLevel.solid
            ? const Color(0xFFFFFFFF)
            : const Color(0xF2FFFFFF));
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: primaryFont,
    fontFamilyFallback: fallbackFonts,
    colorScheme: scheme,
    extensions: [tokens],
    cardTheme: CardThemeData(
      color: tokens.surfaceColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: tokens.borderRadius,
        side: BorderSide(color: tokens.borderColor),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: dialogColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dialogColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
  );
}
