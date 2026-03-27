import 'package:flutter/material.dart';

/// Savvy Bee 2.0 palette
/// Inspired by modern wealth/goal coaching apps (mint, teal, amber, deep navy)
class AppColors {
  AppColors._();

  /// Brand core
  static const Color brandPrimary = Color(0xFF0066FF); // electric cobalt
  static const Color brandPrimaryDark = Color(0xFF0046B2);
  static const Color brandMint = Color(0xFF00C6AE);
  static const Color brandEmerald = Color(0xFF00A779);
  static const Color brandAmber = Color(0xFFFFB648);
  static const Color brandCoral = Color(0xFFFF8576);
  static const Color brandLilac = Color(0xFF8B5CF6);

  /// Legacy alias (to avoid breaking existing code references)
  static const Color gold = brandAmber;
  static const Color goldLight = Color(0xFFFFD89B);
  static const Color goldDark = Color(0xFFD18C1F);
  static const Color charcoal = Color(0xFF0F172A);
  static const Color charcoalDark = Color(0xFF0B1120);
  static const Color charcoalLight = Color(0xFF1E293B);

  /// Neutral surfaces
  static const Color neutral900 = Color(0xFF0F172A);
  static const Color neutral800 = Color(0xFF1E293B);
  static const Color neutral700 = Color(0xFF334155);
  static const Color neutral600 = Color(0xFF475569);
  static const Color neutral500 = Color(0xFF64748B);
  static const Color neutral400 = Color(0xFF94A3B8);
  static const Color neutral300 = Color(0xFFCBD5F5);
  static const Color neutral200 = Color(0xFFE2E8F0);
  static const Color neutral100 = Color(0xFFF1F5F9);
  static const Color neutral50 = Color(0xFFF8FAFC);
  static const Color neutral0 = Color(0xFFFFFFFF);

  static const Color offWhite = neutral50;
  static const Color offWhiteDark = Color(0xFFF3F6FC);
  static const Color white = neutral0;

  /// Text
  static const Color textPrimary = neutral900;
  static const Color textSecondary = Color(0xFF5F6C7B);
  static const Color textTertiary = Color(0xFF8B99A7);
  static const Color textInverse = neutral0;

  /// Accent/supporting
  static const Color accentBlue = brandPrimary;
  static const Color accentGreen = brandMint;
  static const Color accentRed = brandCoral;
  static const Color accentPurple = brandLilac;

  /// Surfaces / Cards
  static const Color surfaceHigh = neutral0;
  static const Color surfaceElevated = Color(0xFFFDFDFD);
  static const Color surfaceMuted = neutral100;

  /// Borders / dividers
  static const Color borderLight = Color(0xFFE5E9F0);
  static const Color borderMedium = Color(0xFFCFD6E0);
  static const Color divider = Color(0xFFE9EDF5);

  /// Status colors
  static const Color success = Color(0xFF00B686);
  static const Color warning = Color(0xFFFFB648);
  static const Color error = Color(0xFFFB5858);
  static const Color info = Color(0xFF4F8FF7);

  /// Dark mode tokens
  static const Color darkBackground = Color(0xFF050914);
  static const Color darkSurface = Color(0xFF0E1525);
  static const Color darkSurfaceElevated = Color(0xFF162032);
  static const Color darkTextPrimary = Color(0xFFFDFDFD);
  static const Color darkTextSecondary = Color(0xFFC7CFDA);
  static const Color darkTextTertiary = Color(0xFF8D9BB2);
  static const Color darkBorder = Color(0xFF1F2A3E);

  /// Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [
      Color(0xFF00C6AE),
      Color(0xFF0066FF),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient amberGlowGradient = LinearGradient(
    colors: [
      Color(0xFFFFD07C),
      Color(0xFFFFB648),
    ],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

