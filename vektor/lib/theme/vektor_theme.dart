library vektor_theme;

import 'package:flutter/material.dart';

/// Dark scientific workbench theme for Vektor (Linear / Desmos dark mode inspired).
///
/// Palette:
///   Background: #0A0B0E
///   Elevated surface / cards: #111318
///   Borders: #1F242D
///   Primary text: #F3F4F6
///   Secondary muted text: #9CA3AF
///   Accent 1 (Primary actions / 3D): Amber #F59E0B
///   Accent 2 (Active controls / 2D): Cobalt #3B82F6
///   Accent 3 (Offline / success): Emerald #10B981
///
/// Typography: system sans-serif for UI; monospace for ALL physics numbers,
/// equations, slider readouts, and metrics. No google_fonts — 100% offline.
class VektorTheme {
  VektorTheme._();

  static const Color background = Color(0xFF0A0B0E);
  static const Color surface = Color(0xFF111318);
  static const Color border = Color(0xFF1F242D);
  static const Color primaryText = Color(0xFFF3F4F6);
  static const Color secondaryText = Color(0xFF9CA3AF);
  static const Color accent1 = Color(0xFFF59E0B); // amber — primary actions / 3D
  static const Color accent2 = Color(0xFF3B82F6); // cobalt — active controls / 2D
  static const Color accent3 = Color(0xFF10B981); // emerald — offline / success

  /// Monospace family for physics numbers, equations, slider readouts, metrics.
  static const String mono = 'monospace';

  static TextStyle monoText({
    double size = 14,
    Color color = primaryText,
    FontWeight weight = FontWeight.normal,
    FontStyle fontStyle = FontStyle.normal,
    double height = 1.25,
  }) {
    return TextStyle(
      fontFamily: mono,
      fontSize: size,
      color: color,
      fontWeight: weight,
      fontStyle: fontStyle,
      height: height,
    );
  }

  static TextStyle bodyText({double size = 15, Color color = primaryText, FontWeight weight = FontWeight.normal}) {
    return TextStyle(fontSize: size, color: color, fontWeight: weight, height: 1.5);
  }

  static TextStyle mutedText({double size = 13, Color color = secondaryText}) {
    return TextStyle(fontSize: size, color: color, height: 1.5);
  }

  static ThemeData darkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      cardColor: surface,
      dividerColor: border,
      primaryColor: accent1,
      indicatorColor: accent1,
      colorScheme: const ColorScheme.dark(
        background: background,
        surface: surface,
        primary: accent1,
        secondary: accent2,
        tertiary: accent3,
        onPrimary: background,
        onSurface: primaryText,
        onBackground: primaryText,
        outline: border,
        surfaceTint: Colors.transparent,
      ),
      textTheme: const TextTheme(
        displayMedium: TextStyle(color: primaryText, fontWeight: FontWeight.w600, letterSpacing: 0.4),
        titleLarge: TextStyle(color: primaryText, fontWeight: FontWeight.w600, letterSpacing: 0.6),
        bodyLarge: TextStyle(color: primaryText, fontSize: 15, height: 1.5),
        bodyMedium: TextStyle(color: secondaryText, fontSize: 13.5, height: 1.5),
        labelLarge: TextStyle(color: primaryText, fontSize: 13, fontWeight: FontWeight.w500),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        filled: true,
        fillColor: surface,
        hintStyle: mutedText(size: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: accent1, width: 1.4),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent1,
          foregroundColor: background,
          minimumSize: const Size(double.infinity, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: TextStyle(
            fontFamily: mono,
            fontSize: 13,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(color: border, space: 1),
    );
  }

  /// Color-coded engine pill colors used by the history drawer.
  static Color engineColor(String engineLabel) {
    switch (engineLabel) {
      case '3D Physics':
        return accent1;
      case '2D Derivative':
        return accent2;
      case '2D Polynomial':
        return accent3;
      default:
        return secondaryText;
    }
  }
}
