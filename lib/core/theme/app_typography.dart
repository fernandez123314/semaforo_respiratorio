import 'package:flutter/material.dart';

/// Typography derived from a single, locally bundled type family.
abstract final class AppTypography {
  static const String fontFamily = 'PlusJakartaSans';

  static TextTheme build(ColorScheme scheme) {
    final Color color = scheme.onSurface;

    return TextTheme(
      displayLarge: _style(
        size: 34,
        weight: FontWeight.w800,
        height: 1.18,
        color: color,
        letterSpacing: -0.8,
      ),
      displayMedium: _style(
        size: 30,
        weight: FontWeight.w800,
        height: 1.2,
        color: color,
        letterSpacing: -0.6,
      ),
      displaySmall: _style(
        size: 26,
        weight: FontWeight.w700,
        height: 1.22,
        color: color,
        letterSpacing: -0.4,
      ),
      headlineLarge: _style(
        size: 26,
        weight: FontWeight.w700,
        height: 1.24,
        color: color,
        letterSpacing: -0.4,
      ),
      headlineMedium: _style(
        size: 22,
        weight: FontWeight.w700,
        height: 1.28,
        color: color,
        letterSpacing: -0.3,
      ),
      headlineSmall: _style(
        size: 20,
        weight: FontWeight.w700,
        height: 1.3,
        color: color,
        letterSpacing: -0.2,
      ),
      titleLarge: _style(
        size: 20,
        weight: FontWeight.w700,
        height: 1.32,
        color: color,
        letterSpacing: -0.2,
      ),
      titleMedium: _style(
        size: 16,
        weight: FontWeight.w600,
        height: 1.35,
        color: color,
      ),
      titleSmall: _style(
        size: 14,
        weight: FontWeight.w600,
        height: 1.4,
        color: color,
      ),
      bodyLarge: _style(
        size: 16,
        weight: FontWeight.w400,
        height: 1.55,
        color: color,
      ),
      bodyMedium: _style(
        size: 14,
        weight: FontWeight.w400,
        height: 1.55,
        color: color,
      ),
      bodySmall: _style(
        size: 12,
        weight: FontWeight.w400,
        height: 1.5,
        color: color,
      ),
      labelLarge: _style(
        size: 14,
        weight: FontWeight.w600,
        height: 1.4,
        color: color,
      ),
      labelMedium: _style(
        size: 12,
        weight: FontWeight.w600,
        height: 1.35,
        color: color,
      ),
      labelSmall: _style(
        size: 11,
        weight: FontWeight.w600,
        height: 1.3,
        color: color,
        letterSpacing: 0.2,
      ),
    ).apply(fontFamily: fontFamily);
  }

  static TextStyle _style({
    required double size,
    required FontWeight weight,
    required double height,
    required Color color,
    double letterSpacing = 0,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: weight,
      height: height,
      color: color,
      letterSpacing: letterSpacing,
    );
  }
}
