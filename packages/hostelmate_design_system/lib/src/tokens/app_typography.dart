import 'package:flutter/material.dart';
import 'app_colors.dart';

abstract final class HmTypography {
  static const String fontFamily = 'Inter';
  static const String fontPackage = 'hostelmate_design_system';

  static TextStyle base({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = HmColors.textPrimary,
    double? height,
    bool tabular = false,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      package: fontPackage,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  static TextTheme textTheme() {
    return TextTheme(
      displaySmall: base(size: 28, weight: FontWeight.w700, height: 1.2),
      headlineMedium: base(size: 24, weight: FontWeight.w700, height: 1.25),
      headlineSmall: base(size: 20, weight: FontWeight.w700, height: 1.3),
      titleLarge: base(size: 18, weight: FontWeight.w600, height: 1.3),
      titleMedium: base(size: 16, weight: FontWeight.w600, height: 1.35),
      titleSmall: base(size: 14, weight: FontWeight.w600, height: 1.35),
      bodyLarge: base(size: 15, weight: FontWeight.w400, height: 1.45),
      bodyMedium: base(
        size: 14,
        weight: FontWeight.w400,
        color: HmColors.textSecondary,
        height: 1.45,
      ),
      bodySmall: base(
        size: 12,
        weight: FontWeight.w400,
        color: HmColors.textMuted,
        height: 1.4,
      ),
      labelLarge: base(size: 14, weight: FontWeight.w600),
      labelMedium: base(size: 12, weight: FontWeight.w600),
      labelSmall: base(
        size: 11,
        weight: FontWeight.w500,
        color: HmColors.textMuted,
      ),
    );
  }
}
