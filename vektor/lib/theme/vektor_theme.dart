import 'package:flutter/material.dart';

/// Flat, high-contrast Swiss-utility / modern textbook theme for Vektor.
///
/// Palette:
///   Page Background: #FFFFFF
///   Subtle Input Fill: #F4F4F5
///   Hairline Borders: #E4E4E7
///   Primary Ink: #141414
///   Secondary Ink: #52525B
///   Signature Accent: Vermilion #D9480F
///   Offline Dot: #16A34A
class VektorTheme {
  VektorTheme._();

  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF4F4F5);
  static const Color border = Color(0xFFE4E4E7);
  static const Color primaryText = Color(0xFF141414);
  static const Color secondaryText = Color(0xFF52525B);

  static const Color vermilion = Color(0xFFD9480F);
  static const Color gridSubtle = Color(0xFFECECEF);
  static const Color bannerBg = Color(0xFFFAFAFA);

  // Kept for compatibility with active simulation panels.
  static const Color cobalt = vermilion;
  static const Color cobaltTint = surfaceMuted;
  static const Color orange = vermilion;
  static const Color orangeTint = surfaceMuted;
  static const Color emerald = Color(0xFF059669);
  static const Color emeraldTint = Color(0xFFECFDF5);

  static const Color offlineDot = Color(0xFF16A34A);
  static const Color offlineBg = Color(0xFFDCFCE7);
  static const Color offlineText = Color(0xFF15803D);

  static const BoxShadow cardShadow = BoxShadow(
    color: Color(0x0A000000),
    blurRadius: 10,
    offset: Offset(0, 2),
  );

  static const String mono = 'monospace';

  static TextStyle monoText({
    double size = 14,
    Color color = primaryText,
    FontWeight weight = FontWeight.normal,
    FontStyle fontStyle = FontStyle.normal,
    double height = 1.3,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: mono,
      fontSize: size,
      color: color,
      fontWeight: weight,
      fontStyle: fontStyle,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle bodyText({
    double size = 15,
    Color color = primaryText,
    FontWeight weight = FontWeight.normal,
    double height = 1.45,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontSize: size,
      color: color,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle mutedText({
    double size = 14,
    Color color = secondaryText,
    FontWeight weight = FontWeight.normal,
    double height = 1.45,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontSize: size,
      color: color,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static ThemeData lightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: background,
      cardColor: surface,
      dividerColor: border,
      primaryColor: primaryText,
      splashFactory: InkRipple.splashFactory,
      colorScheme: const ColorScheme.light(
        surface: surface,
        primary: primaryText,
        secondary: vermilion,
        tertiary: emerald,
        onPrimary: Colors.white,
        onSurface: primaryText,
        outline: border,
        surfaceTint: Colors.transparent,
      ),
      textTheme: const TextTheme(
        displayMedium: TextStyle(color: primaryText, fontWeight: FontWeight.w700, letterSpacing: -0.5),
        titleLarge: TextStyle(color: primaryText, fontWeight: FontWeight.w700),
        bodyLarge: TextStyle(color: primaryText, fontSize: 15, height: 1.45),
        bodyMedium: TextStyle(color: secondaryText, fontSize: 14, height: 1.45),
        labelLarge: TextStyle(color: primaryText, fontSize: 14, fontWeight: FontWeight.w600),
      ),
      dividerTheme: const DividerThemeData(color: border, space: 1, thickness: 1),
    );
  }

  static ThemeData darkTheme() => lightTheme();

  static Color engineColor(String engineLabel) {
    switch (engineLabel) {
      case '3D Physics':
        return vermilion;
      case '2D Derivative':
        return emerald;
      case '2D Polynomial':
        return primaryText;
      default:
        return secondaryText;
    }
  }
}
