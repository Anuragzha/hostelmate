import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import 'package:intl/intl.dart';
import '../../core/models/organization_models.dart';
import '../../core/models/services_community_models.dart';
import '../../core/models/user_role.dart';
import '../../core/providers/app_providers.dart';

final adminHostelsProvider = FutureProvider<List<Hostel>>((ref) async {
  final orgId = ref
      .watch(currentMembershipProvider)
      .valueOrNull
      ?.organizationId;
  if (orgId == null || orgId.isEmpty) return const [];
  return ref.watch(adminRepositoryProvider).fetchHostels(orgId);
});

final adminMembershipsProvider = FutureProvider<List<Membership>>((ref) async {
  final orgId = ref
      .watch(currentMembershipProvider)
      .valueOrNull
      ?.organizationId;
  if (orgId == null || orgId.isEmpty) return const [];
  return ref.watch(adminRepositoryProvider).fetchMemberships(orgId);
});

final adminRoomsProvider = FutureProvider.family<List<Room>, String>((
  ref,
  hostelId,
) async {
  if (hostelId.isEmpty) return const [];
  return ref.watch(adminRepositoryProvider).fetchRooms(hostelId);
});

final adminAuditProvider = FutureProvider<List<AuditEvent>>((ref) async {
  final orgId = ref
      .watch(currentMembershipProvider)
      .valueOrNull
      ?.organizationId;
  if (orgId == null || orgId.isEmpty) return const [];
  return ref.watch(adminRepositoryProvider).fetchAuditEvents(orgId);
});

final adminStaffInvitesProvider = FutureProvider<List<StaffInvite>>((
  ref,
) async {
  final orgId = ref
      .watch(currentMembershipProvider)
      .valueOrNull
      ?.organizationId;
  if (orgId == null || orgId.isEmpty) return const [];
  return ref.watch(adminRepositoryProvider).fetchStaffInvites(orgId);
});

final adminFeeRecordsProvider = FutureProvider<List<FeeRecord>>((ref) async {
  final orgId = ref
      .watch(currentMembershipProvider)
      .valueOrNull
      ?.organizationId;
  if (orgId == null || orgId.isEmpty) return const [];
  return ref.watch(adminRepositoryProvider).fetchOrgFeeRecords(orgId);
});

/// Anchored to Board 08: Super Admin Desktop & Responsive Console.
class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  late int _tabIndex;
  String? _selectedHostelId;
  Room? _selectedRoom;
  int _hostelSubTab = 1; // 0=Overview, 1=Room Allocation, 2=Residents
  final _memberSearchCtrl = TextEditingController();
  String _memberSearchQuery = '';
  UserRole? _memberRoleFilter;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 3);
  }

  @override
  void dispose() {
    _memberSearchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(unreadNotificationsCountProvider);
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final membership = ref.watch(currentMembershipProvider).valueOrNull;
    final hostelsAsync = ref.watch(adminHostelsProvider);
    final membersAsync = ref.watch(adminMembershipsProvider);

    return HmAdminSidebarShell(
      roleBadge: 'SUPER ADMIN',
      unreadCount: unread,
      onNotificationTap: () => context.push('/inbox'),
      currentIndex: _tabIndex,
      onSelect: (idx) => setState(() => _tabIndex = idx),
      items: const [
        HmNavItem(
          label: 'Overview',
          icon: HmIcon.services,
          activeIcon: HmIcon.servicesActive,
        ),
        HmNavItem(label: 'Hostels', icon: HmIcon.building),
        HmNavItem(label: 'People', icon: HmIcon.users),
        HmNavItem(
          label: 'Profile',
          icon: HmIcon.profile,
          activeIcon: HmIcon.profileActive,
        ),
      ],
      body: switch (_tabIndex) {
        0 => _buildOverview(hostelsAsync, membersAsync, membership),
        1 => _buildHostels(hostelsAsync, membersAsync, membership),
        2 => _buildPeople(membersAsync, hostelsAsync, membership),
        _ => _buildProfile(profile, membership),
      },
    );
  }

  Widget _buildOverview(
    AsyncValue<List<Hostel>> hostelsAsync,
    AsyncValue<List<Membership>> membersAsync,
    Membership? membership,
  ) {
    return ListView(
      key: const ValueKey('admin_tab_overview'),
      padding: const EdgeInsets.all(24),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Campus Dashboard',
                  style: HmTypography.base(size: 24, weight: FontWeight.w700),
                ),
                Text(
                  'University Hostel Management · Super Admin View',
                  style: HmTypography.base(
                    size: 13,
                    color: HmColors.textSecondary,
                  ),
                ),
              ],
            ),
            if (membership != null)
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  HmOutlinedButton(
                    label: '+ Create Hostel',
                    icon: HmIcon.building,
                    fullWidth: false,
                    onPressed: () =>
                        _createHostelDialog(membership.organizationId),
                  ),
                  HmPrimaryButton(
                    label: '+ Create Account',
                    icon: HmIcon.users,
                    fullWidth: false,
                    onPressed: () => _createMemberDialog(
                      membership.organizationId,
                      hostelsAsync.valueOrNull ?? const [],
                    ),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 20),
        hostelsAsync.when(
          loading: () => const HmLoadingView(message: 'Loading hostels...'),
          error: (e, _) => HmErrorView(
            title: 'Could not load campus metrics',
            message: e.toString(),
            onRetry: () => ref.invalidate(adminHostelsProvider),
          ),
          data: (hostels) {
            final members = membersAsync.valueOrNull ?? const <Membership>[];
            final activeResidents = members
                .where(
                  (m) =>
                      m.role == UserRole.student &&
                      m.status == MembershipStatus.active,
                )
                .length;
            final pendingMembers = members
                .where((m) => m.status == MembershipStatus.pending)
                .length;
            final totalBeds = hostels.fold<int>(
              0,
              (sum, h) => sum + h.totalCapacity,
            );
            final occupancy = totalBeds == 0
                ? 0.0
                : (activeResidents / totalBeds) * 100.0;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth >= 780 ? 3 : 1;
                    final cards = [
                      HmStatCard(
                        icon: HmIcon.bed,
                        label: 'Total Hostels',
                        value: '${hostels.length}',
                      ),
                      HmStatCard(
                        icon: HmIcon.users,
                        label: 'Active Residents',
                        value: '$activeResidents',
                      ),
                      HmStatCard(
                        icon: HmIcon.polls,
                        label: 'Overall Occupancy',
                        value: '${occupancy.toStringAsFixed(1)}%',
                        subtitle: '$activeResidents / $totalBeds beds',
                      ),
                    ];
                    if (cols == 1) {
                      return Column(
                        children: [
                          for (final c in cards) ...[
                            c,
                            const SizedBox(height: 10),
                          ],
                        ],
                      );
                    }
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < cards.length; i++) ...[
                            Expanded(child: cards[i]),
                            if (i < cards.length - 1) const SizedBox(width: 12),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                if (hostels.isEmpty)
                  HmEmptyState(
                    title: 'No hostels created yet',
                    message:
                        'Create your first hostel and room inventory to begin allocating beds.',
                    actionLabel: membership == null
                        ? 'Manage Hostels'
                        : '+ Create Hostel',
                    onAction: membership == null
                        ? () => setState(() => _tabIndex = 1)
                        : () => _createHostelDialog(membership.organizationId),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 860;
                      final occCard = HmCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hostel Occupancy',
                              style: HmTypography.base(
                                size: 16,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 14),
                            for (final h in hostels) ...[
                              _HostelProgressRow(
                                hostel: h,
                                occupied: members
                                    .where(
                                      (m) =>
                                          m.hostelId == h.id &&
                                          m.role == UserRole.student &&
                                          m.status == MembershipStatus.active,
                                    )
                                    .length,
                              ),
                              const SizedBox(height: 12),
                            ],
                          ],
                        ),
                      );
                      final pendingCard = HmCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pending Approvals',
                              style: HmTypography.base(
                                size: 16,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            HmListRow(
                              icon: HmIcon.profile,
                              title: 'Residency Requests',
                              trailing: HmStatusPill(
                                label: '$pendingMembers',
                                tone: pendingMembers > 0
                                    ? HmPillTone.error
                                    : HmPillTone.neutral,
                                compact: true,
                              ),
                              onTap: () => setState(() => _tabIndex = 2),
                            ),
                            const Divider(),
                            HmListRow(
                              icon: HmIcon.bed,
                              title: 'Unassigned Active Students',
                              trailing: HmStatusPill(
                                label:
                                    '${members.where((m) => m.role == UserRole.student && m.status == MembershipStatus.active && m.roomId == null).length}',
                                tone: HmPillTone.amber,
                                compact: true,
                              ),
                              onTap: () => setState(() => _tabIndex = 1),
                            ),
                          ],
                        ),
                      );
                      if (!wide) {
                        return Column(
                          children: [
                            occCard,
                            const SizedBox(height: 12),
                            pendingCard,
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: occCard),
                          const SizedBox(width: 14),
                          Expanded(flex: 2, child: pendingCard),
                        ],
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildHostels(
    AsyncValue<List<Hostel>> hostelsAsync,
    AsyncValue<List<Membership>> membersAsync,
    Membership? membership,
  ) {
    return hostelsAsync.when(
      loading: () => const HmLoadingView(message: 'Loading hostels...'),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: HmErrorView(
          title: 'Could not load hostels',
          message: e.toString(),
          onRetry: () => ref.invalidate(adminHostelsProvider),
        ),
      ),
      data: (hostels) {
        if (hostels.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: HmEmptyState(
              title: 'No hostels configured',
              message:
                  'Create a hostel with blocks and rooms to begin allocating beds.',
              actionLabel: membership == null ? null : '+ Create Hostel',
              onAction: membership == null
                  ? null
                  : () => _createHostelDialog(membership.organizationId),
            ),
          );
        }
        final activeHostel = hostels.firstWhere(
          (h) => h.id == _selectedHostelId,
          orElse: () => hostels.first,
        );
        final roomsAsync = ref.watch(adminRoomsProvider(activeHostel.id));
        final members = membersAsync.valueOrNull ?? const <Membership>[];

        return ListView(
          key: const ValueKey('admin_tab_hostels'),
          padding: const EdgeInsets.all(24),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hostels > ${activeHostel.name}',
                      style: HmTypography.base(
                        size: 12,
                        color: HmColors.textMuted,
                      ),
                    ),
                    Text(
                      activeHostel.name,
                      style: HmTypography.base(
                        size: 24,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${activeHostel.code}${activeHostel.location.isEmpty ? '' : ' · ${activeHostel.location}'} · ${activeHostel.totalCapacity} beds',
                      style: HmTypography.base(
                        size: 13,
                        color: HmColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 260,
                      child: HmDropdownField<String>(
                        key: ValueKey(
                          'hostel_dd_${activeHostel.id}_${hostels.length}',
                        ),
                        value: activeHostel.id,
                        items: [
                          for (final h in hostels)
                            DropdownMenuItem(
                              value: h.id,
                              child: Text(
                                h.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (id) => setState(() {
                          _selectedHostelId = id;
                          _selectedRoom = null;
                        }),
                      ),
                    ),
                    HmOutlinedButton(
                      label: 'Generate Hostel Code',
                      icon: HmIcon.qrCode,
                      fullWidth: false,
                      onPressed: membership == null
                          ? null
                          : () => _generateCode(
                              membership.organizationId,
                              activeHostel.id,
                            ),
                    ),
                    HmPrimaryButton(
                      label: '+ Create Hostel',
                      icon: HmIcon.building,
                      fullWidth: false,
                      onPressed: membership == null
                          ? null
                          : () =>
                                _createHostelDialog(membership.organizationId),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final tab in [
                  (0, 'Overview'),
                  (1, 'Room Allocation'),
                  (2, 'Residents'),
                ])
                  TextButton(
                    onPressed: () => setState(() => _hostelSubTab = tab.$1),
                    child: Text(
                      tab.$2,
                      style: HmTypography.base(
                        size: 14,
                        weight: _hostelSubTab == tab.$1
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: _hostelSubTab == tab.$1
                            ? HmColors.primary
                            : HmColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 16),
            roomsAsync.when(
              loading: () => const HmLoadingView(message: 'Loading rooms...'),
              error: (e, _) => HmErrorView(
                title: 'Could not load room grid',
                message: e.toString(),
              ),
              data: (rooms) {
                if (_hostelSubTab == 2) {
                  final hostelResidents = members
                      .where((m) => m.hostelId == activeHostel.id)
                      .toList();
                  if (hostelResidents.isEmpty) {
                    return const HmEmptyState(
                      title: 'No residents in this hostel',
                      message:
                          'Share an expiring hostel invite code so students can join.',
                    );
                  }
                  return HmCard(
                    child: Column(
                      children: [
                        for (final r in hostelResidents) ...[
                          HmListRow(
                            icon: HmIcon.profile,
                            title: r.displayName,
                            subtitle:
                                '${r.role.displayLabel} · Room ${r.roomNumber ?? 'Unassigned'}',
                            trailing: HmStatusPill(
                              label: r.status.label,
                              tone: r.status == MembershipStatus.active
                                  ? HmPillTone.success
                                  : HmPillTone.amber,
                              compact: true,
                            ),
                          ),
                          const Divider(),
                        ],
                      ],
                    ),
                  );
                }

                final totalBeds = rooms.fold<int>(
                  0,
                  (sum, r) => sum + r.capacity,
                );
                final allocated = rooms.fold<int>(
                  0,
                  (sum, r) => sum + r.occupiedCount,
                );
                final available = totalBeds - allocated;
                final floors = rooms.map((r) => r.floor).toSet().toList()
                  ..sort();

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 820;
                    final summary = HmCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Hostel Summary',
                            style: HmTypography.base(
                              size: 15,
                              weight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          HmStatCard(
                            icon: HmIcon.bed,
                            label: 'Total Beds',
                            value: '$totalBeds',
                          ),
                          const SizedBox(height: 10),
                          HmStatCard(
                            icon: HmIcon.users,
                            label: 'Allocated',
                            value: '$allocated',
                          ),
                          const SizedBox(height: 10),
                          HmStatCard(
                            icon: HmIcon.checkCircle,
                            label: 'Available Beds',
                            value: '$available',
                            backgroundColor: HmColors.primarySoft,
                          ),
                        ],
                      ),
                    );

                    final grid = HmCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              Text(
                                'Room Allocation',
                                style: HmTypography.base(
                                  size: 16,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              const Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  HmStatusPill(
                                    label: 'Available',
                                    tone: HmPillTone.success,
                                    compact: true,
                                  ),
                                  HmStatusPill(
                                    label: 'Partial',
                                    tone: HmPillTone.info,
                                    compact: true,
                                  ),
                                  HmStatusPill(
                                    label: 'Full',
                                    tone: HmPillTone.neutral,
                                    compact: true,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (rooms.isEmpty)
                            const HmEmptyState(
                              title: 'No rooms configured',
                              message: 'Add blocks and rooms to allocate beds.',
                            )
                          else
                            for (final f in floors) ...[
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 64,
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 12),
                                        child: Text(
                                          'Floor $f',
                                          style: HmTypography.base(
                                            size: 13,
                                            weight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          for (final room in rooms.where(
                                            (r) => r.floor == f,
                                          ))
                                            _RoomCell(
                                              room: room,
                                              selected:
                                                  _selectedRoom?.id == room.id,
                                              onTap: () => setState(
                                                () => _selectedRoom = room,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          if (_selectedRoom != null) ...[
                            const Divider(),
                            const SizedBox(height: 10),
                            Builder(
                              builder: (context) {
                                final currentRoom = rooms.firstWhere(
                                  (r) => r.id == _selectedRoom!.id,
                                  orElse: () => _selectedRoom!,
                                );
                                final occupants = members
                                    .where((m) => m.roomId == currentRoom.id)
                                    .map((m) => m.displayName)
                                    .toList();
                                return Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 12,
                                  runSpacing: 10,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Selected Room: ${currentRoom.roomNumber}  |  Occupied: ${currentRoom.occupiedCount}/${currentRoom.capacity}  |  Available: ${currentRoom.availableBeds}',
                                          style: HmTypography.base(
                                            size: 13,
                                            weight: FontWeight.w600,
                                          ),
                                        ),
                                        if (occupants.isNotEmpty)
                                          Text(
                                            'Occupants: ${occupants.join(', ')}',
                                            style: HmTypography.base(
                                              size: 12,
                                              color: HmColors.textSecondary,
                                            ),
                                          ),
                                      ],
                                    ),
                                    HmPrimaryButton(
                                      label: 'Assign Resident',
                                      icon: HmIcon.users,
                                      fullWidth: false,
                                      onPressed: currentRoom.availableBeds == 0
                                          ? null
                                          : () => _assignResidentDialog(
                                              currentRoom,
                                              members,
                                            ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    );

                    if (!wide) {
                      return Column(
                        children: [summary, const SizedBox(height: 12), grid],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 240, child: summary),
                        const SizedBox(width: 14),
                        Expanded(child: grid),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildPeople(
    AsyncValue<List<Membership>> membersAsync,
    AsyncValue<List<Hostel>> hostelsAsync,
    Membership? currentMembership,
  ) {
    final invitesAsync = ref.watch(adminStaffInvitesProvider);
    final feesAsync = ref.watch(adminFeeRecordsProvider);

    return ListView(
      key: const ValueKey('admin_tab_people'),
      padding: const EdgeInsets.all(24),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Team & Member Permissions',
                  style: HmTypography.base(size: 24, weight: FontWeight.w700),
                ),
                Text(
                  'Approve residency requests, manage roles, issue fee receipts, and invite staff.',
                  style: HmTypography.base(
                    size: 13,
                    color: HmColors.textSecondary,
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                HmOutlinedButton(
                  label: 'Assess Fee',
                  icon: HmIcon.fees,
                  fullWidth: false,
                  onPressed: currentMembership == null
                      ? null
                      : () => _createFeeDialog(
                          currentMembership.organizationId,
                          currentMembership.currencySymbol,
                          membersAsync.valueOrNull ?? const [],
                        ),
                ),
                HmOutlinedButton(
                  label: '+ Invite Staff',
                  icon: HmIcon.mail,
                  fullWidth: false,
                  onPressed: currentMembership == null
                      ? null
                      : () => _inviteStaffDialog(
                          currentMembership.organizationId,
                          hostelsAsync.valueOrNull ?? const [],
                        ),
                ),
                HmPrimaryButton(
                  label: '+ Create Account',
                  icon: HmIcon.users,
                  fullWidth: false,
                  onPressed: currentMembership == null
                      ? null
                      : () => _createMemberDialog(
                          currentMembership.organizationId,
                          hostelsAsync.valueOrNull ?? const [],
                        ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 18),
        membersAsync.when(
          loading: () => const HmLoadingView(message: 'Loading members...'),
          error: (e, _) => HmErrorView(
            title: 'Could not load members',
            message: e.toString(),
            onRetry: () => ref.invalidate(adminMembershipsProvider),
          ),
          data: (members) {
            if (members.isEmpty) {
              return const HmEmptyState(
                title: 'No members yet',
                message:
                    'Create a student or staff account, invite staff, or share a hostel invite code.',
              );
            }
            final hostelsList = hostelsAsync.valueOrNull ?? const <Hostel>[];
            final query = _memberSearchQuery.trim().toLowerCase();
            final filteredMembers = members.where((m) {
              if (_memberRoleFilter != null && m.role != _memberRoleFilter) {
                return false;
              }
              if (query.isEmpty) return true;
              final hay = [
                m.displayName,
                m.memberEmail ?? '',
                m.hostelName ?? '',
                m.roomNumber ?? '',
                m.role.displayLabel,
              ].join(' ').toLowerCase();
              return hay.contains(query);
            }).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HmCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      HmTextField(
                        controller: _memberSearchCtrl,
                        hintText: 'Search by name, email, hostel, or room...',
                        prefixIcon: HmIcon.search,
                        onChanged: (v) =>
                            setState(() => _memberSearchQuery = v),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ChoiceChip(
                            label: Text('All (${members.length})'),
                            selected: _memberRoleFilter == null,
                            onSelected: (_) =>
                                setState(() => _memberRoleFilter = null),
                          ),
                          for (final role in [
                            UserRole.student,
                            UserRole.warden,
                            UserRole.maintenance,
                            UserRole.messManager,
                            UserRole.superAdmin,
                          ])
                            ChoiceChip(
                              label: Text(
                                '${role.displayLabel} (${members.where((m) => m.role == role).length})',
                              ),
                              selected: _memberRoleFilter == role,
                              onSelected: (_) =>
                                  setState(() => _memberRoleFilter = role),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (filteredMembers.isEmpty)
                  const HmEmptyState(
                    title: 'No matching members',
                    message: 'Try clearing the search or role filter.',
                  )
                else
                  HmCard(
                    child: Column(
                      children: [
                        for (final m in filteredMembers) ...[
                          LayoutBuilder(
                            builder: (_, constraints) {
                              final wide = constraints.maxWidth >= 560;
                              final info = Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${m.displayName} · ${m.role.displayLabel}',
                                    style: HmTypography.base(
                                      size: 14,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${m.memberEmail ?? m.userId.substring(0, m.userId.length.clamp(0, 8))} · ${m.hostelName ?? 'All Hostels'} · Room ${m.roomNumber ?? 'Unassigned'}',
                                    style: HmTypography.base(
                                      size: 12,
                                      color: HmColors.textMuted,
                                    ),
                                  ),
                                ],
                              );
                              final actions = Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  HmStatusPill(
                                    label: m.status.label,
                                    tone: m.status == MembershipStatus.active
                                        ? HmPillTone.success
                                        : m.status == MembershipStatus.pending
                                        ? HmPillTone.amber
                                        : HmPillTone.error,
                                    compact: true,
                                  ),
                                  if (m.status == MembershipStatus.pending) ...[
                                    HmPrimaryButton(
                                      label: 'Approve',
                                      fullWidth: false,
                                      onPressed: () async {
                                        try {
                                          await ref
                                              .read(adminRepositoryProvider)
                                              .reviewPendingMembership(
                                                membershipId: m.id,
                                                approve: true,
                                              );
                                          ref.invalidate(
                                            adminMembershipsProvider,
                                          );
                                        } catch (e) {
                                          if (mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(e.toString()),
                                              ),
                                            );
                                          }
                                        }
                                      },
                                    ),
                                    HmOutlinedButton(
                                      label: 'Decline',
                                      fullWidth: false,
                                      borderColor: HmColors.error,
                                      foregroundColor: HmColors.error,
                                      onPressed: () async {
                                        try {
                                          await ref
                                              .read(adminRepositoryProvider)
                                              .reviewPendingMembership(
                                                membershipId: m.id,
                                                approve: false,
                                              );
                                          ref.invalidate(
                                            adminMembershipsProvider,
                                          );
                                        } catch (e) {
                                          if (mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(e.toString()),
                                              ),
                                            );
                                          }
                                        }
                                      },
                                    ),
                                  ] else ...[
                                    if (m.memberEmail != null &&
                                        m.memberEmail!.trim().isNotEmpty)
                                      IconButton(
                                        tooltip: 'Send password reset email',
                                        onPressed: () =>
                                            _confirmAndSendPasswordReset(
                                              currentMembership
                                                      ?.organizationId ??
                                                  m.organizationId,
                                              m.memberEmail!,
                                              m.displayName,
                                            ),
                                        icon: const HmSvgIcon(
                                          HmIcon.lock,
                                          size: 18,
                                        ),
                                      ),
                                    IconButton(
                                      tooltip: 'Edit role, hostel & status',
                                      onPressed: () => _editMemberRoleDialog(
                                        m,
                                        hostelsList,
                                        currentMembership?.organizationId ??
                                            m.organizationId,
                                      ),
                                      icon: const HmSvgIcon(
                                        HmIcon.edit,
                                        size: 18,
                                      ),
                                    ),
                                  ],
                                ],
                              );

                              if (!wide) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    info,
                                    const SizedBox(height: 8),
                                    actions,
                                  ],
                                );
                              }
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(child: info),
                                  const SizedBox(width: 8),
                                  actions,
                                ],
                              );
                            },
                          ),
                          const Divider(),
                        ],
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        Text(
          'Pending Staff Invitations',
          style: HmTypography.base(size: 16, weight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        invitesAsync.when(
          loading: () => const HmLoadingView(message: 'Loading invites...'),
          error: (e, _) => HmErrorView(
            title: 'Could not load staff invites',
            message: e.toString(),
          ),
          data: (invites) {
            if (invites.isEmpty) {
              return const HmEmptyState(
                title: 'No staff invitations',
                message:
                    'Invited wardens, mess, and maintenance staff appear here.',
              );
            }
            return HmCard(
              child: Column(
                children: [
                  for (final inv in invites) ...[
                    HmListRow(
                      icon: HmIcon.mail,
                      title: inv.email,
                      subtitle: '${inv.role.displayLabel} · ${inv.status}',
                      trailing: HmStatusPill(label: inv.status, compact: true),
                    ),
                    const Divider(),
                  ],
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 18),
        Text(
          'Fee Ledger & Verified Receipts',
          style: HmTypography.base(size: 16, weight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        feesAsync.when(
          loading: () => const HmLoadingView(message: 'Loading fee ledger...'),
          error: (e, _) => HmErrorView(
            title: 'Could not load fee ledger',
            message: e.toString(),
          ),
          data: (fees) {
            if (fees.isEmpty) {
              return const HmEmptyState(
                title: 'No fee records issued yet',
                message:
                    'Assess semester fees above to record verified payments.',
              );
            }
            return HmCard(
              child: Column(
                children: [
                  for (final f in fees.take(10)) ...[
                    LayoutBuilder(
                      builder: (_, constraints) {
                        final wide = constraints.maxWidth >= 460;
                        final info = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              f.semesterLabel,
                              style: HmTypography.base(
                                size: 14,
                                weight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Due: ${f.currencySymbol} ${f.amountDue.toStringAsFixed(0)} · Paid: ${f.currencySymbol} ${f.amountPaid.toStringAsFixed(0)}',
                              style: HmTypography.base(
                                size: 12,
                                color: HmColors.textMuted,
                              ),
                            ),
                          ],
                        );
                        final actions = Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            HmStatusPill(
                              label: f.status.toUpperCase(),
                              tone: f.status == 'paid'
                                  ? HmPillTone.success
                                  : HmPillTone.amber,
                              compact: true,
                            ),
                            if (f.status != 'paid')
                              HmOutlinedButton(
                                label: 'Issue Receipt',
                                fullWidth: false,
                                onPressed: () => _issueReceiptDialog(f),
                              ),
                          ],
                        );
                        if (!wide) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              info,
                              const SizedBox(height: 8),
                              actions,
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: info),
                            const SizedBox(width: 8),
                            actions,
                          ],
                        );
                      },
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

  Widget _buildProfile(Profile? profile, Membership? membership) {
    final auditAsync = ref.watch(adminAuditProvider);
    final fmt = DateFormat('d MMM, h:mm a');

    return ListView(
      key: const ValueKey('admin_tab_profile'),
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          'Admin Profile',
          style: HmTypography.base(size: 24, weight: FontWeight.w700),
        ),
        Text(
          'Your account, audit history, and organization settings.',
          style: HmTypography.base(size: 13, color: HmColors.textSecondary),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 780;
            final left = HmCard(
              child: Column(
                children: [
                  HmAvatar(
                    fullName: profile?.fullName ?? 'Admin',
                    imageUrl: profile?.avatarUrl,
                    size: 96,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    profile?.fullName ?? 'Super Admin',
                    style: HmTypography.base(size: 18, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  const HmStatusPill(label: 'Super Admin'),
                  const SizedBox(height: 12),
                  if (profile?.email != null)
                    Text(
                      profile!.email,
                      style: HmTypography.base(
                        size: 13,
                        color: HmColors.textSecondary,
                      ),
                    ),
                ],
              ),
            );
            final right = Column(
              children: [
                HmCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recent Audit Log',
                        style: HmTypography.base(
                          size: 15,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      auditAsync.when(
                        loading: () => const HmLoadingView(
                          message: 'Loading audit log...',
                        ),
                        error: (e, _) => HmErrorView(
                          title: 'Could not load audit log',
                          message: e.toString(),
                        ),
                        data: (events) {
                          if (events.isEmpty) {
                            return const HmEmptyState(
                              title: 'No audit events recorded',
                              message:
                                  'Administrative actions are logged automatically.',
                            );
                          }
                          return Column(
                            children: [
                              for (final ev in events.take(6))
                                HmListRow(
                                  icon: HmIcon.document,
                                  title: '${ev.action} (${ev.targetTable})',
                                  subtitle:
                                      '${ev.actorName} · ${fmt.format(ev.createdAt)}',
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                HmCard(
                  child: HmListRow(
                    icon: HmIcon.signOut,
                    title: 'Sign Out',
                    subtitle: 'Log out from your Super Admin account.',
                    iconColor: HmColors.error,
                    iconBackgroundColor: HmColors.errorSoft,
                    titleColor: HmColors.error,
                    onTap: () async {
                      await ref.read(authRepositoryProvider).signOut();
                      if (context.mounted) context.go('/sign-in');
                    },
                  ),
                ),
              ],
            );

            if (!wide) {
              return Column(
                children: [left, const SizedBox(height: 12), right],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 280, child: left),
                const SizedBox(width: 16),
                Expanded(child: right),
              ],
            );
          },
        ),
      ],
    );
  }

  Future<void> _generateCode(String orgId, String hostelId) async {
    try {
      final code = await ref
          .read(adminRepositoryProvider)
          .generateHostelInviteCode(
            organizationId: orgId,
            hostelId: hostelId,
            validFor: const Duration(hours: 72),
          );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Hostel Invite Code'),
          content: SelectableText(
            'Share this 72-hour code with incoming students:\n\n$code',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _assignResidentDialog(
    Room room,
    List<Membership> members,
  ) async {
    final eligible =
        members
            .where(
              (m) =>
                  m.role == UserRole.student &&
                  m.status == MembershipStatus.active &&
                  m.roomId != room.id,
            )
            .toList()
          ..sort((a, b) {
            final aUnassigned = a.roomId == null ? 0 : 1;
            final bUnassigned = b.roomId == null ? 0 : 1;
            if (aUnassigned != bUnassigned) {
              return aUnassigned.compareTo(bUnassigned);
            }
            return a.displayName.compareTo(b.displayName);
          });
    if (eligible.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No eligible active students available.')),
      );
      return;
    }
    var chosen = eligible.first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Assign to Room ${room.roomNumber}'),
          content: HmDropdownField<Membership>(
            label: 'Select resident',
            value: chosen,
            items: [
              for (final m in eligible)
                DropdownMenuItem(
                  value: m,
                  child: Text(
                    m.roomNumber == null
                        ? m.displayName
                        : '${m.displayName} (currently ${m.roomNumber})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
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
      final prevHostelId = chosen.hostelId;
      try {
        await ref
            .read(adminRepositoryProvider)
            .assignResidentToRoom(membershipId: chosen.id, roomId: room.id);
        ref.invalidate(adminRoomsProvider(room.hostelId));
        if (prevHostelId != null &&
            prevHostelId.isNotEmpty &&
            prevHostelId != room.hostelId) {
          ref.invalidate(adminRoomsProvider(prevHostelId));
        }
        ref.invalidate(adminMembershipsProvider);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }
  }

  Future<void> _editMemberRoleDialog(
    Membership member,
    List<Hostel> hostels,
    String orgId,
  ) async {
    var role = member.role;
    var status = member.status;
    var hostelId = member.hostelId ?? '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text('Manage ${member.displayName}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HmDropdownField<UserRole>(
                  label: 'Role',
                  value: role,
                  items: [
                    for (final r in UserRole.values)
                      DropdownMenuItem(value: r, child: Text(r.displayLabel)),
                  ],
                  onChanged: (v) {
                    if (v != null) setS(() => role = v);
                  },
                ),
                const SizedBox(height: 10),
                HmDropdownField<MembershipStatus>(
                  label: 'Status',
                  value: status,
                  items: [
                    for (final s in MembershipStatus.values)
                      DropdownMenuItem(value: s, child: Text(s.label)),
                  ],
                  onChanged: (v) {
                    if (v != null) setS(() => status = v);
                  },
                ),
                if (hostels.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  HmDropdownField<String>(
                    label: 'Assigned Hostel',
                    value: hostels.any((h) => h.id == hostelId) ? hostelId : '',
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('All Hostels / None'),
                      ),
                      for (final h in hostels)
                        DropdownMenuItem(
                          value: h.id,
                          child: Text(
                            '${h.name} (${h.code})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) setS(() => hostelId = v);
                    },
                  ),
                ],
                if (member.memberEmail != null &&
                    member.memberEmail!.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  HmOutlinedButton(
                    label: 'Send Password Reset Email',
                    icon: HmIcon.lock,
                    onPressed: () {
                      Navigator.of(ctx).pop(false);
                      _confirmAndSendPasswordReset(
                        orgId,
                        member.memberEmail!,
                        member.displayName,
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      try {
        await ref
            .read(adminRepositoryProvider)
            .updateMemberRole(
              membershipId: member.id,
              role: role,
              status: status,
              hostelId: hostels.isNotEmpty ? hostelId : null,
            );
        ref.invalidate(adminMembershipsProvider);
        ref.invalidate(adminAuditProvider);
        if (member.hostelId != null && member.hostelId!.isNotEmpty) {
          ref.invalidate(adminRoomsProvider(member.hostelId!));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }
  }

  Future<void> _confirmAndSendPasswordReset(
    String orgId,
    String email,
    String displayName,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Member Password'),
        content: Text(
          'Send a password reset link to $email for $displayName?\n\nThey will receive an email from Firebase Auth to choose a new password.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Send Reset Link'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ref
          .read(adminRepositoryProvider)
          .sendMemberPasswordReset(
            organizationId: orgId,
            email: email,
            memberName: displayName,
          );
      ref.invalidate(adminAuditProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Password reset email sent to $email')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _createHostelDialog(String orgId) async {
    final created = await showDialog<Hostel>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CreateHostelDialog(orgId: orgId),
    );

    if (created != null && mounted) {
      setState(() {
        _selectedHostelId = created.id;
        _selectedRoom = null;
      });
      ref.invalidate(adminHostelsProvider);
      ref.invalidate(adminAuditProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Created ${created.name} (${created.code}) with ${created.totalCapacity} beds.',
          ),
        ),
      );
    }
  }

  Future<void> _createMemberDialog(String orgId, List<Hostel> hostels) async {
    final initialHostelId = hostels.isNotEmpty
        ? (_selectedHostelId != null &&
                  hostels.any((h) => h.id == _selectedHostelId)
              ? _selectedHostelId
              : hostels.first.id)
        : null;
    final created = await showDialog<Membership>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CreateMemberDialog(
        orgId: orgId,
        hostels: hostels,
        initialHostelId: initialHostelId,
      ),
    );

    if (created != null && mounted) {
      ref.invalidate(adminMembershipsProvider);
      ref.invalidate(adminAuditProvider);
      if (created.hostelId != null && created.hostelId!.isNotEmpty) {
        ref.invalidate(adminRoomsProvider(created.hostelId!));
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Created ${created.role.displayLabel} account for ${created.displayName} (${created.memberEmail ?? ''}).',
          ),
        ),
      );
    }
  }

  Future<void> _createFeeDialog(
    String orgId,
    String currencySymbol,
    List<Membership> members,
  ) async {
    final students = members
        .where(
          (m) =>
              m.role == UserRole.student && m.status == MembershipStatus.active,
        )
        .toList();
    if (students.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active students to assess fees for.')),
      );
      return;
    }
    var chosen = students.first;
    final labelCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Assess Resident Fee'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                HmDropdownField<Membership>(
                  label: 'Student',
                  value: chosen,
                  items: [
                    for (final s in students)
                      DropdownMenuItem(value: s, child: Text(s.displayName)),
                  ],
                  onChanged: (v) {
                    if (v != null) setS(() => chosen = v);
                  },
                ),
                const SizedBox(height: 10),
                HmTextField(
                  controller: labelCtrl,
                  label: 'Semester / Fee label',
                  hintText: 'e.g., Semester Hostel Fee',
                ),
                const SizedBox(height: 10),
                HmTextField(
                  controller: amountCtrl,
                  label: 'Amount due ($currencySymbol)',
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Create Fee'),
            ),
          ],
        ),
      ),
    );
    final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
    if (ok == true && labelCtrl.text.trim().isNotEmpty && amt > 0) {
      try {
        await ref
            .read(adminRepositoryProvider)
            .createFeeRecord(
              organizationId: orgId,
              studentId: chosen.userId,
              semesterLabel: labelCtrl.text,
              amountDue: amt,
              currencySymbol: currencySymbol,
              dueDate: DateTime.now().add(const Duration(days: 30)),
            );
        ref.invalidate(adminFeeRecordsProvider);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }
    labelCtrl.dispose();
    amountCtrl.dispose();
  }

  Future<void> _issueReceiptDialog(FeeRecord fee) async {
    final remaining = (fee.amountDue - fee.amountPaid).clamp(
      0.0,
      fee.amountDue,
    );
    final amountCtrl = TextEditingController(
      text: remaining.toStringAsFixed(0),
    );
    final detailsCtrl = TextEditingController(text: fee.semesterLabel);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Issue Verified Receipt'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HmTextField(
              controller: amountCtrl,
              label: 'Verified amount (${fee.currencySymbol})',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            HmTextField(controller: detailsCtrl, label: 'Receipt details'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Issue Receipt'),
          ),
        ],
      ),
    );
    final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
    if (ok == true && amt > 0) {
      try {
        await ref
            .read(adminRepositoryProvider)
            .issueFeeReceipt(
              feeRecordId: fee.id,
              amount: amt,
              details: detailsCtrl.text,
            );
        ref.invalidate(adminFeeRecordsProvider);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }
    amountCtrl.dispose();
    detailsCtrl.dispose();
  }

  Future<void> _inviteStaffDialog(String orgId, List<Hostel> hostels) async {
    final emailCtrl = TextEditingController();
    var role = UserRole.warden;
    String? hostelId = hostels.isNotEmpty ? hostels.first.id : null;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Invite Staff Member'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                HmTextField(
                  controller: emailCtrl,
                  label: 'Staff email',
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 10),
                HmDropdownField<UserRole>(
                  label: 'Role',
                  value: role,
                  items: const [
                    DropdownMenuItem(
                      value: UserRole.warden,
                      child: Text('Warden'),
                    ),
                    DropdownMenuItem(
                      value: UserRole.messManager,
                      child: Text('Mess Manager'),
                    ),
                    DropdownMenuItem(
                      value: UserRole.maintenance,
                      child: Text('Maintenance Staff'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setS(() => role = v);
                  },
                ),
                if (hostels.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  HmDropdownField<String>(
                    label: 'Assigned Hostel',
                    value: hostelId,
                    items: [
                      for (final h in hostels)
                        DropdownMenuItem(value: h.id, child: Text(h.name)),
                    ],
                    onChanged: (v) => setS(() => hostelId = v),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Send Invite'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && emailCtrl.text.trim().isNotEmpty) {
      try {
        await ref
            .read(adminRepositoryProvider)
            .inviteStaff(
              organizationId: orgId,
              email: emailCtrl.text,
              role: role,
              hostelId: hostelId,
            );
        ref.invalidate(adminStaffInvitesProvider);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }
    emailCtrl.dispose();
  }
}

class _CreateHostelDialog extends ConsumerStatefulWidget {
  const _CreateHostelDialog({required this.orgId});
  final String orgId;

  @override
  ConsumerState<_CreateHostelDialog> createState() =>
      _CreateHostelDialogState();
}

class _CreateHostelDialogState extends ConsumerState<_CreateHostelDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _blockCtrl = TextEditingController(text: 'Block A');
  final _floorsCtrl = TextEditingController(text: '3');
  final _roomsCtrl = TextEditingController(text: '8');
  final _bedsCtrl = TextEditingController(text: '3');
  final _wardenPhoneCtrl = TextEditingController();
  final _officePhoneCtrl = TextEditingController();
  bool _submitting = false;
  String? _dialogError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _locationCtrl.dispose();
    _blockCtrl.dispose();
    _floorsCtrl.dispose();
    _roomsCtrl.dispose();
    _bedsCtrl.dispose();
    _wardenPhoneCtrl.dispose();
    _officePhoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final floors = int.tryParse(_floorsCtrl.text.trim()) ?? 1;
    final perFloor = int.tryParse(_roomsCtrl.text.trim()) ?? 1;
    final beds = int.tryParse(_bedsCtrl.text.trim()) ?? 1;
    if (floors * perFloor > 400) {
      setState(
        () => _dialogError =
            'Total rooms (floors × rooms/floor) must be 400 or fewer.',
      );
      return;
    }
    setState(() {
      _submitting = true;
      _dialogError = null;
    });
    try {
      final hostel = await ref
          .read(adminRepositoryProvider)
          .createHostel(
            organizationId: widget.orgId,
            name: _nameCtrl.text,
            code: _codeCtrl.text,
            location: _locationCtrl.text,
            firstBlockName: _blockCtrl.text,
            floorCount: floors,
            roomsPerFloor: perFloor,
            bedsPerRoom: beds,
            wardenPhone: _wardenPhoneCtrl.text,
            officePhone: _officePhoneCtrl.text,
          );
      if (mounted) Navigator.of(context).pop(hostel);
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _dialogError = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create New Hostel'),
      content: SizedBox(
        width: 480,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 340;
            final codeField = HmTextField(
              controller: _codeCtrl,
              label: 'Hostel code',
              hintText: 'e.g., JBH',
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Code is required.' : null,
            );
            final blockField = HmTextField(
              controller: _blockCtrl,
              label: 'First block name',
              hintText: 'Block A',
            );
            final floorsField = HmTextField(
              controller: _floorsCtrl,
              label: 'Floors',
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = int.tryParse((v ?? '').trim()) ?? 0;
                return n < 1 ? 'Min 1' : null;
              },
            );
            final roomsField = HmTextField(
              controller: _roomsCtrl,
              label: 'Rooms / floor',
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = int.tryParse((v ?? '').trim()) ?? 0;
                return n < 1 ? 'Min 1' : null;
              },
            );
            final bedsField = HmTextField(
              controller: _bedsCtrl,
              label: 'Beds / room',
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = int.tryParse((v ?? '').trim()) ?? 0;
                return n < 1 ? 'Min 1' : null;
              },
            );
            final wardenPhoneField = HmTextField(
              controller: _wardenPhoneCtrl,
              label: 'Warden phone (optional)',
              keyboardType: TextInputType.phone,
            );
            final officePhoneField = HmTextField(
              controller: _officePhoneCtrl,
              label: 'Office phone (optional)',
              keyboardType: TextInputType.phone,
            );

            return SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_dialogError != null) ...[
                      HmErrorView(
                        title: 'Could not create hostel',
                        message: _dialogError!,
                      ),
                      const SizedBox(height: 12),
                    ],
                    HmTextField(
                      controller: _nameCtrl,
                      label: 'Hostel name',
                      hintText: 'e.g., Junior Boys Hostel',
                      prefixIcon: HmIcon.building,
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? 'Hostel name is required.'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    if (compact) ...[
                      codeField,
                      const SizedBox(height: 10),
                      blockField,
                    ] else
                      Row(
                        children: [
                          Expanded(child: codeField),
                          const SizedBox(width: 10),
                          Expanded(child: blockField),
                        ],
                      ),
                    const SizedBox(height: 10),
                    HmTextField(
                      controller: _locationCtrl,
                      label: 'Campus zone / location',
                      hintText: 'e.g., Baddi, Himachal Pradesh',
                      prefixIcon: HmIcon.location,
                    ),
                    const SizedBox(height: 10),
                    if (compact) ...[
                      floorsField,
                      const SizedBox(height: 10),
                      roomsField,
                      const SizedBox(height: 10),
                      bedsField,
                    ] else
                      Row(
                        children: [
                          Expanded(child: floorsField),
                          const SizedBox(width: 8),
                          Expanded(child: roomsField),
                          const SizedBox(width: 8),
                          Expanded(child: bedsField),
                        ],
                      ),
                    const SizedBox(height: 10),
                    if (compact) ...[
                      wardenPhoneField,
                      const SizedBox(height: 10),
                      officePhoneField,
                    ] else
                      Row(
                        children: [
                          Expanded(child: wardenPhoneField),
                          const SizedBox(width: 10),
                          Expanded(child: officePhoneField),
                        ],
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        HmPrimaryButton(
          label: 'Create Hostel',
          fullWidth: false,
          isLoading: _submitting,
          onPressed: _submitting ? null : _submit,
        ),
      ],
    );
  }
}

class _CreateMemberDialog extends ConsumerStatefulWidget {
  const _CreateMemberDialog({
    required this.orgId,
    required this.hostels,
    this.initialHostelId,
  });

  final String orgId;
  final List<Hostel> hostels;
  final String? initialHostelId;

  @override
  ConsumerState<_CreateMemberDialog> createState() =>
      _CreateMemberDialogState();
}

class _CreateMemberDialogState extends ConsumerState<_CreateMemberDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _rollNoCtrl = TextEditingController();
  UserRole _role = UserRole.student;
  bool _obscurePassword = true;
  String? _hostelId;
  String? _selectedRoomId;
  final _roomFutures = <String, Future<List<Room>>>{};
  bool _submitting = false;
  String? _dialogError;

  @override
  void initState() {
    super.initState();
    _hostelId = widget.initialHostelId;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _phoneCtrl.dispose();
    _rollNoCtrl.dispose();
    super.dispose();
  }

  Future<List<Room>> _loadRoomsFor(String hId) {
    return _roomFutures.putIfAbsent(
      hId,
      () => ref.read(adminRepositoryProvider).fetchRooms(hId),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _dialogError = null;
    });
    try {
      final member = await ref
          .read(adminRepositoryProvider)
          .createMemberAccount(
            organizationId: widget.orgId,
            fullName: _nameCtrl.text,
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
            role: _role,
            hostelId: _hostelId,
            roomId: _role == UserRole.student ? _selectedRoomId : null,
            phone: _phoneCtrl.text,
            studentRollNo: _role == UserRole.student ? _rollNoCtrl.text : null,
          );
      if (mounted) Navigator.of(context).pop(member);
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _dialogError = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create Member Account'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Provision an active Student, Warden, Maintenance Staff, or Mess Manager account immediately without signing out.',
                  style: HmTypography.base(
                    size: 12,
                    color: HmColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                if (_dialogError != null) ...[
                  HmErrorView(
                    title: 'Account creation failed',
                    message: _dialogError!,
                  ),
                  const SizedBox(height: 12),
                ],
                HmDropdownField<UserRole>(
                  label: 'Account Role',
                  value: _role,
                  items: const [
                    DropdownMenuItem(
                      value: UserRole.student,
                      child: Text('Student'),
                    ),
                    DropdownMenuItem(
                      value: UserRole.warden,
                      child: Text('Warden'),
                    ),
                    DropdownMenuItem(
                      value: UserRole.maintenance,
                      child: Text('Maintenance Staff'),
                    ),
                    DropdownMenuItem(
                      value: UserRole.messManager,
                      child: Text('Mess Manager'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _role = v;
                        if (_role != UserRole.student) {
                          _selectedRoomId = null;
                        }
                      });
                    }
                  },
                ),
                const SizedBox(height: 10),
                HmTextField(
                  controller: _nameCtrl,
                  label: 'Full name',
                  hintText: 'e.g., Aarav Sharma',
                  prefixIcon: HmIcon.profile,
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Full name is required.'
                      : null,
                ),
                const SizedBox(height: 10),
                HmTextField(
                  controller: _emailCtrl,
                  label: 'Institutional email',
                  hintText: 'name@gmail.com',
                  prefixIcon: HmIcon.mail,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    final val = (v ?? '').trim();
                    return val.isEmpty || !val.contains('@')
                        ? 'Enter a valid email.'
                        : null;
                  },
                ),
                const SizedBox(height: 10),
                HmTextField(
                  controller: _passwordCtrl,
                  label: 'Initial password',
                  hintText: 'Minimum 8 characters',
                  prefixIcon: HmIcon.lock,
                  obscureText: _obscurePassword,
                  suffix: IconButton(
                    tooltip: _obscurePassword
                        ? 'Show password'
                        : 'Hide password',
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    icon: HmSvgIcon(
                      _obscurePassword ? HmIcon.eye : HmIcon.eyeOff,
                      size: 18,
                      color: HmColors.textMuted,
                    ),
                  ),
                  validator: (v) => (v ?? '').length < 8
                      ? 'Password must be at least 8 characters.'
                      : null,
                ),
                if (widget.hostels.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  HmDropdownField<String>(
                    label: 'Assigned Hostel',
                    value: _hostelId ?? '',
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('All Hostels / Unassigned'),
                      ),
                      for (final h in widget.hostels)
                        DropdownMenuItem(
                          value: h.id,
                          child: Text(
                            '${h.name} (${h.code})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) => setState(() {
                      _hostelId = (v == null || v.isEmpty) ? null : v;
                      _selectedRoomId = null;
                    }),
                  ),
                ],
                if (_role == UserRole.student) ...[
                  const SizedBox(height: 10),
                  HmTextField(
                    controller: _rollNoCtrl,
                    label: 'Student Roll / Reg No (optional)',
                    hintText: 'e.g., BUEST-2026-001',
                    prefixIcon: HmIcon.digitalId,
                  ),
                  if (_hostelId != null && _hostelId!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    FutureBuilder<List<Room>>(
                      future: _loadRoomsFor(_hostelId!),
                      builder: (ctx, snap) {
                        final rooms = (snap.data ?? const <Room>[])
                            .where((r) => r.availableBeds > 0)
                            .toList();
                        if (snap.connectionState == ConnectionState.waiting) {
                          return Text(
                            'Loading available rooms...',
                            style: HmTypography.base(
                              size: 12,
                              color: HmColors.textMuted,
                            ),
                          );
                        }
                        if (rooms.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        final safeRoomValue =
                            rooms.any((r) => r.id == _selectedRoomId)
                            ? _selectedRoomId!
                            : '';
                        return HmDropdownField<String>(
                          key: ValueKey('room_dd_${_hostelId}_$safeRoomValue'),
                          label: 'Assign Room (optional)',
                          value: safeRoomValue,
                          items: [
                            const DropdownMenuItem(
                              value: '',
                              child: Text('Unassigned (allocate later)'),
                            ),
                            for (final r in rooms)
                              DropdownMenuItem(
                                value: r.id,
                                child: Text(
                                  '${r.roomNumber} (${r.availableBeds} beds free)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) => setState(
                            () => _selectedRoomId = (v == null || v.isEmpty)
                                ? null
                                : v,
                          ),
                        );
                      },
                    ),
                  ],
                ],
                const SizedBox(height: 10),
                HmTextField(
                  controller: _phoneCtrl,
                  label: 'Phone number (optional)',
                  prefixIcon: HmIcon.phone,
                  keyboardType: TextInputType.phone,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        HmPrimaryButton(
          label: 'Create Account',
          fullWidth: false,
          isLoading: _submitting,
          onPressed: _submitting ? null : _submit,
        ),
      ],
    );
  }
}

class _HostelProgressRow extends StatelessWidget {
  const _HostelProgressRow({required this.hostel, required this.occupied});
  final Hostel hostel;
  final int occupied;

  @override
  Widget build(BuildContext context) {
    final ratio = hostel.totalCapacity == 0
        ? 0.0
        : (occupied / hostel.totalCapacity).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                hostel.name,
                style: HmTypography.base(size: 14, weight: FontWeight.w600),
              ),
            ),
            Text(
              '$occupied / ${hostel.totalCapacity} beds (${(ratio * 100).toStringAsFixed(1)}%)',
              style: HmTypography.base(
                size: 12,
                weight: FontWeight.w600,
                color: HmColors.textSecondary,
                tabular: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: HmColors.surfaceMuted,
            color: HmColors.primary,
          ),
        ),
      ],
    );
  }
}

class _RoomCell extends StatelessWidget {
  const _RoomCell({
    required this.room,
    required this.selected,
    required this.onTap,
  });

  final Room room;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = room.isFull
        ? HmColors.surfaceMuted
        : room.isPartiallyOccupied
        ? HmColors.infoSoft
        : HmColors.successSoft;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 78,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? HmColors.primary : HmColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              room.roomNumber,
              style: HmTypography.base(size: 12, weight: FontWeight.w700),
            ),
            Text(
              '${room.occupiedCount}/${room.capacity}',
              style: HmTypography.base(
                size: 11,
                color: HmColors.textSecondary,
                tabular: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
