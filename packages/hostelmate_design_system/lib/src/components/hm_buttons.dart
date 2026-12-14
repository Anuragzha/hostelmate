import 'dart:async';
import 'package:flutter/material.dart';
import '../icons/app_icon_registry.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

class HmPrimaryButton extends StatelessWidget {
  const HmPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.fullWidth = true,
    this.backgroundColor = HmColors.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final HmIcon? icon;
  final bool isLoading;
  final bool fullWidth;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final child = ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: HmColors.textOnPrimary,
        disabledBackgroundColor: HmColors.borderStrong,
        disabledForegroundColor: HmColors.textPrimary,
        minimumSize: Size(
          fullWidth ? double.infinity : 0,
          HmSpacing.minTouchTarget,
        ),
      ),
      child: isLoading
          ? Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: HmColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HmTypography.base(
                    size: 14,
                    weight: FontWeight.w600,
                    color: HmColors.textPrimary,
                  ),
                ),
              ],
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  HmSvgIcon(icon!, size: 18, color: HmColors.textOnPrimary),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: HmTypography.base(
                      size: 14,
                      weight: FontWeight.w600,
                      color: HmColors.textOnPrimary,
                    ),
                  ),
                ),
              ],
            ),
    );

    return fullWidth ? SizedBox(width: double.infinity, child: child) : child;
  }
}

class HmOutlinedButton extends StatelessWidget {
  const HmOutlinedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.fullWidth = true,
    this.borderColor = HmColors.primary,
    this.foregroundColor = HmColors.primary,
  });

  final String label;
  final VoidCallback? onPressed;
  final HmIcon? icon;
  final bool fullWidth;
  final Color borderColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    final child = OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: foregroundColor,
        side: BorderSide(color: borderColor, width: 1.25),
        minimumSize: Size(
          fullWidth ? double.infinity : 0,
          HmSpacing.minTouchTarget,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            HmSvgIcon(icon!, size: 18, color: foregroundColor),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HmTypography.base(
                size: 14,
                weight: FontWeight.w600,
                color: foregroundColor,
              ),
            ),
          ),
        ],
      ),
    );
    return fullWidth ? SizedBox(width: double.infinity, child: child) : child;
  }
}

/// 3-second hold-to-alert emergency button matching Board 13.
/// Never fakes alert delivery: parent provides async [onTriggered] reflecting real server state.
class HmHoldToAlertButton extends StatefulWidget {
  const HmHoldToAlertButton({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTriggered,
    this.holdDuration = const Duration(seconds: 3),
    this.isSending = false,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTriggered;
  final Duration holdDuration;
  final bool isSending;

  @override
  State<HmHoldToAlertButton> createState() => _HmHoldToAlertButtonState();
}

class _HmHoldToAlertButtonState extends State<HmHoldToAlertButton> {
  Timer? _timer;
  double _progress = 0;

  void _startHold() {
    if (widget.isSending) return;
    _timer?.cancel();
    const tick = Duration(milliseconds: 50);
    final totalTicks = widget.holdDuration.inMilliseconds / tick.inMilliseconds;
    var count = 0;
    setState(() => _progress = 0.02);
    _timer = Timer.periodic(tick, (t) {
      count++;
      if (!mounted) {
        t.cancel();
        return;
      }
      final next = (count / totalTicks).clamp(0.0, 1.0);
      setState(() => _progress = next);
      if (next >= 1.0) {
        t.cancel();
        setState(() => _progress = 0);
        widget.onTriggered();
      }
    });
  }

  void _cancelHold() {
    _timer?.cancel();
    if (_progress > 0 && mounted) {
      setState(() => _progress = 0);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${widget.title}. ${widget.subtitle}',
      child: GestureDetector(
        onTapDown: (_) => _startHold(),
        onTapUp: (_) => _cancelHold(),
        onTapCancel: _cancelHold,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(HmSpacing.cardRadius),
          child: Stack(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: HmColors.amber,
                  borderRadius: BorderRadius.circular(HmSpacing.cardRadius),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.isSending)
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: HmColors.textPrimary,
                            ),
                          )
                        else
                          const HmSvgIcon(
                            HmIcon.alertTriangle,
                            size: 22,
                            color: HmColors.textPrimary,
                          ),
                        const SizedBox(width: 8),
                        Text(
                          widget.isSending ? 'Sending Alert...' : widget.title,
                          style: HmTypography.base(
                            size: 18,
                            weight: FontWeight.w700,
                            color: HmColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.subtitle,
                      textAlign: TextAlign.center,
                      style: HmTypography.base(
                        size: 12,
                        weight: FontWeight.w500,
                        color: HmColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              if (_progress > 0)
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: _progress,
                      child: Container(
                        color: HmColors.textPrimary.withValues(alpha: 0.16),
                      ),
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
