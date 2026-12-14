import 'package:flutter/material.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';

enum HmPillTone { primarySoft, success, amber, error, info, neutral }

class HmStatusPill extends StatelessWidget {
  const HmStatusPill({
    super.key,
    required this.label,
    this.tone = HmPillTone.primarySoft,
    this.leading,
    this.compact = false,
  });

  final String label;
  final HmPillTone tone;
  final Widget? leading;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border) = switch (tone) {
      HmPillTone.primarySoft => (
        HmColors.primarySoft,
        HmColors.primaryDark,
        HmColors.primarySoftBorder,
      ),
      HmPillTone.success => (
        HmColors.successSoft,
        HmColors.successText,
        const Color(0xFFBBF7D0),
      ),
      HmPillTone.amber => (
        HmColors.amberSoft,
        HmColors.amberText,
        const Color(0xFFFDE68A),
      ),
      HmPillTone.error => (
        HmColors.errorSoft,
        HmColors.errorText,
        const Color(0xFFFECACA),
      ),
      HmPillTone.info => (
        HmColors.infoSoft,
        HmColors.infoText,
        const Color(0xFFBAE6FD),
      ),
      HmPillTone.neutral => (
        HmColors.surfaceMuted,
        HmColors.textSecondary,
        HmColors.border,
      ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 4)],
          Text(
            label,
            style: HmTypography.base(
              size: compact ? 11 : 12,
              weight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
