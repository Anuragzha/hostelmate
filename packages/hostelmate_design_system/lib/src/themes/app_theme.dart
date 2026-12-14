import 'package:flutter/material.dart';
import '../icons/app_icon_registry.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

abstract final class HmTheme {
  static ThemeData light() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: HmColors.primary,
      onPrimary: HmColors.textOnPrimary,
      primaryContainer: HmColors.primarySoft,
      onPrimaryContainer: HmColors.primaryDark,
      secondary: HmColors.primaryDark,
      onSecondary: HmColors.textOnPrimary,
      secondaryContainer: HmColors.primarySoft,
      onSecondaryContainer: HmColors.primaryDark,
      tertiary: HmColors.amber,
      onTertiary: HmColors.textPrimary,
      tertiaryContainer: HmColors.amberSoft,
      onTertiaryContainer: HmColors.amberText,
      error: HmColors.error,
      onError: HmColors.textOnPrimary,
      errorContainer: HmColors.errorSoft,
      onErrorContainer: HmColors.errorText,
      surface: HmColors.surface,
      onSurface: HmColors.textPrimary,
      onSurfaceVariant: HmColors.textSecondary,
      outline: HmColors.borderStrong,
      outlineVariant: HmColors.border,
      surfaceContainerLowest: HmColors.surface,
      surfaceContainerLow: HmColors.background,
      surfaceContainer: HmColors.surfaceMuted,
      surfaceContainerHigh: HmColors.surfaceMuted,
      surfaceContainerHighest: HmColors.border,
      inverseSurface: HmColors.textPrimary,
      onInverseSurface: HmColors.surface,
      inversePrimary: HmColors.primarySoft,
      shadow: Color(0x14000000),
      scrim: Color(0x52171B20),
    );

    final textTheme = HmTypography.textTheme();

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: HmColors.background,
      fontFamily: HmTypography.fontFamily,
      textTheme: textTheme,
      splashColor: HmColors.primarySoft.withValues(alpha: 0.45),
      highlightColor: HmColors.primarySoft.withValues(alpha: 0.25),
      hoverColor: HmColors.primarySoft.withValues(alpha: 0.22),
      focusColor: HmColors.primary.withValues(alpha: 0.14),
      dividerColor: HmColors.border,
      dividerTheme: const DividerThemeData(
        color: HmColors.border,
        thickness: 1,
        space: 1,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: HmColors.primary,
        selectionColor: HmColors.primarySoft,
        selectionHandleColor: HmColors.primary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: HmColors.surface,
        foregroundColor: HmColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: HmTypography.base(
          size: 18,
          weight: FontWeight.w700,
          color: HmColors.textPrimary,
        ),
        shape: const Border(bottom: BorderSide(color: HmColors.border)),
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (context) => const HmSvgIcon(
          HmIcon.arrowLeft,
          size: 20,
          color: HmColors.textPrimary,
        ),
        closeButtonIconBuilder: (context) => const HmSvgIcon(
          HmIcon.close,
          size: 20,
          color: HmColors.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: HmColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HmSpacing.cardRadius),
          side: const BorderSide(color: HmColors.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: HmColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HmSpacing.cardRadius),
        ),
        titleTextStyle: HmTypography.base(
          size: 18,
          weight: FontWeight.w700,
          color: HmColors.textPrimary,
        ),
        contentTextStyle: HmTypography.base(
          size: 14,
          color: HmColors.textSecondary,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: HmColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: HmColors.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: HmColors.primary,
        headerForegroundColor: HmColors.textOnPrimary,
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return HmColors.textOnPrimary;
          }
          if (states.contains(WidgetState.disabled)) {
            return HmColors.textMuted;
          }
          return HmColors.textPrimary;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return HmColors.primary;
          return null;
        }),
        todayForegroundColor: const WidgetStatePropertyAll(HmColors.primary),
        todayBorder: const BorderSide(color: HmColors.primary),
        rangeSelectionBackgroundColor: HmColors.primarySoft,
      ),
      timePickerTheme: const TimePickerThemeData(
        backgroundColor: HmColors.surface,
        hourMinuteColor: HmColors.primarySoft,
        hourMinuteTextColor: HmColors.primaryDark,
        dialBackgroundColor: HmColors.surfaceMuted,
        dialHandColor: HmColors.primary,
        dialTextColor: HmColors.textPrimary,
        entryModeIconColor: HmColors.primary,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return HmColors.textOnPrimary;
          }
          return HmColors.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return HmColors.primary;
          return HmColors.surfaceMuted;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return HmColors.primary;
          return HmColors.borderStrong;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return HmColors.primary;
          return HmColors.surface;
        }),
        checkColor: const WidgetStatePropertyAll(HmColors.textOnPrimary),
        side: const BorderSide(color: HmColors.borderStrong, width: 1.5),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return HmColors.primary;
          return HmColors.textMuted;
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: HmColors.primary,
          foregroundColor: HmColors.textOnPrimary,
          disabledBackgroundColor: HmColors.borderStrong,
          disabledForegroundColor: HmColors.textSecondary,
          minimumSize: const Size(0, HmSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          elevation: 0,
          textStyle: HmTypography.base(
            size: 14,
            weight: FontWeight.w600,
            color: HmColors.textOnPrimary,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(HmSpacing.inputRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: HmColors.primary,
          backgroundColor: HmColors.surface,
          disabledForegroundColor: HmColors.textMuted,
          minimumSize: const Size(0, HmSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: const BorderSide(color: HmColors.primary, width: 1.25),
          textStyle: HmTypography.base(
            size: 14,
            weight: FontWeight.w600,
            color: HmColors.primary,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(HmSpacing.inputRadius),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: HmColors.primary,
          minimumSize: const Size(
            HmSpacing.minTouchTarget,
            HmSpacing.minTouchTarget,
          ),
          textStyle: HmTypography.base(
            size: 14,
            weight: FontWeight.w600,
            color: HmColors.primary,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: HmColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        hintStyle: HmTypography.base(size: 14, color: HmColors.textMuted),
        labelStyle: HmTypography.base(
          size: 13,
          weight: FontWeight.w600,
          color: HmColors.textPrimary,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(HmSpacing.inputRadius),
          borderSide: const BorderSide(color: HmColors.borderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(HmSpacing.inputRadius),
          borderSide: const BorderSide(color: HmColors.borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(HmSpacing.inputRadius),
          borderSide: const BorderSide(color: HmColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(HmSpacing.inputRadius),
          borderSide: const BorderSide(color: HmColors.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(HmSpacing.inputRadius),
          borderSide: const BorderSide(color: HmColors.error, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: HmColors.textPrimary,
        contentTextStyle: HmTypography.base(size: 14, color: HmColors.surface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HmSpacing.inputRadius),
        ),
      ),
    );
  }
}
