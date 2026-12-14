import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import 'package:intl/intl.dart';
import '../../core/models/operations_models.dart';
import '../../core/providers/app_providers.dart';

final activeGatePassProvider = FutureProvider<GatePass?>((ref) async {
  return ref.watch(operationsRepositoryProvider).fetchActiveGatePass();
});

final myLeaveRequestsProvider = FutureProvider<List<LeaveRequest>>((ref) async {
  return ref
      .watch(operationsRepositoryProvider)
      .fetchLeaveRequests(mineOnly: true);
});

/// Anchored to Board 02 Screen 4: Apply for Leave.
class ApplyLeaveScreen extends ConsumerStatefulWidget {
  const ApplyLeaveScreen({super.key});

  @override
  ConsumerState<ApplyLeaveScreen> createState() => _ApplyLeaveScreenState();
}

class _ApplyLeaveScreenState extends ConsumerState<ApplyLeaveScreen> {
  final _formKey = GlobalKey<FormState>();
  final _destinationCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  DateTimeRange _range = DateTimeRange(
    start: DateTime.now(),
    end: DateTime.now().add(const Duration(days: 2)),
  );
  String _reason = 'Family visit';
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _destinationCtrl.dispose();
    _phoneCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 180)),
      initialDateRange: _range,
    );
    if (picked != null) setState(() => _range = picked);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final hostelId = ref.read(currentMembershipProvider).valueOrNull?.hostelId;
    if (hostelId == null || hostelId.isEmpty) {
      setState(
        () => _error = 'Hostel assignment required before requesting leave.',
      );
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(operationsRepositoryProvider)
          .applyLeave(
            hostelId: hostelId,
            startDate: _range.start,
            endDate: _range.end,
            reason: _reason,
            destination: _destinationCtrl.text,
            contactPhone: _phoneCtrl.text,
            studentNote: _noteCtrl.text,
          );
      ref.invalidate(myLeaveRequestsProvider);
      ref.invalidate(activeGatePassProvider);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('d MMM');
    final fullFmt = DateFormat('EEE, d MMM');
    final days = _range.end.difference(_range.start).inDays + 1;
    final myLeavesAsync = ref.watch(myLeaveRequestsProvider);

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Apply for Leave')),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: HmSpacing.screenPadding,
                children: [
                  if (_error != null) ...[
                    HmErrorView(
                      title: 'Leave request failed',
                      message: _error!,
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    'Date range',
                    style: HmTypography.base(size: 13, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  HmCard(
                    onTap: _pickDateRange,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        const HmSvgIcon(HmIcon.calendar, size: 19),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${dateFmt.format(_range.start)} - ${dateFmt.format(_range.end)}',
                            style: HmTypography.base(
                              size: 14,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const HmSvgIcon(
                          HmIcon.chevronDown,
                          size: 18,
                          color: HmColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$days days (${fullFmt.format(_range.start)} - ${fullFmt.format(_range.end)})',
                    style: HmTypography.base(
                      size: 12,
                      color: HmColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  HmDropdownField<String>(
                    label: 'Reason',
                    value: _reason,
                    items: const [
                      DropdownMenuItem(
                        value: 'Family visit',
                        child: Text('Family visit'),
                      ),
                      DropdownMenuItem(
                        value: 'Medical',
                        child: Text('Medical'),
                      ),
                      DropdownMenuItem(
                        value: 'Academic',
                        child: Text('Academic'),
                      ),
                      DropdownMenuItem(
                        value: 'Personal',
                        child: Text('Personal'),
                      ),
                      DropdownMenuItem(value: 'Other', child: Text('Other')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _reason = v);
                    },
                  ),
                  const SizedBox(height: 16),
                  HmTextField(
                    controller: _destinationCtrl,
                    label: 'Destination',
                    hintText: 'City / address during leave',
                    prefixIcon: HmIcon.location,
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? 'Destination is required.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  HmTextField(
                    controller: _phoneCtrl,
                    label: 'Contact number (during leave)',
                    hintText: 'Phone number',
                    prefixIcon: HmIcon.phone,
                    keyboardType: TextInputType.phone,
                    validator: (v) => (v ?? '').trim().length < 7
                        ? 'Enter a valid contact number.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  HmTextField(
                    controller: _noteCtrl,
                    label: 'Note for warden (optional)',
                    hintText: 'Additional departure or return details',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'My Leave Requests',
                    style: HmTypography.base(size: 16, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  myLeavesAsync.when(
                    loading: () => const HmLoadingView(),
                    error: (e, _) => HmErrorView(
                      title: 'Could not load leave requests',
                      message: e.toString(),
                    ),
                    data: (leaves) {
                      if (leaves.isEmpty) {
                        return const HmEmptyState(
                          title: 'No leave requests yet',
                          message:
                              'Submitted leave applications and warden decisions appear here.',
                        );
                      }
                      return Column(
                        children: [
                          for (final l in leaves) ...[
                            HmCard(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${l.reason} · ${dateFmt.format(l.startDate)} - ${dateFmt.format(l.endDate)}',
                                          style: HmTypography.base(
                                            size: 14,
                                            weight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          l.decisionReason != null &&
                                                  l.decisionReason!.isNotEmpty
                                              ? 'Note: ${l.decisionReason}'
                                              : l.destination,
                                          style: HmTypography.base(
                                            size: 12,
                                            color: HmColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  HmStatusPill(
                                    label: l.status.label,
                                    tone: l.status == LeaveStatus.approved
                                        ? HmPillTone.success
                                        : l.status == LeaveStatus.declined
                                        ? HmPillTone.error
                                        : HmPillTone.amber,
                                    compact: true,
                                  ),
                                  if (l.status == LeaveStatus.pending) ...[
                                    const SizedBox(width: 8),
                                    HmOutlinedButton(
                                      label: 'Cancel',
                                      fullWidth: false,
                                      borderColor: HmColors.error,
                                      foregroundColor: HmColors.error,
                                      onPressed: () async {
                                        await ref
                                            .read(operationsRepositoryProvider)
                                            .cancelLeave(l.id);
                                        ref.invalidate(myLeaveRequestsProvider);
                                      },
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            Container(
              padding: HmSpacing.screenPadding,
              decoration: const BoxDecoration(
                color: HmColors.surface,
                border: Border(top: BorderSide(color: HmColors.border)),
              ),
              child: SafeArea(
                top: false,
                child: HmPrimaryButton(
                  label: 'Submit Request',
                  isLoading: _submitting,
                  onPressed: _submit,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Anchored to Board 03 Screen 3: Approved Gate Pass with runtime-generated QR.
class GatePassScreen extends ConsumerWidget {
  const GatePassScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membership = ref.watch(currentMembershipProvider).valueOrNull;
    final passAsync = ref.watch(activeGatePassProvider);
    final dateFmt = DateFormat('d MMM');
    final timeFmt = DateFormat('hh:mm a');

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Gate Pass')),
      body: RefreshIndicator(
        color: HmColors.primary,
        onRefresh: () async => ref.invalidate(activeGatePassProvider),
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
                  child: const HmSvgIcon(HmIcon.qrCode, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gate Pass',
                        style: HmTypography.base(
                          size: 20,
                          weight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        membership?.locationSubtitle ?? 'Campus Residence',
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
            const SizedBox(height: 16),
            passAsync.when(
              loading: () =>
                  const HmLoadingView(message: 'Loading gate pass...'),
              error: (e, _) => HmErrorView(
                title: 'Could not load gate pass',
                message: e.toString(),
                onRetry: () => ref.invalidate(activeGatePassProvider),
              ),
              data: (pass) {
                if (pass == null) {
                  return HmEmptyState(
                    title: 'No active gate pass',
                    message:
                        'An approved leave request generates a verifiable single-use QR gate pass here.',
                    actionLabel: 'Apply for Leave',
                    onAction: () => context.push('/student/leave/new'),
                  );
                }
                final isApproved = pass.status == GatePassStatus.active;
                return Column(
                  children: [
                    HmCard(
                      color: isApproved
                          ? HmColors.primarySoft
                          : HmColors.amberSoft,
                      borderColor: isApproved
                          ? HmColors.primarySoftBorder
                          : const Color(0xFFFDE68A),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: isApproved
                                  ? HmColors.primary
                                  : HmColors.amber,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: HmSvgIcon(
                              isApproved ? HmIcon.check : HmIcon.alertCircle,
                              size: 20,
                              color: HmColors.textOnPrimary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pass.status.label,
                                  style: HmTypography.base(
                                    size: 18,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  isApproved
                                      ? 'Your gate pass is valid for the selected dates.'
                                      : 'This gate pass is no longer active for exit.',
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
                    ),
                    const SizedBox(height: 14),
                    HmCard(
                      child: Column(
                        children: [
                          HmListRow(
                            icon: HmIcon.profile,
                            title: pass.studentName,
                            subtitle: 'Student',
                          ),
                          const Divider(),
                          HmListRow(
                            icon: HmIcon.bed,
                            title: pass.roomLabel,
                            subtitle: 'Room',
                          ),
                          const SizedBox(height: 16),
                          HmRuntimeQrCode(payload: pass.qrToken, size: 196),
                          const SizedBox(height: 16),
                          const Divider(),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const HmSvgIcon(HmIcon.calendar, size: 18),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Pass Validity',
                                    style: HmTypography.base(
                                      size: 11,
                                      color: HmColors.textMuted,
                                    ),
                                  ),
                                  Text(
                                    '${dateFmt.format(pass.validFrom)} - ${dateFmt.format(pass.validUntil)}',
                                    style: HmTypography.base(
                                      size: 14,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Valid From: ${timeFmt.format(pass.validFrom)}',
                                  style: HmTypography.base(
                                    size: 12,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  'Return By: ${timeFmt.format(pass.validUntil)}',
                                  textAlign: TextAlign.end,
                                  style: HmTypography.base(
                                    size: 12,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: HmOutlinedButton(
                            label: 'Refresh',
                            icon: HmIcon.history,
                            onPressed: () =>
                                ref.invalidate(activeGatePassProvider),
                          ),
                        ),
                        if (isApproved) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: HmOutlinedButton(
                              label: 'Cancel Pass',
                              icon: HmIcon.close,
                              borderColor: HmColors.error,
                              foregroundColor: HmColors.error,
                              onPressed: () async {
                                final ok = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Cancel Gate Pass'),
                                    content: const Text(
                                      'Cancelling this pass will also cancel the associated leave request.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(ctx).pop(false),
                                        child: const Text('Keep'),
                                      ),
                                      ElevatedButton(
                                        onPressed: () =>
                                            Navigator.of(ctx).pop(true),
                                        child: const Text('Cancel Pass'),
                                      ),
                                    ],
                                  ),
                                );
                                if (ok != true) return;
                                try {
                                  await ref
                                      .read(operationsRepositoryProvider)
                                      .cancelLeave(pass.leaveRequestId);
                                  ref.invalidate(activeGatePassProvider);
                                  ref.invalidate(myLeaveRequestsProvider);
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(e.toString())),
                                    );
                                  }
                                }
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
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

/// Anchored to Board 03 Screen 4: Digital Student ID with runtime Code-128 barcode.
class DigitalIdScreen extends ConsumerWidget {
  const DigitalIdScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final membership = ref.watch(currentMembershipProvider).valueOrNull;
    final idCode = (profile?.studentRollNo?.trim().isNotEmpty ?? false)
        ? profile!.studentRollNo!.trim()
        : (profile?.id.isNotEmpty ?? false)
        ? profile!.id.substring(0, profile.id.length.clamp(0, 12)).toUpperCase()
        : '';

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Student ID')),
      body: ListView(
        padding: HmSpacing.screenPadding,
        children: [
          HmCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: const BoxDecoration(
                    color: HmColors.primary,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(11),
                    ),
                  ),
                  child: Row(
                    children: [
                      const HmBrandLogo(
                        iconSize: 24,
                        fontSize: 15,
                        inverse: true,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          membership?.organizationName ?? 'Campus Residence',
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: HmTypography.base(
                            size: 12,
                            weight: FontWeight.w600,
                            color: HmColors.primarySoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          HmAvatar(
                            fullName: profile?.fullName ?? 'Resident',
                            imageUrl: profile?.avatarUrl,
                            size: 80,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile?.fullName ?? 'Resident Profile',
                                  style: HmTypography.base(
                                    size: 18,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                if (profile?.program != null &&
                                    profile!.program!.isNotEmpty)
                                  Text(
                                    profile.program!,
                                    style: HmTypography.base(
                                      size: 13,
                                      color: HmColors.textSecondary,
                                    ),
                                  ),
                                const SizedBox(height: 6),
                                Text(
                                  'Room: ${membership?.roomNumber ?? 'Unassigned'}',
                                  style: HmTypography.base(
                                    size: 12,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                if (idCode.isNotEmpty)
                                  Text(
                                    'Student ID: $idCode',
                                    style: HmTypography.base(
                                      size: 12,
                                      color: HmColors.textSecondary,
                                    ),
                                  ),
                                if (profile?.batch != null &&
                                    profile!.batch!.isNotEmpty)
                                  Text(
                                    'Batch: ${profile.batch}',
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
                      const SizedBox(height: 18),
                      const Divider(),
                      const SizedBox(height: 12),
                      HmRuntimeBarcode(value: idCode, height: 58),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          HmCard(
            color: HmColors.primarySoft,
            borderColor: HmColors.primarySoftBorder,
            onTap: () => context.push('/student/emergency'),
            child: Row(
              children: [
                const HmSvgIcon(HmIcon.phone, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Emergency Contact',
                        style: HmTypography.base(
                          size: 15,
                          weight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Authorized hostel contacts and emergency alert',
                        style: HmTypography.base(
                          size: 12,
                          color: HmColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const HmSvgIcon(HmIcon.chevronRight, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// SUP-6: Room Details Screen.
class RoomDetailsScreen extends ConsumerWidget {
  const RoomDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membership = ref.watch(currentMembershipProvider).valueOrNull;

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Room Details')),
      body: ListView(
        padding: HmSpacing.screenPadding,
        children: [
          HmHeroBanner(
            eyebrow: 'Assigned Residence',
            title: membership?.roomNumber != null
                ? 'Room ${membership!.roomNumber}'
                : 'No Room Assigned',
            subtitle: membership?.locationSubtitle,
          ),
          const SizedBox(height: 16),
          if (membership?.roomId == null)
            const HmEmptyState(
              title: 'Waiting for bed allocation',
              message:
                  'Your hostel administration will assign your room and bed once residency is approved.',
            )
          else
            HmCard(
              child: Column(
                children: [
                  HmListRow(
                    icon: HmIcon.building,
                    title: 'Hostel',
                    subtitle: membership?.hostelName ?? 'Assigned Hostel',
                  ),
                  const Divider(),
                  HmListRow(
                    icon: HmIcon.bed,
                    title: 'Room & Bed',
                    subtitle:
                        'Room ${membership?.roomNumber ?? '-'} · Bed ${membership?.bedLabel ?? 'Assigned'}',
                  ),
                  const Divider(),
                  HmListRow(
                    icon: HmIcon.repair,
                    title: 'Report a room issue',
                    subtitle:
                        'Submit a plumbing, electrical, or furniture request',
                    onTap: () => context.push('/student/repairs/new'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
