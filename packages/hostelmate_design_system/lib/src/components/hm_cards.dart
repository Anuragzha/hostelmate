import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../icons/app_icon_registry.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

class HmCard extends StatelessWidget {
  const HmCard({
    super.key,
    required this.child,
    this.padding = HmSpacing.cardPadding,
    this.color = HmColors.surface,
    this.borderColor = HmColors.border,
    this.onTap,
    this.radius = HmSpacing.cardRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
      ),
      padding: padding,
      child: child,
    );

    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: box,
      ),
    );
  }
}

/// Deep teal hero banner card anchored to Board 01 Room card, Board 05 Community, Board 06 Kitchen.
class HmHeroBanner extends StatelessWidget {
  const HmHeroBanner({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.lineArtAsset = HmAssets.hostelLineArt,
    this.leading,
    this.trailingWidth = 150,
    this.onTap,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final String lineArtAsset;
  final Widget? leading;
  final double trailingWidth;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HmColors.primary,
      borderRadius: BorderRadius.circular(HmSpacing.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(HmSpacing.cardRadius),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(HmSpacing.cardRadius),
          child: Stack(
            children: [
              Positioned(
                right: 4,
                bottom: 0,
                child: IgnorePointer(
                  child: SvgPicture.asset(
                    lineArtAsset,
                    width: trailingWidth,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    if (leading != null) ...[
                      leading!,
                      const SizedBox(width: 14),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (eyebrow != null) ...[
                            Text(
                              eyebrow!,
                              style: HmTypography.base(
                                size: 12,
                                weight: FontWeight.w500,
                                color: HmColors.primarySoft,
                              ),
                            ),
                            const SizedBox(height: 2),
                          ],
                          Text(
                            title,
                            style: HmTypography.base(
                              size: 22,
                              weight: FontWeight.w700,
                              color: HmColors.textOnPrimary,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              subtitle!,
                              style: HmTypography.base(
                                size: 13,
                                weight: FontWeight.w400,
                                color: HmColors.primarySoft,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 56),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Square mint quick-action tile anchored to Board 01 / 04 / 05 / 06 / 07.
class HmQuickActionTile extends StatelessWidget {
  const HmQuickActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.backgroundColor = HmColors.primarySoft,
    this.iconColor = HmColors.primary,
    this.compact = false,
  });

  final HmIcon icon;
  final String label;
  final VoidCallback onTap;
  final Color backgroundColor;
  final Color iconColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(HmSpacing.tileRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(HmSpacing.tileRadius),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: HmSpacing.minTouchTarget,
              minWidth: HmSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 8,
                vertical: compact ? 10 : 12,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  HmSvgIcon(icon, size: compact ? 22 : 24, color: iconColor),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: HmTypography.base(
                      size: 12,
                      weight: FontWeight.w600,
                      color: HmColors.textPrimary,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HmStatCard extends StatelessWidget {
  const HmStatCard({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    this.icon,
    this.accentColor = HmColors.primary,
    this.backgroundColor = HmColors.surface,
    this.iconBackgroundColor = HmColors.primarySoft,
  });

  final String label;
  final String value;
  final String? subtitle;
  final HmIcon? icon;
  final Color accentColor;
  final Color backgroundColor;
  final Color iconBackgroundColor;

  @override
  Widget build(BuildContext context) {
    return HmCard(
      color: backgroundColor,
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconBackgroundColor,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: HmSvgIcon(icon!, size: 22, color: accentColor),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: HmTypography.base(
                    size: 12,
                    weight: FontWeight.w500,
                    color: HmColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: HmTypography.base(
                    size: 22,
                    weight: FontWeight.w700,
                    color: HmColors.textPrimary,
                    tabular: true,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: HmTypography.base(
                      size: 12,
                      color: HmColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HmListRow extends StatelessWidget {
  const HmListRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconBackgroundColor = HmColors.primarySoft,
    this.iconColor = HmColors.primary,
    this.titleColor = HmColors.textPrimary,
  });

  final HmIcon icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color iconBackgroundColor;
  final Color iconColor;
  final Color titleColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(HmSpacing.inputRadius),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: HmSpacing.minTouchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBackgroundColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: HmSvgIcon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: HmTypography.base(
                        size: 14,
                        weight: FontWeight.w600,
                        color: titleColor,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: HmTypography.base(
                          size: 12,
                          color: HmColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null)
                trailing!
              else if (onTap != null)
                const HmSvgIcon(
                  HmIcon.chevronRight,
                  size: 18,
                  color: HmColors.textMuted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
