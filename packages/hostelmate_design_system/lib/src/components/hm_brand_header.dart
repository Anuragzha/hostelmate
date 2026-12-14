import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../icons/app_icon_registry.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';
import 'hm_status_pill.dart';

class HmBrandLogo extends StatelessWidget {
  const HmBrandLogo({
    super.key,
    this.iconSize = 28,
    this.fontSize = 20,
    this.inverse = false,
    this.subtitle,
    this.centered = false,
  });

  final double iconSize;
  final double fontSize;
  final bool inverse;
  final String? subtitle;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final textColor = inverse ? HmColors.textOnPrimary : HmColors.textPrimary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: centered
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      children: [
        SvgPicture.asset(
          inverse ? HmAssets.logoMarkInverse : HmAssets.logoMark,
          width: iconSize,
          height: iconSize,
          semanticsLabel: 'HostelMate logo',
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'HostelMate',
              style: HmTypography.base(
                size: fontSize,
                weight: FontWeight.w700,
                color: textColor,
              ),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                style: HmTypography.base(
                  size: 10,
                  weight: FontWeight.w600,
                  color: inverse ? HmColors.primarySoft : HmColors.primary,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class HmTopBrandBar extends StatelessWidget {
  const HmTopBrandBar({
    super.key,
    this.roleBadge,
    this.unreadCount = 0,
    this.onNotificationTap,
    this.leading,
    this.trailing,
  });

  final String? roleBadge;
  final int unreadCount;
  final VoidCallback? onNotificationTap;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: HmColors.surface,
        border: Border(bottom: BorderSide(color: HmColors.border)),
      ),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 4)],
          const HmBrandLogo(iconSize: 24, fontSize: 17),
          if (roleBadge != null) ...[
            const SizedBox(width: 8),
            Container(width: 1, height: 18, color: HmColors.border),
            const SizedBox(width: 8),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: HmStatusPill(
                    label: roleBadge!,
                    tone: HmPillTone.primarySoft,
                    compact: true,
                  ),
                ),
              ),
            ),
          ] else
            const Spacer(),
          const SizedBox(width: 8),
          if (trailing != null) ...[trailing!, const SizedBox(width: 4)],
          if (onNotificationTap != null)
            HmNotificationBellButton(
              unreadCount: unreadCount,
              onPressed: onNotificationTap!,
            ),
        ],
      ),
    );
  }
}

class HmNotificationBellButton extends StatelessWidget {
  const HmNotificationBellButton({
    super.key,
    required this.unreadCount,
    required this.onPressed,
  });

  final int unreadCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: unreadCount > 0
          ? 'Notifications, $unreadCount unread'
          : 'Notifications',
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const HmSvgIcon(
                HmIcon.bell,
                size: 22,
                color: HmColors.textPrimary,
              ),
              if (unreadCount > 0)
                Positioned(
                  top: 10,
                  right: 11,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: HmColors.amber,
                      shape: BoxShape.circle,
                      border: Border.all(color: HmColors.surface, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
