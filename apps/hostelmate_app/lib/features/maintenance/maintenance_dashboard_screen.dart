import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/models/operations_models.dart';
import '../../core/models/organization_models.dart';
import '../../core/providers/app_providers.dart';

final maintenanceJobsProvider = FutureProvider<List<RepairRequest>>((
  ref,
) async {
  final membership = ref.watch(currentMembershipProvider).valueOrNull;
  final hostelId = membership?.hostelId;
  if (hostelId != null && hostelId.isNotEmpty) {
    return ref
        .watch(operationsRepositoryProvider)
        .fetchRepairs(hostelId: hostelId);
  }
  return ref
      .watch(operationsRepositoryProvider)
      .fetchRepairs(assignedToMeOnly: true);
});

/// Anchored to Board 10: Maintenance Staff Dashboard, Work Order, Resolution, Profile.
class MaintenanceDashboardScreen extends ConsumerStatefulWidget {
  const MaintenanceDashboardScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  ConsumerState<MaintenanceDashboardScreen> createState() =>
      _MaintenanceDashboardScreenState();
}

class _MaintenanceDashboardScreenState
    extends ConsumerState<MaintenanceDashboardScreen> {
  late int _tabIndex;
  RepairRequest? _selectedJob;
  bool _resolvingMode = false;
  final _notesCtrl = TextEditingController();
  final _materialsCtrl = TextEditingController();
  Uint8List? _afterPhotoBytes;
  String? _afterPhotoMime;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 3);
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    _materialsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(unreadNotificationsCountProvider);
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final membership = ref.watch(currentMembershipProvider).valueOrNull;
    final jobsAsync = ref.watch(maintenanceJobsProvider);

    return HmStaffTopNavShell(
      roleBadge: 'MAINTENANCE STAFF',
      variant: HmTopNavVariant.solidTealBar,
      unreadCount: unread,
      onNotificationTap: () => context.push('/inbox'),
      currentIndex: _tabIndex,
      onSelect: (idx) => setState(() {
        _tabIndex = idx;
        _selectedJob = null;
        _resolvingMode = false;
      }),
      items: const [
        HmNavItem(
          label: 'Home',
          icon: HmIcon.home,
          activeIcon: HmIcon.homeActive,
        ),
        HmNavItem(label: 'Jobs', icon: HmIcon.repair),
        HmNavItem(label: 'History', icon: HmIcon.history),
        HmNavItem(
          label: 'Profile',
          icon: HmIcon.profile,
          activeIcon: HmIcon.profileActive,
        ),
      ],
      body: switch (_tabIndex) {
        0 => _buildShiftDashboard(jobsAsync, profile),
        1 => _buildJobsOrDetail(jobsAsync),
        2 => _buildHistory(jobsAsync),
        _ => _buildProfile(profile, membership, jobsAsync),
      },
    );
  }

  Widget _buildShiftDashboard(
    AsyncValue<List<RepairRequest>> jobsAsync,
    Profile? profile,
  ) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Shift Dashboard',
                    style: HmTypography.base(size: 22, weight: FontWeight.w700),
                  ),
                  Text(
                    "Today's shift overview and assigned maintenance jobs",
                    style: HmTypography.base(
                      size: 13,
                      color: HmColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            HmStatusPill(
              label: profile?.dutyShift ?? 'Shift configured by admin',
              tone: HmPillTone.primarySoft,
            ),
          ],
        ),
        const SizedBox(height: 16),
        jobsAsync.when(
          loading: () => const HmLoadingView(message: 'Loading shift jobs...'),
          error: (e, _) => HmErrorView(
            title: 'Could not load jobs',
            message: e.toString(),
            onRetry: () => ref.invalidate(maintenanceJobsProvider),
          ),
          data: (jobs) {
            final active = jobs
                .where((j) => j.status != RepairStatus.resolved)
                .toList();
            final high = active
                .where((j) => j.priority == RepairPriority.high)
                .length;
            final medium = active
                .where((j) => j.priority == RepairPriority.medium)
                .length;
            final low = active
                .where((j) => j.priority == RepairPriority.low)
                .length;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, c) {
                    final cols = c.maxWidth >= 820
                        ? 4
                        : c.maxWidth >= 460
                        ? 2
                        : 1;
                    final cards = [
                      HmStatCard(
                        icon: HmIcon.repair,
                        label: 'Assigned Jobs',
                        value: '${active.length}',
                      ),
                      HmStatCard(
                        icon: HmIcon.alertTriangle,
                        label: 'High Priority',
                        value: '$high',
                        accentColor: HmColors.error,
                        iconBackgroundColor: HmColors.errorSoft,
                      ),
                      HmStatCard(
                        icon: HmIcon.alertCircle,
                        label: 'Medium Priority',
                        value: '$medium',
                        accentColor: HmColors.amber,
                        iconBackgroundColor: HmColors.amberSoft,
                      ),
                      HmStatCard(
                        icon: HmIcon.infoCircle,
                        label: 'Low Priority',
                        value: '$low',
                        accentColor: HmColors.info,
                        iconBackgroundColor: HmColors.infoSoft,
                      ),
                    ];
                    if (cols == 1) {
                      return Column(
                        children: [
                          for (final card in cards) ...[
                            card,
                            const SizedBox(height: 10),
                          ],
                        ],
                      );
                    }
                    return GridView.count(
                      crossAxisCount: cols,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 2.2,
                      children: cards,
                    );
                  },
                ),
                const SizedBox(height: 18),
                Text(
                  'My Assigned Jobs',
                  style: HmTypography.base(size: 16, weight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                if (active.isEmpty)
                  const HmEmptyState(
                    title: 'No assigned jobs right now',
                    message:
                        'When a warden assigns maintenance work orders to you, they will appear here.',
                    illustrationAsset: HmAssets.emptyRepair,
                  )
                else
                  HmCard(
                    child: Column(
                      children: [
                        for (final job in active) ...[
                          HmListRow(
                            icon: HmIcon.repair,
                            title: '#${job.ticketNumber} · ${job.title}',
                            subtitle:
                                '${job.blockLabel} · Room ${job.roomLabel} · ${job.priority.label}',
                            trailing: HmStatusPill(
                              label: job.status.label,
                              tone: job.status == RepairStatus.inProgress
                                  ? HmPillTone.amber
                                  : HmPillTone.info,
                              compact: true,
                            ),
                            onTap: () => setState(() {
                              _selectedJob = job;
                              _tabIndex = 1;
                              _resolvingMode = false;
                            }),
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
      ],
    );
  }

  Widget _buildJobsOrDetail(AsyncValue<List<RepairRequest>> jobsAsync) {
    final job = _selectedJob;
    if (job == null) {
      return jobsAsync.when(
        loading: () => const HmLoadingView(),
        error: (e, _) => HmErrorView(title: 'Error', message: e.toString()),
        data: (jobs) {
          final active = jobs
              .where((j) => j.status != RepairStatus.resolved)
              .toList();
          if (active.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(20),
              child: HmEmptyState(
                title: 'No open work orders',
                message: 'Select a job from your shift queue when assigned.',
                illustrationAsset: HmAssets.emptyRepair,
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Assigned Work Orders',
                style: HmTypography.base(size: 20, weight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              for (final j in active) ...[
                HmCard(
                  onTap: () => setState(() {
                    _selectedJob = j;
                    _resolvingMode = false;
                  }),
                  child: HmListRow(
                    icon: HmIcon.repair,
                    title: 'Work Order #${j.ticketNumber} · ${j.title}',
                    subtitle:
                        'Room ${j.roomLabel} · ${j.priority.label} Priority',
                    trailing: HmStatusPill(
                      label: j.status.label,
                      tone: HmPillTone.info,
                      compact: true,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      );
    }

    if (_resolvingMode) {
      return _buildCompleteRepairView(job);
    }
    return _buildWorkOrderDetailView(job);
  }

  Widget _buildWorkOrderDetailView(RepairRequest job) {
    final fmt = DateFormat('MMM d, y, h:mm a');
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _selectedJob = null),
            icon: const HmSvgIcon(HmIcon.arrowLeft, size: 16),
            label: const Text('Back to Jobs'),
          ),
        ),
        const SizedBox(height: 6),
        HmCard(
          child: Row(
            children: [
              const HmSvgIcon(HmIcon.repair, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Work Order #${job.ticketNumber}',
                  style: HmTypography.base(size: 18, weight: FontWeight.w700),
                ),
              ),
              HmStatusPill(
                label: '${job.priority.label} Priority',
                tone: job.priority == RepairPriority.high
                    ? HmPillTone.error
                    : HmPillTone.amber,
                compact: true,
              ),
              const SizedBox(width: 8),
              HmStatusPill(
                label: 'Status: ${job.status.label}',
                tone: HmPillTone.info,
                compact: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 760;
            final photo = ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child:
                  job.beforePhotoUrl != null && job.beforePhotoUrl!.isNotEmpty
                  ? HmSmartImage(
                      source: job.beforePhotoUrl!,
                      height: 240,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      height: 220,
                      color: HmColors.primarySoft,
                      alignment: Alignment.center,
                      child: SvgPicture.asset(HmAssets.emptyRepair, height: 80),
                    ),
            );
            final details = HmCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Report Details',
                    style: HmTypography.base(size: 16, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  _kv('Issue', '${job.category.label} - ${job.title}'),
                  _kv('Location (Room)', job.roomLabel),
                  _kv('Block', job.blockLabel),
                  _kv('Reported On', fmt.format(job.createdAt)),
                  _kv('Description', job.description),
                  const SizedBox(height: 14),
                  if (job.status == RepairStatus.inProgress)
                    HmPrimaryButton(
                      label: 'Complete & Resolve',
                      icon: HmIcon.checkCircle,
                      onPressed: () => setState(() => _resolvingMode = true),
                    )
                  else
                    HmPrimaryButton(
                      label: 'Start Work',
                      icon: HmIcon.play,
                      isLoading: _saving,
                      onPressed: () async {
                        setState(() => _saving = true);
                        try {
                          await ref
                              .read(operationsRepositoryProvider)
                              .startRepairWork(job.id);
                          ref.invalidate(maintenanceJobsProvider);
                          setState(() => _resolvingMode = true);
                        } finally {
                          if (mounted) setState(() => _saving = false);
                        }
                      },
                    ),
                ],
              ),
            );
            if (!wide) {
              return Column(
                children: [photo, const SizedBox(height: 14), details],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: photo),
                const SizedBox(width: 16),
                Expanded(child: details),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildCompleteRepairView(RepairRequest job) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _resolvingMode = false),
            icon: const HmSvgIcon(HmIcon.arrowLeft, size: 16),
            label: const Text('Back to Work Order'),
          ),
        ),
        HmCard(
          child: Row(
            children: [
              const HmSvgIcon(HmIcon.repair, size: 22),
              const SizedBox(width: 10),
              Text(
                'Complete Repair - Work Order #${job.ticketNumber}',
                style: HmTypography.base(size: 18, weight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 820;
            final beforeAfter = Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const HmStatusPill(
                        label: 'Before',
                        tone: HmPillTone.error,
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child:
                            job.beforePhotoUrl != null &&
                                job.beforePhotoUrl!.isNotEmpty
                            ? HmSmartImage(
                                source: job.beforePhotoUrl!,
                                height: 170,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                height: 170,
                                color: HmColors.surfaceMuted,
                                alignment: Alignment.center,
                                child: SvgPicture.asset(
                                  HmAssets.emptyRepair,
                                  height: 64,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: HmSvgIcon(HmIcon.arrowRight, size: 22),
                ),
                Expanded(
                  child: Column(
                    children: [
                      const HmStatusPill(
                        label: 'After (Upload)',
                        tone: HmPillTone.success,
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () async {
                          final picked = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1280,
                            imageQuality: 80,
                          );
                          if (picked != null) {
                            final bytes = await picked.readAsBytes();
                            setState(() {
                              _afterPhotoBytes = bytes;
                              _afterPhotoMime = picked.mimeType ?? 'image/jpeg';
                            });
                          }
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: _afterPhotoBytes != null
                              ? Image.memory(
                                  _afterPhotoBytes!,
                                  height: 170,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  height: 170,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: HmColors.primarySoft,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: HmColors.primarySoftBorder,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const HmSvgIcon(HmIcon.camera, size: 28),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Upload after photo',
                                        style: HmTypography.base(
                                          size: 12,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );

            final notesForm = HmCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HmTextField(
                    controller: _notesCtrl,
                    label: 'Repair Notes',
                    hintText: 'Document actions taken and verification...',
                    maxLines: 4,
                  ),
                  const SizedBox(height: 12),
                  HmTextField(
                    controller: _materialsCtrl,
                    label: 'Materials Used (Optional)',
                    hintText: 'Parts or consumables replaced',
                  ),
                  const SizedBox(height: 14),
                  HmPrimaryButton(
                    label: 'Mark Resolved',
                    icon: HmIcon.check,
                    isLoading: _saving,
                    onPressed: () async {
                      if (_notesCtrl.text.trim().isEmpty) return;
                      setState(() => _saving = true);
                      try {
                        await ref
                            .read(operationsRepositoryProvider)
                            .resolveRepair(
                              repairId: job.id,
                              resolutionNotes: _notesCtrl.text,
                              materialsUsed: _materialsCtrl.text,
                              afterPhotoBytes: _afterPhotoBytes,
                              afterPhotoMimeType: _afterPhotoMime,
                            );
                        _notesCtrl.clear();
                        _materialsCtrl.clear();
                        _afterPhotoBytes = null;
                        ref.invalidate(maintenanceJobsProvider);
                        setState(() {
                          _selectedJob = null;
                          _resolvingMode = false;
                        });
                      } finally {
                        if (mounted) setState(() => _saving = false);
                      }
                    },
                  ),
                ],
              ),
            );

            if (!wide) {
              return Column(
                children: [beforeAfter, const SizedBox(height: 14), notesForm],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: beforeAfter),
                const SizedBox(width: 16),
                Expanded(child: notesForm),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildHistory(AsyncValue<List<RepairRequest>> jobsAsync) {
    return jobsAsync.when(
      loading: () => const HmLoadingView(),
      error: (e, _) => HmErrorView(title: 'Error', message: e.toString()),
      data: (jobs) {
        final resolved = jobs
            .where((j) => j.status == RepairStatus.resolved)
            .toList();
        if (resolved.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: HmEmptyState(
              title: 'No completed work orders yet',
              message: 'Resolved maintenance tickets will be archived here.',
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Completed Work Orders',
              style: HmTypography.base(size: 20, weight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            for (final j in resolved) ...[
              HmCard(
                child: HmListRow(
                  icon: HmIcon.checkCircle,
                  title: '#${j.ticketNumber} · ${j.title}',
                  subtitle: j.resolutionNotes ?? 'Resolved',
                  trailing: const HmStatusPill(
                    label: 'Resolved',
                    tone: HmPillTone.success,
                    compact: true,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        );
      },
    );
  }

  Widget _buildProfile(
    Profile? profile,
    Membership? membership,
    AsyncValue<List<RepairRequest>> jobsAsync,
  ) {
    final completedCount = (jobsAsync.valueOrNull ?? const <RepairRequest>[])
        .where((j) => j.status == RepairStatus.resolved)
        .length;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: HmCard(
              child: Row(
                children: [
                  HmAvatar(
                    fullName: profile?.fullName ?? 'Technician',
                    imageUrl: profile?.avatarUrl,
                    size: 88,
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile?.fullName ?? 'Maintenance Staff',
                          style: HmTypography.base(
                            size: 20,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const HmStatusPill(label: 'Maintenance Staff'),
                        const SizedBox(height: 8),
                        Text(
                          'Shift: ${profile?.dutyShift ?? 'Configured by admin'}\nAssigned Scope: ${membership?.hostelName ?? 'Campus'}\nCompleted Work: $completedCount jobs',
                          style: HmTypography.base(
                            size: 13,
                            color: HmColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        HmOutlinedButton(
                          label: 'Sign Out',
                          icon: HmIcon.signOut,
                          fullWidth: false,
                          borderColor: HmColors.error,
                          foregroundColor: HmColors.error,
                          onPressed: () async {
                            await ref.read(authRepositoryProvider).signOut();
                            if (mounted) context.go('/sign-in');
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _kv(String label, String val) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: HmTypography.base(
                size: 12,
                weight: FontWeight.w600,
                color: HmColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              val,
              style: HmTypography.base(size: 13, color: HmColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
