import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import '../../core/models/mess_models.dart';
import '../../core/models/services_community_models.dart';
import '../../core/providers/app_providers.dart';

final _studentHomeMealsProvider = FutureProvider<List<MealSchedule>>((
  ref,
) async {
  final membership = await ref.watch(currentMembershipProvider.future);
  final hostelId = membership?.hostelId;
  if (hostelId == null || hostelId.isEmpty) return const [];
  return ref
      .watch(messRepositoryProvider)
      .fetchMealSchedules(hostelId: hostelId, date: DateTime.now());
});

final _studentHomeNoticesProvider = FutureProvider<List<Notice>>((ref) async {
  final membership = await ref.watch(currentMembershipProvider.future);
  final hostelId = membership?.hostelId;
  if (hostelId == null || hostelId.isEmpty) return const [];
  return ref.watch(servicesCommunityRepositoryProvider).fetchNotices(hostelId);
});

/// Anchored to Board 01 Screen 3: Student Home.
class StudentHomeScreen extends ConsumerWidget {
  const StudentHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final membership = ref.watch(currentMembershipProvider).valueOrNull;
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final mealsAsync = ref.watch(_studentHomeMealsProvider);
    final noticesAsync = ref.watch(_studentHomeNoticesProvider);

    final firstName = profile?.firstName ?? 'Student';
    final roomLabel = membership?.roomNumber != null
        ? 'Room ${membership!.roomNumber}'
        : 'Room Unassigned';

    return RefreshIndicator(
      color: HmColors.primary,
      onRefresh: () async {
        ref.invalidate(currentProfileProvider);
        ref.invalidate(currentMembershipProvider);
        ref.invalidate(_studentHomeMealsProvider);
        ref.invalidate(_studentHomeNoticesProvider);
        ref.invalidate(notificationsProvider);
      },
      child: ListView(
        padding: HmSpacing.screenPadding,
        children: [
          Row(
            children: [
              HmAvatar(
                fullName: profile?.fullName ?? firstName,
                imageUrl: profile?.avatarUrl,
                size: 46,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hi, $firstName',
                      style: HmTypography.base(
                        size: 20,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      membership?.locationSubtitle ??
                          'Hostel assignment pending',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: HmTypography.base(
                        size: 13,
                        color: HmColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              HmNotificationBellButton(
                unreadCount: unreadCount,
                onPressed: () => context.go('/inbox'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          HmHeroBanner(
            eyebrow: 'Your Room',
            title: roomLabel,
            subtitle: membership?.locationSubtitle,
            onTap: () => context.push('/student/room'),
          ),
          const SizedBox(height: 20),
          Text(
            'Quick Actions',
            style: HmTypography.base(size: 16, weight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: HmQuickActionTile(
                    icon: HmIcon.leave,
                    label: 'Leave',
                    onTap: () => context.push('/student/leave/new'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: HmQuickActionTile(
                    icon: HmIcon.repair,
                    label: 'Repairs',
                    onTap: () => context.push('/student/repairs'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: HmQuickActionTile(
                    icon: HmIcon.mess,
                    label: 'Mess',
                    onTap: () => context.push('/student/mess'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: HmQuickActionTile(
                    icon: HmIcon.laundry,
                    label: 'Laundry',
                    onTap: () => context.push('/student/laundry'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                "Today's Meal",
                style: HmTypography.base(size: 16, weight: FontWeight.w700),
              ),
              const Spacer(),
              const HmStatusPill(
                label: 'Mess',
                tone: HmPillTone.amber,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          mealsAsync.when(
            loading: () =>
                const HmCard(child: HmLoadingView(message: 'Loading menu...')),
            error: (e, _) => HmErrorView(
              title: 'Unable to load meal schedule',
              message: e.toString(),
              onRetry: () => ref.invalidate(_studentHomeMealsProvider),
            ),
            data: (meals) {
              if (meals.isEmpty) {
                return HmEmptyState(
                  title: 'No meal published yet',
                  message:
                      'Your mess manager has not published today\'s menu schedule.',
                  illustrationAsset: HmAssets.emptyMeal,
                  actionLabel: 'Open Mess Menu',
                  onAction: () => context.push('/student/mess'),
                );
              }
              final meal = meals.last;
              return HmCard(
                onTap: () => context.push('/student/mess'),
                child: Row(
                  children: [
                    HmCatalogImage(
                      source: meal.imageUrl,
                      fallbackAsset: HmCatalogAssets.mealPhotoForType(
                        meal.mealType.dbValue,
                      ),
                      width: 84,
                      height: 68,
                      fit: BoxFit.cover,
                      borderRadius: 10,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            meal.itemsSummary.isEmpty
                                ? meal.mealType.label
                                : meal.itemsSummary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: HmTypography.base(
                              size: 15,
                              weight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${meal.mealType.label} · ${meal.windowLabel}',
                            style: HmTypography.base(
                              size: 12,
                              color: HmColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                'Latest Notice',
                style: HmTypography.base(size: 16, weight: FontWeight.w700),
              ),
              const Spacer(),
              const HmStatusPill(
                label: 'Notice',
                tone: HmPillTone.amber,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          noticesAsync.when(
            loading: () => const HmCard(
              child: HmLoadingView(message: 'Loading notices...'),
            ),
            error: (e, _) => HmErrorView(
              title: 'Unable to load notices',
              message: e.toString(),
              onRetry: () => ref.invalidate(_studentHomeNoticesProvider),
            ),
            data: (notices) {
              if (notices.isEmpty) {
                return const HmEmptyState(
                  title: 'No notices posted',
                  message: 'Hostel notices from your warden will appear here.',
                  illustrationAsset: HmAssets.emptyInbox,
                );
              }
              final latest = notices.first;
              return HmCard(
                onTap: () => context.go('/inbox'),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: HmColors.primarySoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: const HmSvgIcon(HmIcon.notice, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            latest.title,
                            style: HmTypography.base(
                              size: 14,
                              weight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            latest.body,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: HmTypography.base(
                              size: 12,
                              color: HmColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: HmOutlinedButton(
                  label: 'Gate Pass',
                  icon: HmIcon.qrCode,
                  onPressed: () => context.push('/student/gate-pass'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: HmOutlinedButton(
                  label: 'Student ID',
                  icon: HmIcon.digitalId,
                  onPressed: () => context.push('/student/id'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
