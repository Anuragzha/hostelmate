import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import 'package:intl/intl.dart';
import '../../core/models/operations_models.dart';
import '../../core/models/organization_models.dart';
import '../../core/models/services_community_models.dart';
import '../../core/models/user_role.dart';
import '../../core/providers/app_providers.dart';
import '../admin/admin_dashboard_screen.dart';

final wardenLeavesProvider = FutureProvider<List<LeaveRequest>>((ref) async {
  final hostelId = ref.watch(currentMembershipProvider).valueOrNull?.hostelId;
  if (hostelId == null || hostelId.isEmpty) return const [];
  return ref
      .watch(operationsRepositoryProvider)
      .fetchLeaveRequests(hostelId: hostelId);
});

final wardenRepairsProvider = FutureProvider<List<RepairRequest>>((ref) async {
  final hostelId = ref.watch(currentMembershipProvider).valueOrNull?.hostelId;
  if (hostelId == null || hostelId.isEmpty) return const [];
  return ref
      .watch(operationsRepositoryProvider)
      .fetchRepairs(hostelId: hostelId);
});

final wardenAlertsProvider = FutureProvider<List<EmergencyAlert>>((ref) async {
  final hostelId = ref.watch(currentMembershipProvider).valueOrNull?.hostelId;
  if (hostelId == null || hostelId.isEmpty) return const [];
  return ref
      .watch(servicesCommunityRepositoryProvider)
      .fetchEmergencyAlerts(hostelId);
});

final wardenAttendanceProvider = FutureProvider<AttendanceSummary?>((
  ref,
) async {
  final hostelId = ref.watch(currentMembershipProvider).valueOrNull?.hostelId;
  if (hostelId == null || hostelId.isEmpty) return null;
  return ref.watch(operationsRepositoryProvider).fetchTodayAttendance(hostelId);
});

final wardenVisitorsProvider = FutureProvider<List<VisitorRecord>>((ref) async {
  final hostelId = ref.watch(currentMembershipProvider).valueOrNull?.hostelId;
  if (hostelId == null || hostelId.isEmpty) return const [];
  return ref
      .watch(operationsRepositoryProvider)
      .fetchVisitors(hostelId: hostelId);
});

final wardenGatePassesProvider = FutureProvider<List<GatePass>>((ref) async {
  final hostelId = ref.watch(currentMembershipProvider).valueOrNull?.hostelId;
  if (hostelId == null || hostelId.isEmpty) return const [];
  return ref
      .watch(operationsRepositoryProvider)
      .fetchHostelGatePasses(hostelId);
});

final wardenLaundryProvider = FutureProvider<List<LaundryOrder>>((ref) async {
  final hostelId = ref.watch(currentMembershipProvider).valueOrNull?.hostelId;
  if (hostelId == null || hostelId.isEmpty) return const [];
  return ref
      .watch(servicesCommunityRepositoryProvider)
      .fetchHostelLaundry(hostelId);
});

/// Anchored to Board 09: Warden Dashboard (Home, Students, Requests, Profile).
class WardenDashboardScreen extends ConsumerStatefulWidget {
  const WardenDashboardScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  ConsumerState<WardenDashboardScreen> createState() =>
      _WardenDashboardScreenState();
}

class _WardenDashboardScreenState extends ConsumerState<WardenDashboardScreen> {
  late int _tabIndex;
  final _qrTokenCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();
  String? _qrResult;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 3);
  }

  @override
  void dispose() {
    _qrTokenCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(unreadNotificationsCountProvider);
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final membership = ref.watch(currentMembershipProvider).valueOrNull;

    return HmStaffTopNavShell(
      roleBadge: 'WARDEN',
      variant: HmTopNavVariant.pillBar,
      unreadCount: unread,
      onNotificationTap: () => context.push('/inbox'),
      currentIndex: _tabIndex,
      onSelect: (idx) => setState(() => _tabIndex = idx),
      items: const [
        HmNavItem(
          label: 'Home',
          icon: HmIcon.home,
          activeIcon: HmIcon.homeActive,
        ),
        HmNavItem(label: 'Students', icon: HmIcon.users),
        HmNavItem(label: 'Requests', icon: HmIcon.document),
        HmNavItem(
          label: 'Profile',
          icon: HmIcon.profile,
          activeIcon: HmIcon.profileActive,
        ),
      ],
      body: switch (_tabIndex) {
        0 => _buildHome(profile, membership),
        1 => _buildStudentsAndGatePass(membership),
        2 => _buildRequests(),
        _ => _buildProfileOnly(profile, membership),
      },
    );
  }

  Widget _buildHome(Profile? profile, Membership? membership) {
    final leavesAsync = ref.watch(wardenLeavesProvider);
    final repairsAsync = ref.watch(wardenRepairsProvider);
    final alertsAsync = ref.watch(wardenAlertsProvider);
    final attendanceAsync = ref.watch(wardenAttendanceProvider);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 980;
            final mainCol = _buildMainColumn(
              leavesAsync: leavesAsync,
              repairsAsync: repairsAsync,
              alertsAsync: alertsAsync,
              attendanceAsync: attendanceAsync,
              membership: membership,
            );
            final profileCol = _buildWardenProfileCard(profile, membership);

            if (!wide) {
              return Column(
                children: [mainCol, const SizedBox(height: 16), profileCol],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: mainCol),
                const SizedBox(width: 18),
                Expanded(flex: 3, child: profileCol),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildMainColumn({
    required AsyncValue<List<LeaveRequest>> leavesAsync,
    required AsyncValue<List<RepairRequest>> repairsAsync,
    required AsyncValue<List<EmergencyAlert>> alertsAsync,
    required AsyncValue<AttendanceSummary?> attendanceAsync,
    required Membership? membership,
  }) {
    final leaves = leavesAsync.valueOrNull ?? const <LeaveRequest>[];
    final repairs = repairsAsync.valueOrNull ?? const <RepairRequest>[];
    final alerts = alertsAsync.valueOrNull ?? const <EmergencyAlert>[];
    final att = attendanceAsync.valueOrNull;

    final pendingLeaves = leaves
        .where((l) => l.status == LeaveStatus.pending)
        .toList();
    final openRepairs = repairs
        .where((r) => r.status == RepairStatus.open)
        .toList();
    final pendingTotal = pendingLeaves.length + openRepairs.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HmCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 10,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const HmSvgIcon(HmIcon.services, size: 20),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Warden Overview',
                                style: HmTypography.base(
                                  size: 18,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Real-time hostel status, attendance, requests and alerts.',
                          style: HmTypography.base(
                            size: 12,
                            color: HmColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  HmOutlinedButton(
                    label: 'Publish Notice',
                    icon: HmIcon.notice,
                    fullWidth: false,
                    onPressed: membership?.hostelId == null
                        ? null
                        : () => _publishNoticeDialog(membership!.hostelId!),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, c) {
                  final stack = c.maxWidth < 600;
                  final items = [
                    HmStatCard(
                      icon: HmIcon.bed,
                      label: 'Assigned Hostel',
                      value: membership?.hostelName ?? 'Unassigned',
                    ),
                    HmStatCard(
                      icon: HmIcon.leave,
                      label: 'Attendance (Today)',
                      value: att == null
                          ? '0 / 0'
                          : '${att.presentCount} / ${att.totalResidents}',
                      backgroundColor: HmColors.primarySoft,
                    ),
                    HmStatCard(
                      icon: HmIcon.document,
                      label: 'Pending Requests',
                      value: '$pendingTotal',
                      accentColor: HmColors.amber,
                      backgroundColor: HmColors.amberSoft,
                      iconBackgroundColor: HmColors.surface,
                    ),
                  ];
                  if (stack) {
                    return Column(
                      children: [
                        for (final i in items) ...[
                          i,
                          const SizedBox(height: 8),
                        ],
                      ],
                    );
                  }
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          Expanded(child: items[i]),
                          if (i < items.length - 1) const SizedBox(width: 10),
                        ],
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Recent Alerts',
                style: HmTypography.base(size: 14, weight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (alerts.isEmpty)
                const HmEmptyState(
                  title: 'No active alerts',
                  message: 'Emergency alerts from residents appear here.',
                )
              else
                for (final alert in alerts.take(4)) ...[
                  HmCard(
                    color: alert.status == 'submitted'
                        ? HmColors.errorSoft
                        : HmColors.surfaceMuted,
                    child: Row(
                      children: [
                        HmSvgIcon(
                          HmIcon.alertCircle,
                          size: 18,
                          color: alert.status == 'submitted'
                              ? HmColors.error
                              : HmColors.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Emergency alert from ${alert.senderName} (${alert.roomLabel}) — ${alert.status}',
                            style: HmTypography.base(size: 13),
                          ),
                        ),
                        if (alert.status == 'submitted')
                          HmPrimaryButton(
                            label: 'Acknowledge',
                            fullWidth: false,
                            onPressed: () async {
                              await ref
                                  .read(servicesCommunityRepositoryProvider)
                                  .acknowledgeEmergencyAlert(alert.id);
                              ref.invalidate(wardenAlertsProvider);
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, c) {
            final twoCol = c.maxWidth >= 700;
            final leaveCard = _buildLeaveReviewCard(pendingLeaves);
            final repairCard = _buildAssignRepairCard(openRepairs);
            if (!twoCol) {
              return Column(
                children: [leaveCard, const SizedBox(height: 14), repairCard],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: leaveCard),
                const SizedBox(width: 14),
                Expanded(child: repairCard),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildLeaveReviewCard(List<LeaveRequest> pendingLeaves) {
    final fmt = DateFormat('d MMM');
    return HmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const HmSvgIcon(HmIcon.leave, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Review Leave Request',
                  style: HmTypography.base(size: 16, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (pendingLeaves.isEmpty)
            const HmEmptyState(
              title: 'No pending leave requests',
              message:
                  'Resident leave applications awaiting review appear here.',
            )
          else ...[
            Builder(
              builder: (context) {
                final leave = pendingLeaves.first;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HmCard(
                      color: HmColors.surfaceMuted,
                      child: HmListRow(
                        icon: HmIcon.profile,
                        title: leave.studentName,
                        subtitle:
                            'Room: ${leave.roomLabel} · ${leave.hostelName}',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Reason: ${leave.reason}\nPeriod: ${fmt.format(leave.startDate)} - ${fmt.format(leave.endDate)}\nDestination: ${leave.destination}',
                      style: HmTypography.base(
                        size: 13,
                        color: HmColors.textSecondary,
                      ),
                    ),
                    if (leave.studentNote != null &&
                        leave.studentNote!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      HmCard(
                        color: HmColors.background,
                        child: Text(
                          leave.studentNote!,
                          style: HmTypography.base(size: 12),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: HmPrimaryButton(
                            label: 'Approve',
                            icon: HmIcon.check,
                            onPressed: () async {
                              await ref
                                  .read(operationsRepositoryProvider)
                                  .decideLeave(
                                    leaveId: leave.id,
                                    approve: true,
                                  );
                              ref.invalidate(wardenLeavesProvider);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: HmOutlinedButton(
                            label: 'Decline',
                            icon: HmIcon.close,
                            borderColor: HmColors.error,
                            foregroundColor: HmColors.error,
                            onPressed: () => _declineWithReason(leave.id),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAssignRepairCard(List<RepairRequest> openRepairs) {
    return HmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const HmSvgIcon(HmIcon.repair, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Assign Repair',
                  style: HmTypography.base(size: 16, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (openRepairs.isEmpty)
            const HmEmptyState(
              title: 'No unassigned repairs',
              message:
                  'New resident repair tickets appear here for assignment.',
            )
          else ...[
            Builder(
              builder: (context) {
                final r = openRepairs.first;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HmCard(
                      color: HmColors.surfaceMuted,
                      child: Row(
                        children: [
                          const HmSvgIcon(HmIcon.repair, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '#${r.ticketNumber} ${r.title}',
                                  style: HmTypography.base(
                                    size: 14,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${r.blockLabel} | Room ${r.roomLabel}',
                                  style: HmTypography.base(
                                    size: 12,
                                    color: HmColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const HmStatusPill(
                            label: 'Open',
                            tone: HmPillTone.amber,
                            compact: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    HmTextField(
                      controller: _remarksCtrl,
                      label: 'Remarks (Optional)',
                      hintText: 'Instructions for maintenance staff...',
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    HmPrimaryButton(
                      label: 'Assign to Staff',
                      icon: HmIcon.repair,
                      onPressed: () => _assignStaffDialog(r.id),
                    ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStudentsAndGatePass(Membership? membership) {
    final membersAsync = ref.watch(adminMembershipsProvider);
    final visitorsAsync = ref.watch(wardenVisitorsProvider);
    final passesAsync = ref.watch(wardenGatePassesProvider);
    final hostelId = membership?.hostelId;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Verify Gate Pass QR',
          style: HmTypography.base(size: 20, weight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Validate a resident gate pass token server-side with single-use replay protection.',
          style: HmTypography.base(size: 13, color: HmColors.textSecondary),
        ),
        const SizedBox(height: 14),
        HmCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HmTextField(
                controller: _qrTokenCtrl,
                label: 'Gate pass QR token',
                hintText: 'Paste or scan token payload',
                prefixIcon: HmIcon.qrCode,
              ),
              const SizedBox(height: 12),
              HmPrimaryButton(
                label: 'Verify Gate Pass',
                onPressed: () async {
                  if (_qrTokenCtrl.text.trim().isEmpty) return;
                  try {
                    final res = await ref
                        .read(operationsRepositoryProvider)
                        .verifyGatePassQr(_qrTokenCtrl.text);
                    final isValid = res['valid'] == true;
                    final scannedAt = res['scanned_at']?.toString() ?? '';
                    final reason = res['reason']?.toString() ?? '';
                    setState(
                      () => _qrResult = isValid
                          ? 'Gate pass verified and marked used${scannedAt.isNotEmpty ? ' at $scannedAt' : ''}.'
                          : 'Rejected: ${reason.isNotEmpty ? reason : 'Invalid pass'}',
                    );
                    ref.invalidate(wardenGatePassesProvider);
                  } catch (e) {
                    setState(() => _qrResult = 'Verification rejected: $e');
                  }
                },
              ),
              if (_qrResult != null) ...[
                const SizedBox(height: 12),
                HmUnavailableBanner(
                  title: 'Verification Result',
                  message: _qrResult!,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Hostel Residents, Approvals & Attendance',
          style: HmTypography.base(size: 18, weight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        membersAsync.when(
          loading: () => const HmLoadingView(message: 'Loading residents...'),
          error: (e, _) => HmErrorView(
            title: 'Error loading residents',
            message: e.toString(),
          ),
          data: (allMembers) {
            final hostelStudents = allMembers
                .where(
                  (m) =>
                      m.role == UserRole.student &&
                      (hostelId == null || m.hostelId == hostelId),
                )
                .toList();
            if (hostelStudents.isEmpty) {
              return const HmEmptyState(
                title: 'No students in this hostel yet',
                message:
                    'Students joining with your hostel invite code appear here.',
              );
            }
            return HmCard(
              child: Column(
                children: [
                  for (final s in hostelStudents) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.displayName,
                                style: HmTypography.base(
                                  size: 14,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Room ${s.roomNumber ?? 'Unassigned'} · ${s.status.label}',
                                style: HmTypography.base(
                                  size: 12,
                                  color: HmColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (s.status == MembershipStatus.pending) ...[
                          HmPrimaryButton(
                            label: 'Approve',
                            fullWidth: false,
                            onPressed: () async {
                              await ref
                                  .read(adminRepositoryProvider)
                                  .reviewPendingMembership(
                                    membershipId: s.id,
                                    approve: true,
                                  );
                              ref.invalidate(adminMembershipsProvider);
                            },
                          ),
                          const SizedBox(width: 6),
                          HmOutlinedButton(
                            label: 'Decline',
                            fullWidth: false,
                            borderColor: HmColors.error,
                            foregroundColor: HmColors.error,
                            onPressed: () async {
                              await ref
                                  .read(adminRepositoryProvider)
                                  .reviewPendingMembership(
                                    membershipId: s.id,
                                    approve: false,
                                  );
                              ref.invalidate(adminMembershipsProvider);
                            },
                          ),
                        ] else if (s.status == MembershipStatus.active &&
                            hostelId != null) ...[
                          HmOutlinedButton(
                            label: 'Present',
                            fullWidth: false,
                            onPressed: () async {
                              await ref
                                  .read(operationsRepositoryProvider)
                                  .markAttendance(
                                    hostelId: hostelId,
                                    studentId: s.userId,
                                    status: 'present',
                                  );
                              ref.invalidate(wardenAttendanceProvider);
                            },
                          ),
                          const SizedBox(width: 6),
                          HmOutlinedButton(
                            label: 'Absent',
                            fullWidth: false,
                            borderColor: HmColors.amber,
                            foregroundColor: HmColors.amberText,
                            onPressed: () async {
                              await ref
                                  .read(operationsRepositoryProvider)
                                  .markAttendance(
                                    hostelId: hostelId,
                                    studentId: s.userId,
                                    status: 'absent',
                                  );
                              ref.invalidate(wardenAttendanceProvider);
                            },
                          ),
                        ],
                      ],
                    ),
                    const Divider(),
                  ],
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 20),
        Text(
          'Visitor Requests & Active Gate Passes',
          style: HmTypography.base(size: 18, weight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        visitorsAsync.when(
          loading: () => const HmLoadingView(),
          error: (e, _) =>
              HmErrorView(title: 'Visitor load error', message: e.toString()),
          data: (visitors) {
            final pending = visitors
                .where((v) => v.status == 'pending')
                .toList();
            if (pending.isEmpty) {
              return const HmEmptyState(
                title: 'No pending visitor requests',
                message: 'Resident guest entry requests appear here.',
              );
            }
            return HmCard(
              child: Column(
                children: [
                  for (final v in pending) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${v.visitorName} (${v.relationship})',
                                style: HmTypography.base(
                                  size: 14,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${v.visitTime} · ${v.purpose}',
                                style: HmTypography.base(
                                  size: 12,
                                  color: HmColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        HmPrimaryButton(
                          label: 'Approve',
                          fullWidth: false,
                          onPressed: () async {
                            await ref
                                .read(operationsRepositoryProvider)
                                .reviewVisitor(
                                  visitorId: v.id,
                                  status: 'approved',
                                );
                            ref.invalidate(wardenVisitorsProvider);
                          },
                        ),
                        const SizedBox(width: 6),
                        HmOutlinedButton(
                          label: 'Decline',
                          fullWidth: false,
                          borderColor: HmColors.error,
                          foregroundColor: HmColors.error,
                          onPressed: () async {
                            await ref
                                .read(operationsRepositoryProvider)
                                .reviewVisitor(
                                  visitorId: v.id,
                                  status: 'declined',
                                );
                            ref.invalidate(wardenVisitorsProvider);
                          },
                        ),
                      ],
                    ),
                    const Divider(),
                  ],
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        passesAsync.when(
          loading: () => const HmLoadingView(),
          error: (e, _) =>
              HmErrorView(title: 'Gate pass load error', message: e.toString()),
          data: (passes) {
            final active = passes
                .where((p) => p.status == GatePassStatus.active)
                .toList();
            if (active.isEmpty) {
              return const SizedBox.shrink();
            }
            return HmCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Active Gate Passes',
                    style: HmTypography.base(size: 15, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  for (final p in active) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${p.studentName} (Room ${p.roomLabel})',
                            style: HmTypography.base(
                              size: 13,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                        HmOutlinedButton(
                          label: 'Revoke',
                          fullWidth: false,
                          borderColor: HmColors.error,
                          foregroundColor: HmColors.error,
                          onPressed: () async {
                            await ref
                                .read(operationsRepositoryProvider)
                                .revokeGatePass(p.id);
                            ref.invalidate(wardenGatePassesProvider);
                          },
                        ),
                      ],
                    ),
                    const Divider(),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildRequests() {
    final leavesAsync = ref.watch(wardenLeavesProvider);
    final repairsAsync = ref.watch(wardenRepairsProvider);
    final laundryAsync = ref.watch(wardenLaundryProvider);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'All Leave, Repair & Laundry Requests',
          style: HmTypography.base(size: 20, weight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        leavesAsync.when(
          loading: () => const HmLoadingView(),
          error: (e, _) => HmErrorView(title: 'Error', message: e.toString()),
          data: (leaves) => _buildLeaveReviewCard(
            leaves.where((l) => l.status == LeaveStatus.pending).toList(),
          ),
        ),
        const SizedBox(height: 14),
        repairsAsync.when(
          loading: () => const HmLoadingView(),
          error: (e, _) => HmErrorView(title: 'Error', message: e.toString()),
          data: (repairs) => _buildAssignRepairCard(
            repairs.where((r) => r.status == RepairStatus.open).toList(),
          ),
        ),
        const SizedBox(height: 14),
        laundryAsync.when(
          loading: () => const HmLoadingView(),
          error: (e, _) => HmErrorView(title: 'Error', message: e.toString()),
          data: _buildLaundryManagementCard,
        ),
      ],
    );
  }

  Widget _buildLaundryManagementCard(List<LaundryOrder> orders) {
    final fmt = DateFormat('d MMM, h:mm a');
    return HmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const HmSvgIcon(HmIcon.laundry, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Hostel Laundry Orders',
                  style: HmTypography.base(size: 16, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (orders.isEmpty)
            const HmEmptyState(
              title: 'No laundry orders',
              message: 'Student laundry pickup orders appear here.',
            )
          else
            for (final order in orders) ...[
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${order.orderCode} · ${order.clothesCount} items',
                          style: HmTypography.base(
                            size: 14,
                            weight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${fmt.format(order.placedAt)}${order.itemsBreakdown.isNotEmpty ? ' · ${order.itemsBreakdown.entries.map((e) => '${e.key}×${e.value}').join(', ')}' : ''}${order.notes != null && order.notes!.isNotEmpty ? ' · ${order.notes}' : ''}',
                          style: HmTypography.base(
                            size: 12,
                            color: HmColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  HmStatusPill(
                    label: order.stage.label,
                    tone: order.stage == LaundryStage.readyForPickup
                        ? HmPillTone.success
                        : HmPillTone.primarySoft,
                    compact: true,
                  ),
                  if (order.stage.index + 1 < LaundryStage.values.length) ...[
                    const SizedBox(width: 8),
                    HmOutlinedButton(
                      label: 'Advance',
                      fullWidth: false,
                      onPressed: () async {
                        try {
                          await ref
                              .read(servicesCommunityRepositoryProvider)
                              .advanceLaundryOrder(order.id, order.stage);
                          ref.invalidate(wardenLaundryProvider);
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ],
              ),
              const Divider(),
            ],
        ],
      ),
    );
  }

  Widget _buildProfileOnly(Profile? profile, Membership? membership) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: _buildWardenProfileCard(profile, membership),
          ),
        ),
      ],
    );
  }

  Widget _buildWardenProfileCard(Profile? profile, Membership? membership) {
    return HmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: HmAvatar(
              fullName: profile?.fullName ?? 'Warden',
              imageUrl: profile?.avatarUrl,
              size: 84,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            profile?.fullName ?? 'Warden',
            textAlign: TextAlign.center,
            style: HmTypography.base(size: 18, weight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Center(child: HmStatusPill(label: 'Warden')),
          const SizedBox(height: 14),
          HmListRow(
            icon: HmIcon.building,
            title: 'Hostel',
            subtitle: membership?.hostelName ?? 'Assigned Hostel',
          ),
          HmListRow(
            icon: HmIcon.clock,
            title: 'Duty Hours',
            subtitle: profile?.dutyShift ?? 'Configured by organization',
          ),
          const SizedBox(height: 12),
          HmOutlinedButton(
            label: 'Sign Out',
            icon: HmIcon.signOut,
            borderColor: HmColors.error,
            foregroundColor: HmColors.error,
            onPressed: () async {
              await ref.read(authRepositoryProvider).signOut();
              if (mounted) context.go('/sign-in');
            },
          ),
        ],
      ),
    );
  }

  Future<void> _declineWithReason(String leaveId) async {
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Decline Leave Request'),
        content: HmTextField(
          controller: reasonCtrl,
          label: 'Rejection reason (required)',
          maxLines: 2,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Decline'),
          ),
        ],
      ),
    );
    if (ok == true && reasonCtrl.text.trim().isNotEmpty) {
      await ref
          .read(operationsRepositoryProvider)
          .decideLeave(
            leaveId: leaveId,
            approve: false,
            decisionReason: reasonCtrl.text,
          );
      ref.invalidate(wardenLeavesProvider);
    }
    reasonCtrl.dispose();
  }

  Future<void> _assignStaffDialog(String repairId) async {
    final orgMembers = await ref.read(adminMembershipsProvider.future);
    final staff = orgMembers
        .where(
          (m) =>
              m.role == UserRole.maintenance &&
              m.status == MembershipStatus.active,
        )
        .toList();
    if (!mounted) return;
    if (staff.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No active maintenance staff members found.'),
        ),
      );
      return;
    }
    var chosen = staff.first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Select Maintenance Staff'),
          content: HmDropdownField<Membership>(
            label: 'Assign to',
            value: chosen,
            items: [
              for (final s in staff)
                DropdownMenuItem(value: s, child: Text(s.displayName)),
            ],
            onChanged: (v) {
              if (v != null) setS(() => chosen = v);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Assign'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await ref
          .read(operationsRepositoryProvider)
          .assignRepair(
            repairId: repairId,
            staffUserId: chosen.userId,
            dueAt: DateTime.now().add(const Duration(hours: 6)),
            remarks: _remarksCtrl.text,
          );
      _remarksCtrl.clear();
      ref.invalidate(wardenRepairsProvider);
    }
  }

  Future<void> _publishNoticeDialog(String hostelId) async {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Publish Hostel Notice'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HmTextField(controller: titleCtrl, label: 'Notice title'),
            const SizedBox(height: 10),
            HmTextField(controller: bodyCtrl, label: 'Message', maxLines: 3),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Publish'),
          ),
        ],
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await ref
          .read(servicesCommunityRepositoryProvider)
          .publishNotice(
            hostelId: hostelId,
            title: titleCtrl.text,
            body: bodyCtrl.text,
            category: 'general',
          );
    }
    titleCtrl.dispose();
    bodyCtrl.dispose();
  }
}
