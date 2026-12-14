import 'package:flutter/material.dart';

/// HostelMate design tokens anchored to Board 01 and strict non-purple rules.
abstract final class HmColors {
  // Primary brand teal & mint surfaces
  static const Color primary = Color(0xFF00665B);
  static const Color primaryDark = Color(0xFF004D44);
  static const Color primarySoft = Color(0xFFE6F5F1);
  static const Color primarySoftBorder = Color(0xFFBFE3DA);

  // Canvas & surfaces
  static const Color background = Color(0xFFFAFAFA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF3F6F5);
  static const Color border = Color(0xFFE5E9EC);
  static const Color borderStrong = Color(0xFFCBD5E1);

  // Ink hierarchy
  static const Color textPrimary = Color(0xFF171B20);
  static const Color textSecondary = Color(0xFF4A5560);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Semantic statuses (zero purple / violet / lavender)
  static const Color amber = Color(0xFFF59E0B);
  static const Color amberSoft = Color(0xFFFEF3C7);
  static const Color amberText = Color(0xFF92400E);

  static const Color success = Color(0xFF15803D);
  static const Color successSoft = Color(0xFFDCFCE7);
  static const Color successText = Color(0xFF166534);

  static const Color error = Color(0xFFDC2626);
  static const Color errorSoft = Color(0xFFFEE2E2);
  static const Color errorText = Color(0xFF991B1B);

  static const Color info = Color(0xFF0284C7);
  static const Color infoSoft = Color(0xFFE0F2FE);
  static const Color infoText = Color(0xFF075985);
}
