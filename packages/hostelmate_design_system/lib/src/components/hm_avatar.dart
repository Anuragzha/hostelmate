import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../icons/app_icon_registry.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';
import 'hm_smart_image.dart';

/// Displays real uploaded profile photo if present, otherwise user initials or neutral silhouette.
class HmAvatar extends StatelessWidget {
  const HmAvatar({
    super.key,
    required this.fullName,
    this.imageUrl,
    this.size = 44,
    this.showBorder = false,
  });

  final String fullName;
  final String? imageUrl;
  final double size;
  final bool showBorder;

  String get _initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final hasUrl = imageUrl != null && imageUrl!.trim().isNotEmpty;
    final initials = _initials;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: HmColors.primarySoft,
        border: showBorder
            ? Border.all(color: HmColors.surface, width: 2.5)
            : Border.all(color: HmColors.primarySoftBorder),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: hasUrl
          ? HmSmartImage(
              source: imageUrl!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fallback(initials),
            )
          : _fallback(initials),
    );
  }

  Widget _fallback(String initials) {
    if (initials.isNotEmpty) {
      return Text(
        initials,
        style: HmTypography.base(
          size: size * 0.36,
          weight: FontWeight.w700,
          color: HmColors.primaryDark,
        ),
      );
    }
    return SvgPicture.asset(
      HmAssets.avatarSilhouette,
      width: size,
      height: size,
      fit: BoxFit.cover,
    );
  }
}
