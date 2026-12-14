import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../icons/app_icon_registry.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';
import 'hm_buttons.dart';
import 'hm_cards.dart';

class HmEmptyState extends StatelessWidget {
  const HmEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.illustrationAsset = HmAssets.emptyList,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String illustrationAsset;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return HmCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(illustrationAsset, width: 88, height: 88),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: HmTypography.base(
                  size: 16,
                  weight: FontWeight.w700,
                  color: HmColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: HmTypography.base(
                  size: 13,
                  color: HmColors.textSecondary,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 16),
                HmPrimaryButton(
                  label: actionLabel!,
                  onPressed: onAction,
                  fullWidth: false,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class HmLoadingView extends StatelessWidget {
  const HmLoadingView({super.key, this.message = 'Loading...'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: HmColors.primary),
            const SizedBox(height: 12),
            Text(
              message,
              style: HmTypography.base(size: 13, color: HmColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class HmErrorView extends StatelessWidget {
  const HmErrorView({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return HmCard(
      color: HmColors.errorSoft,
      borderColor: const Color(0xFFFECACA),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const HmSvgIcon(
                HmIcon.alertCircle,
                size: 20,
                color: HmColors.errorText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: HmTypography.base(
                    size: 14,
                    weight: FontWeight.w700,
                    color: HmColors.errorText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: HmTypography.base(size: 13, color: HmColors.errorText),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            HmOutlinedButton(
              label: 'Retry',
              onPressed: onRetry,
              fullWidth: false,
              borderColor: HmColors.errorText,
              foregroundColor: HmColors.errorText,
            ),
          ],
        ],
      ),
    );
  }
}

class HmUnavailableBanner extends StatelessWidget {
  const HmUnavailableBanner({
    super.key,
    required this.title,
    required this.message,
    this.isOffline = false,
  });

  final String title;
  final String message;
  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: HmColors.amberSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HmSvgIcon(
            isOffline ? HmIcon.alertTriangle : HmIcon.infoCircle,
            size: 18,
            color: HmColors.amberText,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: HmTypography.base(
                    size: 13,
                    weight: FontWeight.w700,
                    color: HmColors.amberText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: HmTypography.base(size: 12, color: HmColors.amberText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
