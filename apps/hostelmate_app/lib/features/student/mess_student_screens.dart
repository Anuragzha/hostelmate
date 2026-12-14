import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import 'package:intl/intl.dart';
import '../../core/models/mess_models.dart';
import '../../core/providers/app_providers.dart';

final _selectedMessDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

final studentMealsForDateProvider = FutureProvider<List<MealSchedule>>((
  ref,
) async {
  final membership = await ref.watch(currentMembershipProvider.future);
  final hostelId = membership?.hostelId;
  if (hostelId == null || hostelId.isEmpty) return const [];
  final date = ref.watch(_selectedMessDateProvider);
  return ref
      .watch(messRepositoryProvider)
      .fetchMealSchedules(hostelId: hostelId, date: date);
});

/// Anchored to Board 03 Screen 1: Mess Menu & Booking.
class MessMenuScreen extends ConsumerStatefulWidget {
  const MessMenuScreen({super.key});

  @override
  ConsumerState<MessMenuScreen> createState() => _MessMenuScreenState();
}

class _MessMenuScreenState extends ConsumerState<MessMenuScreen> {
  String? _togglingId;
  MealType? _mealFilter; // null = All meals

  Future<void> _toggleBooking(MealSchedule schedule) async {
    setState(() => _togglingId = schedule.id);
    try {
      await ref
          .read(messRepositoryProvider)
          .toggleMealBooking(schedule: schedule);
      ref.invalidate(studentMealsForDateProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _togglingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final membership = ref.watch(currentMembershipProvider).valueOrNull;
    final selectedDate = ref.watch(_selectedMessDateProvider);
    final mealsAsync = ref.watch(studentMealsForDateProvider);
    final today = DateTime.now();
    final startOfWeek = DateTime(today.year, today.month, today.day);
    final days = [
      for (var i = 0; i < 5; i++) startOfWeek.add(Duration(days: i)),
    ];
    final dayNameFmt = DateFormat('EEE');
    final dayNumFmt = DateFormat('d MMM');
    final headerFmt = DateFormat('EEE, d MMM');

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Mess Menu')),
      body: RefreshIndicator(
        color: HmColors.primary,
        onRefresh: () async => ref.invalidate(studentMealsForDateProvider),
        child: ListView(
          padding: HmSpacing.screenPadding,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: HmColors.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: const HmSvgIcon(HmIcon.mess, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mess Menu',
                        style: HmTypography.base(
                          size: 20,
                          weight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        membership?.locationSubtitle ?? 'Dining Hall',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: HmTypography.base(
                          size: 12,
                          color: HmColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _MealFilterDropdown(
                  value: _mealFilter,
                  onChanged: (next) => setState(() => _mealFilter = next),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                for (var i = 0; i < days.length; i++) ...[
                  Expanded(
                    child: _DateChip(
                      dayName: dayNameFmt.format(days[i]),
                      dayDate: dayNumFmt.format(days[i]),
                      active:
                          days[i].year == selectedDate.year &&
                          days[i].month == selectedDate.month &&
                          days[i].day == selectedDate.day,
                      onTap: () =>
                          ref.read(_selectedMessDateProvider.notifier).state =
                              days[i],
                    ),
                  ),
                  if (i < days.length - 1) const SizedBox(width: 6),
                ],
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'Menu for ${headerFmt.format(selectedDate)}',
              style: HmTypography.base(size: 16, weight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            mealsAsync.when(
              loading: () => const HmLoadingView(message: 'Loading menu...'),
              error: (e, _) => HmErrorView(
                title: 'Could not load mess menu',
                message: e.toString(),
                onRetry: () => ref.invalidate(studentMealsForDateProvider),
              ),
              data: (meals) {
                if (meals.isEmpty) {
                  return const HmEmptyState(
                    title: 'Menu not published for this date',
                    message:
                        'When your mess manager publishes Breakfast, Lunch, or Dinner for this date, booking will appear here.',
                    illustrationAsset: HmAssets.emptyMeal,
                  );
                }
                final filteredMeals = _mealFilter == null
                    ? meals
                    : meals.where((m) => m.mealType == _mealFilter).toList();
                if (filteredMeals.isEmpty) {
                  return HmEmptyState(
                    title: 'No ${_mealFilter!.label.toLowerCase()} published',
                    message:
                        'Switch the filter back to All Meals to see other scheduled meals for this date.',
                    illustrationAsset: HmAssets.emptyMeal,
                    actionLabel: 'Show All Meals',
                    onAction: () => setState(() => _mealFilter = null),
                  );
                }
                return Column(
                  children: [
                    for (final meal in filteredMeals) ...[
                      _StudentMealCard(
                        meal: meal,
                        isToggling: _togglingId == meal.id,
                        onToggleBooking: () => _toggleBooking(meal),
                        onFeedback: () =>
                            context.push('/student/mess/feedback', extra: meal),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MealFilterDropdown extends StatelessWidget {
  const _MealFilterDropdown({required this.value, required this.onChanged});

  final MealType? value;
  final ValueChanged<MealType?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: HmColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: HmColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<MealType?>(
          value: value,
          isDense: true,
          dropdownColor: HmColors.surface,
          icon: const Padding(
            padding: EdgeInsets.only(left: 4),
            child: HmSvgIcon(
              HmIcon.chevronDown,
              size: 16,
              color: HmColors.textPrimary,
            ),
          ),
          style: HmTypography.base(
            size: 13,
            weight: FontWeight.w600,
            color: HmColors.textPrimary,
          ),
          items: [
            DropdownMenuItem<MealType?>(
              value: null,
              child: Text(
                'Mess',
                style: HmTypography.base(
                  size: 13,
                  weight: FontWeight.w600,
                  color: HmColors.textPrimary,
                ),
              ),
            ),
            for (final type in MealType.values)
              DropdownMenuItem<MealType?>(
                value: type,
                child: Text(
                  type.label,
                  style: HmTypography.base(
                    size: 13,
                    weight: FontWeight.w600,
                    color: HmColors.textPrimary,
                  ),
                ),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _StudentMealCard extends StatelessWidget {
  const _StudentMealCard({
    required this.meal,
    required this.isToggling,
    required this.onToggleBooking,
    required this.onFeedback,
  });

  final MealSchedule meal;
  final bool isToggling;
  final VoidCallback onToggleBooking;
  final VoidCallback onFeedback;

  @override
  Widget build(BuildContext context) {
    final fallbackMealAsset = HmCatalogAssets.mealPhotoForType(
      meal.mealType.dbValue,
    );

    return HmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HmCatalogImage(
                source: meal.imageUrl,
                fallbackAsset: fallbackMealAsset,
                width: 78,
                height: 78,
                fit: BoxFit.cover,
                borderRadius: 10,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            meal.mealType.label,
                            style: HmTypography.base(
                              size: 16,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        HmStatusPill(
                          label: meal.isBookedByMe ? 'Booked' : 'Not Booked',
                          tone: meal.isBookedByMe
                              ? HmPillTone.success
                              : HmPillTone.amber,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const HmSvgIcon(
                          HmIcon.clock,
                          size: 13,
                          color: HmColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            meal.windowLabel,
                            style: HmTypography.base(
                              size: 12,
                              color: HmColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      meal.itemsSummary,
                      style: HmTypography.base(
                        size: 13,
                        color: HmColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (meal.items.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final dish in meal.items)
                  Container(
                    padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
                    decoration: BoxDecoration(
                      color: HmColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: HmColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        HmCatalogImage(
                          source: meal.customPhotoForItem(dish),
                          fallbackAsset: HmCatalogAssets.dishPhotoForName(dish),
                          width: 22,
                          height: 22,
                          fit: BoxFit.cover,
                          borderRadius: 6,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          dish,
                          style: HmTypography.base(
                            size: 12,
                            weight: FontWeight.w500,
                            color: HmColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: meal.isBookedByMe
                    ? HmOutlinedButton(
                        label: meal.isPastCutoff
                            ? 'Cutoff Passed'
                            : 'Cancel Booking',
                        onPressed: meal.isPastCutoff || isToggling
                            ? null
                            : onToggleBooking,
                      )
                    : HmPrimaryButton(
                        label: meal.isPastCutoff
                            ? 'Booking Closed'
                            : 'Book ${meal.mealType.label}',
                        icon: HmIcon.calendar,
                        isLoading: isToggling,
                        onPressed: meal.isPastCutoff ? null : onToggleBooking,
                      ),
              ),
              const SizedBox(width: 10),
              HmOutlinedButton(
                label: 'Feedback',
                fullWidth: false,
                onPressed: onFeedback,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.dayName,
    required this.dayDate,
    required this.active,
    required this.onTap,
  });

  final String dayName;
  final String dayDate;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? HmColors.primary : HmColors.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? HmColors.primary : HmColors.border,
            ),
          ),
          child: Column(
            children: [
              Text(
                dayName,
                style: HmTypography.base(
                  size: 12,
                  weight: FontWeight.w600,
                  color: active ? HmColors.textOnPrimary : HmColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                dayDate,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: HmTypography.base(
                  size: 11,
                  color: active ? HmColors.primarySoft : HmColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Anchored to Board 03 Screen 2: Meal Feedback.
class MealFeedbackScreen extends ConsumerStatefulWidget {
  const MealFeedbackScreen({super.key, this.schedule});
  final MealSchedule? schedule;

  @override
  ConsumerState<MealFeedbackScreen> createState() => _MealFeedbackScreenState();
}

class _MealFeedbackScreenState extends ConsumerState<MealFeedbackScreen> {
  static const _tags = [
    'Taste',
    'Quantity',
    'Freshness',
    'Hygiene',
    'Variety',
    'On-time Service',
  ];

  int _rating = 4;
  final Set<String> _selectedTags = {'Taste'};
  final _commentCtrl = TextEditingController();
  bool _submitting = false;
  String? _selectedScheduleId;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(MealSchedule sched) async {
    setState(() => _submitting = true);
    try {
      await ref
          .read(messRepositoryProvider)
          .submitMealFeedback(
            scheduleId: sched.id,
            rating: _rating,
            tags: _selectedTags.toList(),
            comment: _commentCtrl.text,
          );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Feedback submitted.')));
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final membership = ref.watch(currentMembershipProvider).valueOrNull;
    final directSchedule = widget.schedule;

    if (directSchedule != null) {
      return _buildFeedbackScaffold(
        context,
        sched: directSchedule,
        locationSubtitle: membership?.locationSubtitle ?? 'Dining Hall',
      );
    }

    final mealsAsync = ref.watch(studentMealsForDateProvider);
    return mealsAsync.when(
      loading: () => Scaffold(
        backgroundColor: HmColors.background,
        appBar: AppBar(title: const Text('Meal Feedback')),
        body: const HmLoadingView(message: 'Loading meal schedule...'),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: HmColors.background,
        appBar: AppBar(title: const Text('Meal Feedback')),
        body: Padding(
          padding: HmSpacing.screenPadding,
          child: HmErrorView(
            title: 'Could not load meals',
            message: e.toString(),
            onRetry: () => ref.invalidate(studentMealsForDateProvider),
          ),
        ),
      ),
      data: (meals) {
        if (meals.isEmpty) {
          return Scaffold(
            backgroundColor: HmColors.background,
            appBar: AppBar(title: const Text('Meal Feedback')),
            body: Padding(
              padding: HmSpacing.screenPadding,
              child: HmEmptyState(
                title: 'Select a meal first',
                message:
                    'Open a published meal from the Mess Menu to submit feedback.',
                illustrationAsset: HmAssets.emptyMeal,
                actionLabel: 'Open Mess Menu',
                onAction: () => context.go('/student/mess'),
              ),
            ),
          );
        }
        final activeSched = meals.firstWhere(
          (m) => m.id == _selectedScheduleId,
          orElse: () => meals.last,
        );
        return _buildFeedbackScaffold(
          context,
          sched: activeSched,
          availableMeals: meals,
          locationSubtitle: membership?.locationSubtitle ?? 'Dining Hall',
        );
      },
    );
  }

  Widget _buildFeedbackScaffold(
    BuildContext context, {
    required MealSchedule sched,
    required String locationSubtitle,
    List<MealSchedule>? availableMeals,
  }) {
    final dateFmt = DateFormat('EEE, d MMM');
    final fallbackMealAsset = HmCatalogAssets.mealPhotoForType(
      sched.mealType.dbValue,
    );

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Meal Feedback')),
      body: ListView(
        padding: HmSpacing.screenPadding,
        children: [
          if (availableMeals != null && availableMeals.length > 1) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in availableMeals)
                  ChoiceChip(
                    selected: m.id == sched.id,
                    label: Text(m.mealType.label),
                    selectedColor: HmColors.primary,
                    backgroundColor: HmColors.surface,
                    labelStyle: HmTypography.base(
                      size: 13,
                      weight: FontWeight.w600,
                      color: m.id == sched.id
                          ? HmColors.textOnPrimary
                          : HmColors.textPrimary,
                    ),
                    onSelected: (_) =>
                        setState(() => _selectedScheduleId = m.id),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          HmCatalogImage(
            source: sched.imageUrl,
            fallbackAsset: fallbackMealAsset,
            height: 160,
            width: double.infinity,
            fit: BoxFit.cover,
            borderRadius: 12,
          ),
          const SizedBox(height: 14),
          Text(
            '${sched.mealType.label} Feedback',
            style: HmTypography.base(size: 20, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            '${dateFmt.format(sched.serviceDate)} · $locationSubtitle',
            style: HmTypography.base(size: 13, color: HmColors.textMuted),
          ),
          if (sched.itemsSummary.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              sched.itemsSummary,
              style: HmTypography.base(size: 13, color: HmColors.textSecondary),
            ),
          ],
          const SizedBox(height: 18),
          Text(
            'Rate your meal',
            style: HmTypography.base(size: 14, weight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  onPressed: () => setState(() => _rating = i),
                  icon: HmSvgIcon(
                    i <= _rating ? HmIcon.starFilled : HmIcon.star,
                    size: 32,
                    color: i <= _rating
                        ? HmColors.amber
                        : HmColors.borderStrong,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'What was good? (Select all that apply)',
            style: HmTypography.base(size: 14, weight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in _tags)
                FilterChip(
                  selected: _selectedTags.contains(tag),
                  label: Text(tag),
                  selectedColor: HmColors.primarySoft,
                  checkmarkColor: HmColors.primary,
                  backgroundColor: HmColors.surface,
                  side: BorderSide(
                    color: _selectedTags.contains(tag)
                        ? HmColors.primary
                        : HmColors.border,
                  ),
                  labelStyle: HmTypography.base(
                    size: 13,
                    weight: FontWeight.w600,
                    color: HmColors.textPrimary,
                  ),
                  onSelected: (val) => setState(() {
                    if (val) {
                      _selectedTags.add(tag);
                    } else {
                      _selectedTags.remove(tag);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 18),
          HmTextField(
            controller: _commentCtrl,
            label: 'Additional feedback (optional)',
            hintText: 'Share your thoughts...',
            maxLines: 4,
            maxLength: 200,
          ),
          const SizedBox(height: 16),
          HmPrimaryButton(
            label: 'Send Feedback',
            icon: HmIcon.send,
            isLoading: _submitting,
            onPressed: () => _submit(sched),
          ),
        ],
      ),
    );
  }
}
