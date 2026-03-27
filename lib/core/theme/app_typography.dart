import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Savvy Bee typography system v2 – Space Grotesk + Manrope
class AppTypography {
  AppTypography._();

  static TextStyle _display({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    required double letterSpacing,
    Color? color,
  }) {
    return GoogleFonts.spaceGrotesk(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color ?? AppColors.textPrimary,
    );
  }

  static TextStyle _sans({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    required double letterSpacing,
    Color? color,
  }) {
    try {
      return GoogleFonts.manrope(
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
        letterSpacing: letterSpacing,
        color: color ?? AppColors.textPrimary,
      );
    } catch (_) {
      return TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        height: height,
        letterSpacing: letterSpacing,
        color: color ?? AppColors.textPrimary,
      );
    }
  }

  /// Display
  static TextStyle displayLarge = _display(
    fontSize: 57,
    fontWeight: FontWeight.w700,
    height: 1.08,
    letterSpacing: -0.5,
  );

  static TextStyle displayMedium = _display(
    fontSize: 45,
    fontWeight: FontWeight.w700,
    height: 1.1,
    letterSpacing: -0.35,
  );

  static TextStyle displaySmall = _display(
    fontSize: 36,
    fontWeight: FontWeight.w700,
    height: 1.13,
    letterSpacing: -0.2,
  );

  static TextStyle headlineLarge = _display(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.16,
    letterSpacing: -0.1,
  );

  static TextStyle headlineMedium = _display(
    fontSize: 28,
    fontWeight: FontWeight.w600,
    height: 1.18,
    letterSpacing: -0.05,
  );

  static TextStyle headlineSmall = _display(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 1.22,
    letterSpacing: -0.02,
  );

  /// Body / labels
  static TextStyle titleLarge = _sans(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.32,
    letterSpacing: 0,
  );

  static TextStyle titleMedium = _sans(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: 0.05,
  );

  static TextStyle titleSmall = _sans(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.4,
    letterSpacing: 0.04,
  );

  static TextStyle bodyLarge = _sans(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 1.5,
    letterSpacing: 0.08,
  );

  static TextStyle bodyMedium = _sans(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.5,
    letterSpacing: 0.06,
  );

  static TextStyle bodySmall = _sans(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.4,
    letterSpacing: 0.15,
    color: AppColors.textSecondary,
  );

  static TextStyle labelLarge = _sans(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 1.4,
    letterSpacing: 0.15,
  );

  static TextStyle labelMedium = _sans(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.35,
    letterSpacing: 0.25,
  );

  static TextStyle labelSmall = _sans(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0.3,
    color: AppColors.textSecondary,
  );

  /// Dark mode
  static TextStyle displayLargeDark = displayLarge.copyWith(color: AppColors.darkTextPrimary);
  static TextStyle displayMediumDark = displayMedium.copyWith(color: AppColors.darkTextPrimary);
  static TextStyle displaySmallDark = displaySmall.copyWith(color: AppColors.darkTextPrimary);
  static TextStyle bodyLargeDark = bodyLarge.copyWith(color: AppColors.darkTextPrimary);
  static TextStyle bodyMediumDark = bodyMedium.copyWith(color: AppColors.darkTextPrimary);
  static TextStyle bodySmallDark = bodySmall.copyWith(color: AppColors.darkTextSecondary);
}

