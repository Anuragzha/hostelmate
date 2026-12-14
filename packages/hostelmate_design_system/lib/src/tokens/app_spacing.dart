import 'package:flutter/widgets.dart';

/// 4-point spacing grid, 16pt phone margins, 12pt card radius, 48pt touch target.
abstract final class HmSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;

  static const double phoneMargin = 16;
  static const double desktopPadding = 24;
  static const double cardRadius = 12;
  static const double tileRadius = 12;
  static const double inputRadius = 10;
  static const double pillRadius = 999;
  static const double minTouchTarget = 48;

  static const double mobileBreakpoint = 600;
  static const double tabletBreakpoint = 900;
  static const double desktopSidebarBreakpoint = 1100;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: phoneMargin,
    vertical: md,
  );

  static const EdgeInsets cardPadding = EdgeInsets.all(md);
}
