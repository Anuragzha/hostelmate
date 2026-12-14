import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import '../../core/providers/app_providers.dart';

/// Anchored to Board 04 Screen 1 (3x3 Student Services Grid),
/// Board 02 Screen 1 (Categorized Residence/Movement/Community),
/// and Board 12 (Desktop Student Services Bento Hub).
class StudentServicesScreen extends ConsumerStatefulWidget {
  const StudentServicesScreen({super.key});

  @override
  ConsumerState<StudentServicesScreen> createState() =>
      _StudentServicesScreenState();
}

class _StudentServicesScreenState extends ConsumerState<StudentServicesScreen> {
  bool _showCategorized = false;

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(unreadNotificationsCountProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = MediaQuery.sizeOf(context).width >= 900;

        return ListView(
          padding: HmSpacing.screenPadding,
          children: [
            Row(
              children: [
                const HmBrandLogo(iconSize: 26, fontSize: 18),
                const Spacer(),
                HmNotificationBellButton(
                  unreadCount: unread,
                  onPressed: () => context.go('/inbox'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Student Services',
              style: HmTypography.base(size: 24, weight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Access and manage all your hostel services in one place.',
              style: HmTypography.base(size: 13, color: HmColors.textSecondary),
            ),
            const SizedBox(height: 18),
            if (!_showCategorized) ...[
              GridView.count(
                crossAxisCount: isDesktop ? 5 : 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.92,
                children: [
                  HmQuickActionTile(
                    icon: HmIcon.bed,
                    label: 'My Room',
                    onTap: () => context.push('/student/room'),
                  ),
                  HmQuickActionTile(
                    icon: HmIcon.laundry,
                    label: 'Laundry Tracking',
                    onTap: () => context.push('/student/laundry'),
                  ),
                  HmQuickActionTile(
                    icon: HmIcon.mess,
                    label: 'Mess',
                    onTap: () => context.push('/student/mess'),
                  ),
                  HmQuickActionTile(
                    icon: HmIcon.repair,
                    label: 'Repairs',
                    onTap: () => context.push('/student/repairs'),
                  ),
                  HmQuickActionTile(
                    icon: HmIcon.fees,
                    label: 'Hostel Fees',
                    onTap: () => context.push('/student/fees'),
                  ),
                  HmQuickActionTile(
                    icon: HmIcon.visitor,
                    label: 'Visitor Registration',
                    onTap: () => context.push('/student/visitors'),
                  ),
                  HmQuickActionTile(
                    icon: HmIcon.leave,
                    label: 'Leave Request',
                    onTap: () => context.push('/student/leave/new'),
                  ),
                  HmQuickActionTile(
                    icon: HmIcon.notice,
                    label: 'Notices & Updates',
                    onTap: () => context.go('/inbox'),
                  ),
                  HmQuickActionTile(
                    icon: HmIcon.support,
                    label: 'Support & Help',
                    onTap: () => context.push('/student/emergency'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              HmPrimaryButton(
                label: 'View All Services',
                icon: HmIcon.arrowRight,
                onPressed: () => setState(() => _showCategorized = true),
              ),
            ] else ...[
              const _CategoryBlock(
                icon: HmIcon.building,
                title: 'Residence',
                items: [
                  ('Repairs', HmIcon.repair, '/student/repairs'),
                  ('Laundry', HmIcon.laundry, '/student/laundry'),
                  ('Room details', HmIcon.bed, '/student/room'),
                  ('Fees', HmIcon.fees, '/student/fees'),
                ],
              ),
              const SizedBox(height: 12),
              const _CategoryBlock(
                icon: HmIcon.signOut,
                title: 'Movement',
                items: [
                  ('Leave requests', HmIcon.leave, '/student/leave/new'),
                  ('Gate pass', HmIcon.qrCode, '/student/gate-pass'),
                  ('Visitors', HmIcon.visitor, '/student/visitors'),
                ],
              ),
              const SizedBox(height: 12),
              const _CategoryBlock(
                icon: HmIcon.users,
                title: 'Community & Safety',
                items: [
                  ('Community', HmIcon.posts, '/student/community'),
                  ('Marketplace', HmIcon.marketplace, '/student/marketplace'),
                  ('Lost & found', HmIcon.lostFound, '/student/lost-found'),
                  ('Shared expenses', HmIcon.expenses, '/student/expenses'),
                  (
                    'Emergency help',
                    HmIcon.emergencySiren,
                    '/student/emergency',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              HmOutlinedButton(
                label: 'Show 3x3 Services Grid',
                onPressed: () => setState(() => _showCategorized = false),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: HmOutlinedButton(
                    label: isDesktop ? 'Community Hub' : 'Community',
                    icon: HmIcon.users,
                    onPressed: () => context.push(
                      isDesktop
                          ? '/student/community-hub'
                          : '/student/community',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: HmOutlinedButton(
                    label: isDesktop ? 'Services Hub' : 'Emergency',
                    icon: isDesktop ? HmIcon.services : HmIcon.emergencySiren,
                    onPressed: () => context.push(
                      isDesktop
                          ? '/student/services-hub'
                          : '/student/emergency',
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _CategoryBlock extends StatelessWidget {
  const _CategoryBlock({
    required this.icon,
    required this.title,
    required this.items,
  });

  final HmIcon icon;
  final String title;
  final List<(String, HmIcon, String)> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HmColors.primarySoft.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(HmSpacing.cardRadius),
        border: Border.all(color: HmColors.primarySoftBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              HmSvgIcon(icon, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: HmTypography.base(size: 15, weight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final item in items)
                SizedBox(
                  width: 96,
                  child: HmQuickActionTile(
                    icon: item.$2,
                    label: item.$1,
                    backgroundColor: HmColors.surface,
                    onTap: () => context.push(item.$3),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
