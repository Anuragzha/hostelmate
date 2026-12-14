import 'package:flutter/material.dart';
import '../icons/app_icon_registry.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';

enum HmStepState { completed, active, pending }

class HmTimelineStep {
  const HmTimelineStep({
    required this.title,
    required this.state,
    this.subtitle,
    this.timestamp,
    this.icon,
  });

  final String title;
  final HmStepState state;
  final String? subtitle;
  final String? timestamp;
  final HmIcon? icon;
}

class HmVerticalTimeline extends StatelessWidget {
  const HmVerticalTimeline({super.key, required this.steps});

  final List<HmTimelineStep> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          _VerticalStepRow(step: steps[i], isLast: i == steps.length - 1),
      ],
    );
  }
}

class _VerticalStepRow extends StatelessWidget {
  const _VerticalStepRow({required this.step, required this.isLast});

  final HmTimelineStep step;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final isDone = step.state == HmStepState.completed;
    final isActive = step.state == HmStepState.active;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDone ? HmColors.primary : HmColors.surface,
                    border: Border.all(
                      color: isDone || isActive
                          ? HmColors.primary
                          : HmColors.borderStrong,
                      width: isActive ? 2.5 : 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: isDone
                      ? const HmSvgIcon(
                          HmIcon.check,
                          size: 13,
                          color: HmColors.textOnPrimary,
                        )
                      : isActive
                      ? Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: HmColors.primary,
                            shape: BoxShape.circle,
                          ),
                        )
                      : null,
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: isDone ? HmColors.primary : HmColors.borderStrong,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
              padding: step.icon != null
                  ? const EdgeInsets.symmetric(horizontal: 12, vertical: 10)
                  : EdgeInsets.zero,
              decoration: step.icon != null
                  ? BoxDecoration(
                      color: isActive || isDone
                          ? HmColors.primarySoft
                          : HmColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isActive
                            ? HmColors.primarySoftBorder
                            : HmColors.border,
                      ),
                    )
                  : null,
              child: Row(
                children: [
                  if (step.icon != null) ...[
                    HmSvgIcon(
                      step.icon!,
                      size: 20,
                      color: isDone || isActive
                          ? HmColors.primary
                          : HmColors.textMuted,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.title,
                          style: HmTypography.base(
                            size: 14,
                            weight: FontWeight.w600,
                            color: step.state == HmStepState.pending
                                ? HmColors.textSecondary
                                : HmColors.textPrimary,
                          ),
                        ),
                        if (step.timestamp != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            step.timestamp!,
                            style: HmTypography.base(
                              size: 12,
                              color: HmColors.textMuted,
                            ),
                          ),
                        ],
                        if (step.subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            step.subtitle!,
                            style: HmTypography.base(
                              size: 12,
                              color: HmColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HmHorizontalTimeline extends StatelessWidget {
  const HmHorizontalTimeline({super.key, required this.steps});

  final List<HmTimelineStep> steps;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++)
          Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 2,
                        color: i == 0
                            ? Colors.transparent
                            : (steps[i].state != HmStepState.pending
                                  ? HmColors.primary
                                  : HmColors.borderStrong),
                      ),
                    ),
                    _node(steps[i]),
                    Expanded(
                      child: Container(
                        height: 2,
                        color: i == steps.length - 1
                            ? Colors.transparent
                            : (steps[i].state == HmStepState.completed
                                  ? HmColors.primary
                                  : HmColors.borderStrong),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  steps[i].title,
                  textAlign: TextAlign.center,
                  style: HmTypography.base(
                    size: 12,
                    weight: FontWeight.w600,
                    color: HmColors.textPrimary,
                  ),
                ),
                if (steps[i].timestamp != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    steps[i].timestamp!,
                    textAlign: TextAlign.center,
                    style: HmTypography.base(
                      size: 11,
                      color: HmColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _node(HmTimelineStep step) {
    final done = step.state == HmStepState.completed;
    final active = step.state == HmStepState.active;
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done || active ? HmColors.primary : HmColors.surfaceMuted,
        border: Border.all(
          color: done || active ? HmColors.primary : HmColors.borderStrong,
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: step.icon != null && !done
          ? HmSvgIcon(
              step.icon!,
              size: 14,
              color: active ? HmColors.textOnPrimary : HmColors.textMuted,
            )
          : done
          ? const HmSvgIcon(
              HmIcon.check,
              size: 14,
              color: HmColors.textOnPrimary,
            )
          : null,
    );
  }
}
