import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/models/operations_models.dart';
import '../../core/providers/app_providers.dart';

final myRepairsProvider = FutureProvider<List<RepairRequest>>((ref) async {
  return ref.watch(operationsRepositoryProvider).fetchRepairs(mineOnly: true);
});

final repairDetailProvider = FutureProvider.family<RepairRequest, String>((
  ref,
  id,
) async {
  return ref.watch(operationsRepositoryProvider).fetchRepairDetail(id);
});

class RepairsListScreen extends ConsumerWidget {
  const RepairsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repairsAsync = ref.watch(myRepairsProvider);

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Repairs')),
      body: RefreshIndicator(
        color: HmColors.primary,
        onRefresh: () async => ref.invalidate(myRepairsProvider),
        child: ListView(
          padding: HmSpacing.screenPadding,
          children: [
            HmPrimaryButton(
              label: 'New Repair Request',
              icon: HmIcon.plus,
              onPressed: () => context.push('/student/repairs/new'),
            ),
            const SizedBox(height: 16),
            repairsAsync.when(
              loading: () => const HmLoadingView(message: 'Loading repairs...'),
              error: (e, _) => HmErrorView(
                title: 'Could not load repair requests',
                message: e.toString(),
                onRetry: () => ref.invalidate(myRepairsProvider),
              ),
              data: (repairs) {
                if (repairs.isEmpty) {
                  return HmEmptyState(
                    title: 'No repair requests yet',
                    message:
                        'Report plumbing, electrical, AC, fan, or furniture issues in your room.',
                    illustrationAsset: HmAssets.emptyRepair,
                    actionLabel: 'Create first request',
                    onAction: () => context.push('/student/repairs/new'),
                  );
                }
                return Column(
                  children: [
                    for (final r in repairs) ...[
                      HmCard(
                        onTap: () => context.push('/student/repairs/${r.id}'),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: HmColors.primarySoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: HmSvgIcon(_iconForCategory(r.category)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    r.title,
                                    style: HmTypography.base(
                                      size: 15,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '#${r.ticketNumber} · Room ${r.roomLabel} · ${r.category.label}',
                                    style: HmTypography.base(
                                      size: 12,
                                      color: HmColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            HmStatusPill(
                              label: r.status.label,
                              tone: _toneForStatus(r.status),
                              compact: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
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

/// Anchored to Board 02 Screen 2: New Repair Request.
class NewRepairScreen extends ConsumerStatefulWidget {
  const NewRepairScreen({super.key});

  @override
  ConsumerState<NewRepairScreen> createState() => _NewRepairScreenState();
}

class _NewRepairScreenState extends ConsumerState<NewRepairScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  RepairCategory _category = RepairCategory.plumbing;
  RepairPriority _priority = RepairPriority.medium;
  Uint8List? _photoBytes;
  String? _photoMime;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 80,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _photoBytes = bytes;
      _photoMime = picked.mimeType ?? 'image/jpeg';
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final membership = ref.read(currentMembershipProvider).valueOrNull;
    if (membership?.hostelId == null || membership?.roomId == null) {
      setState(
        () =>
            _error = 'Room assignment is required before submitting a repair.',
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
          .createRepairRequest(
            hostelId: membership!.hostelId!,
            roomId: membership.roomId!,
            category: _category,
            priority: _priority,
            title: _titleCtrl.text.trim().isEmpty
                ? '${_category.label} issue'
                : _titleCtrl.text,
            description: _descCtrl.text,
            photoBytes: _photoBytes,
            photoMimeType: _photoMime,
          );
      ref.invalidate(myRepairsProvider);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final membership = ref.watch(currentMembershipProvider).valueOrNull;
    final roomText = membership?.roomNumber ?? 'Room unassigned';

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('New Repair Request')),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: HmSpacing.screenPadding,
                children: [
                  if (_error != null) ...[
                    HmErrorView(title: 'Submission failed', message: _error!),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    'Room',
                    style: HmTypography.base(size: 13, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: HmColors.primarySoft,
                      borderRadius: BorderRadius.circular(
                        HmSpacing.inputRadius,
                      ),
                      border: Border.all(color: HmColors.primarySoftBorder),
                    ),
                    child: Row(
                      children: [
                        const HmSvgIcon(HmIcon.bed, size: 18),
                        const SizedBox(width: 10),
                        Text(
                          roomText,
                          style: HmTypography.base(
                            size: 14,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Issue category',
                    style: HmTypography.base(size: 13, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.12,
                    children: [
                      for (final cat in RepairCategory.values)
                        _CategoryTile(
                          category: cat,
                          selected: _category == cat,
                          onTap: () => setState(() => _category = cat),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  HmTextField(
                    controller: _titleCtrl,
                    label: 'Issue summary',
                    hintText: 'Short title (e.g., Leaking sink tap)',
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? 'Enter a short summary.'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  HmDropdownField<RepairPriority>(
                    label: 'Priority',
                    value: _priority,
                    items: [
                      for (final p in RepairPriority.values)
                        DropdownMenuItem(value: p, child: Text(p.label)),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _priority = v);
                    },
                  ),
                  const SizedBox(height: 14),
                  HmTextField(
                    controller: _descCtrl,
                    label: 'Description',
                    hintText: 'Describe the issue and location details...',
                    maxLines: 4,
                    maxLength: 250,
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? 'Please describe the issue.'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Attach photo (optional)',
                    style: HmTypography.base(size: 13, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (_photoBytes != null) ...[
                        Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(
                                _photoBytes!,
                                width: 140,
                                height: 96,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: InkWell(
                                onTap: () => setState(() => _photoBytes = null),
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: const BoxDecoration(
                                    color: HmColors.surface,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: const HmSvgIcon(
                                    HmIcon.close,
                                    size: 14,
                                    color: HmColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: InkWell(
                          onTap: _pickPhoto,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            height: 96,
                            decoration: BoxDecoration(
                              color: HmColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: HmColors.borderStrong),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const HmSvgIcon(HmIcon.plus, size: 22),
                                const SizedBox(height: 4),
                                Text(
                                  _photoBytes == null
                                      ? 'Add photo'
                                      : 'Replace photo',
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

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final RepairCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? HmColors.primarySoft : HmColors.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? HmColors.primary : HmColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          padding: const EdgeInsets.all(8),
          child: Stack(
            children: [
              if (selected)
                const Positioned(
                  top: 0,
                  right: 0,
                  child: HmSvgIcon(HmIcon.checkCircle, size: 16),
                ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HmSvgIcon(
                      _iconForCategory(category),
                      size: 24,
                      color: selected ? HmColors.primary : HmColors.textPrimary,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      category.label,
                      style: HmTypography.base(
                        size: 12,
                        weight: FontWeight.w600,
                        color: HmColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Anchored to Board 02 Screen 3: Repair Detail & Timeline + feedback/reopen.
class RepairDetailScreen extends ConsumerStatefulWidget {
  const RepairDetailScreen({super.key, required this.repairId});
  final String repairId;

  @override
  ConsumerState<RepairDetailScreen> createState() => _RepairDetailScreenState();
}

class _RepairDetailScreenState extends ConsumerState<RepairDetailScreen> {
  int _rating = 5;
  bool _submittingFeedback = false;

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(repairDetailProvider(widget.repairId));
    final dateFmt = DateFormat('d MMM, h:mm a');

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Repair Details')),
      body: detailAsync.when(
        loading: () => const HmLoadingView(message: 'Loading request...'),
        error: (e, _) => Padding(
          padding: HmSpacing.screenPadding,
          child: HmErrorView(
            title: 'Could not load repair',
            message: e.toString(),
            onRetry: () =>
                ref.invalidate(repairDetailProvider(widget.repairId)),
          ),
        ),
        data: (repair) {
          final steps = _buildSteps(repair, dateFmt);
          return ListView(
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
                    child: HmSvgIcon(_iconForCategory(repair.category)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          repair.title,
                          style: HmTypography.base(
                            size: 18,
                            weight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Room ${repair.roomLabel} · ${repair.category.label}',
                          style: HmTypography.base(
                            size: 12,
                            color: HmColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  HmStatusPill(
                    label: repair.status.label,
                    tone: _toneForStatus(repair.status),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (repair.beforePhotoUrl != null &&
                  repair.beforePhotoUrl!.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: HmSmartImage(
                    source: repair.beforePhotoUrl!,
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 14),
              ] else ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    height: 120,
                    color: HmColors.primarySoft,
                    alignment: Alignment.center,
                    child: SvgPicture.asset(HmAssets.emptyRepair, height: 72),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Text(
                'Description',
                style: HmTypography.base(size: 14, weight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                repair.description,
                style: HmTypography.base(
                  size: 14,
                  color: HmColors.textSecondary,
                ),
              ),
              if (repair.assignedToName != null) ...[
                const SizedBox(height: 14),
                HmCard(
                  child: Row(
                    children: [
                      HmAvatar(fullName: repair.assignedToName!, size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Assigned to',
                              style: HmTypography.base(
                                size: 11,
                                color: HmColors.textMuted,
                              ),
                            ),
                            Text(
                              repair.assignedToName!,
                              style: HmTypography.base(
                                size: 15,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (repair.assignedToPhone != null &&
                          repair.assignedToPhone!.isNotEmpty)
                        IconButton(
                          tooltip: 'Call assigned technician',
                          onPressed: () => launchUrl(
                            Uri.parse('tel:${repair.assignedToPhone}'),
                          ),
                          icon: const HmSvgIcon(HmIcon.phone, size: 20),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Text(
                'Request timeline',
                style: HmTypography.base(size: 15, weight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              HmVerticalTimeline(steps: steps),
              if (repair.status == RepairStatus.resolved &&
                  repair.studentRating == null) ...[
                const SizedBox(height: 20),
                HmCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Rate completed repair',
                        style: HmTypography.base(
                          size: 15,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (var i = 1; i <= 5; i++)
                            IconButton(
                              onPressed: () => setState(() => _rating = i),
                              icon: HmSvgIcon(
                                i <= _rating ? HmIcon.starFilled : HmIcon.star,
                                size: 24,
                                color: i <= _rating
                                    ? HmColors.amber
                                    : HmColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: HmOutlinedButton(
                              label: 'Reopen Issue',
                              borderColor: HmColors.error,
                              foregroundColor: HmColors.error,
                              onPressed: _submittingFeedback
                                  ? null
                                  : () =>
                                        _sendFeedback(repair.id, reopen: true),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: HmPrimaryButton(
                              label: 'Confirm Fixed',
                              isLoading: _submittingFeedback,
                              onPressed: () =>
                                  _sendFeedback(repair.id, reopen: false),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _sendFeedback(String id, {required bool reopen}) async {
    setState(() => _submittingFeedback = true);
    try {
      await ref
          .read(operationsRepositoryProvider)
          .submitRepairFeedback(repairId: id, rating: _rating, reopen: reopen);
      ref.invalidate(repairDetailProvider(id));
      ref.invalidate(myRepairsProvider);
    } finally {
      if (mounted) setState(() => _submittingFeedback = false);
    }
  }

  List<HmTimelineStep> _buildSteps(RepairRequest repair, DateFormat fmt) {
    if (repair.history.isNotEmpty) {
      return [
        for (var i = 0; i < repair.history.length; i++)
          HmTimelineStep(
            title: repair.history[i].status.label,
            timestamp: fmt.format(repair.history[i].createdAt),
            subtitle: repair.history[i].note,
            state:
                (i == repair.history.length - 1 &&
                    repair.status != RepairStatus.resolved)
                ? HmStepState.active
                : HmStepState.completed,
          ),
        if (repair.status != RepairStatus.resolved)
          const HmTimelineStep(
            title: 'Resolved (pending)',
            subtitle: 'Will be updated after completion.',
            state: HmStepState.pending,
          ),
      ];
    }

    final idx = switch (repair.status) {
      RepairStatus.open => 0,
      RepairStatus.assigned => 1,
      RepairStatus.inProgress => 2,
      RepairStatus.resolved => 3,
      RepairStatus.reopened => 2,
    };

    return [
      HmTimelineStep(
        title: 'Submitted',
        timestamp: fmt.format(repair.createdAt),
        subtitle: 'Your request has been received.',
        state: idx > 0 ? HmStepState.completed : HmStepState.active,
      ),
      HmTimelineStep(
        title: 'Assigned',
        subtitle: repair.assignedToName != null
            ? 'Assigned to ${repair.assignedToName}.'
            : 'Awaiting staff assignment.',
        state: idx > 1
            ? HmStepState.completed
            : idx == 1
            ? HmStepState.active
            : HmStepState.pending,
      ),
      HmTimelineStep(
        title: 'In progress',
        subtitle: 'Technician working on repair.',
        state: idx > 2
            ? HmStepState.completed
            : idx == 2
            ? HmStepState.active
            : HmStepState.pending,
      ),
      HmTimelineStep(
        title: repair.status == RepairStatus.resolved
            ? 'Resolved'
            : 'Resolved (pending)',
        subtitle: repair.resolutionNotes ?? 'Will be updated after completion.',
        state: idx == 3 ? HmStepState.completed : HmStepState.pending,
      ),
    ];
  }
}

HmIcon _iconForCategory(RepairCategory cat) => switch (cat) {
  RepairCategory.plumbing => HmIcon.plumbing,
  RepairCategory.electrical => HmIcon.electrical,
  RepairCategory.ac => HmIcon.ac,
  RepairCategory.fan => HmIcon.fan,
  RepairCategory.furniture => HmIcon.furniture,
  RepairCategory.other => HmIcon.moreDots,
};

HmPillTone _toneForStatus(RepairStatus status) => switch (status) {
  RepairStatus.open => HmPillTone.info,
  RepairStatus.assigned => HmPillTone.primarySoft,
  RepairStatus.inProgress => HmPillTone.amber,
  RepairStatus.resolved => HmPillTone.success,
  RepairStatus.reopened => HmPillTone.error,
};
