import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/models/operations_models.dart';
import '../../core/models/services_community_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/image_compression_service.dart';

final laundryOrdersProvider = FutureProvider<List<LaundryOrder>>((ref) async {
  return ref.watch(servicesCommunityRepositoryProvider).fetchLaundryOrders();
});

final feeRecordsProvider = FutureProvider<List<FeeRecord>>((ref) async {
  return ref.watch(servicesCommunityRepositoryProvider).fetchFeeRecords();
});

final feeReceiptsProvider = FutureProvider<List<FeeReceipt>>((ref) async {
  return ref.watch(servicesCommunityRepositoryProvider).fetchFeeReceipts();
});

final myVisitorsProvider = FutureProvider<List<VisitorRecord>>((ref) async {
  return ref.watch(operationsRepositoryProvider).fetchVisitors(mineOnly: true);
});

/// Anchored to Board 04 Screen 2 & Board 12 Laundry Tracking.
class LaundryTrackingScreen extends ConsumerStatefulWidget {
  const LaundryTrackingScreen({super.key});

  @override
  ConsumerState<LaundryTrackingScreen> createState() =>
      _LaundryTrackingScreenState();
}

class _LaundryTrackingScreenState extends ConsumerState<LaundryTrackingScreen> {
  Future<void> _placeNewOrder() async {
    final hostelId = ref.read(currentMembershipProvider).valueOrNull?.hostelId;
    if (hostelId == null || hostelId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Hostel assignment is required before placing a laundry order.',
          ),
        ),
      );
      return;
    }

    final placed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HmColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => _LaundryPickupSheet(hostelId: hostelId),
    );

    if (placed == true && mounted) {
      ref.invalidate(laundryOrdersProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laundry pickup order placed.')),
      );
    }
  }

  Future<void> _showOrderDetails(LaundryOrder order) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HmColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => _LaundryOrderDetailsSheet(order: order),
    );
  }

  HmPillTone _stageTone(LaundryStage stage) {
    return switch (stage) {
      LaundryStage.readyForPickup => HmPillTone.success,
      LaundryStage.pickedUp => HmPillTone.amber,
      LaundryStage.washing ||
      LaundryStage.drying ||
      LaundryStage.ironing => HmPillTone.primarySoft,
    };
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(laundryOrdersProvider);
    final fmt = DateFormat('d MMM, h:mm a');

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Laundry Tracking')),
      body: RefreshIndicator(
        color: HmColors.primary,
        onRefresh: () async => ref.invalidate(laundryOrdersProvider),
        child: ListView(
          padding: HmSpacing.screenPadding,
          children: [
            ordersAsync.when(
              loading: () => const HmLoadingView(message: 'Loading laundry...'),
              error: (e, _) => HmErrorView(
                title: 'Could not load laundry orders',
                message: e.toString(),
                onRetry: () => ref.invalidate(laundryOrdersProvider),
              ),
              data: (orders) {
                if (orders.isEmpty) {
                  return HmEmptyState(
                    title: 'No laundry orders yet',
                    message:
                        'Select your clothes, attach an optional bag photo, and track washing, drying, ironing, and pickup readiness.',
                    actionLabel: 'Request Laundry Pickup',
                    onAction: _placeNewOrder,
                  );
                }
                final current = orders.first;
                final activeIdx = LaundryStage.values.indexOf(current.stage);
                final steps = [
                  for (var i = 0; i < LaundryStage.values.length; i++)
                    HmTimelineStep(
                      title: LaundryStage.values[i].label,
                      subtitle: i < activeIdx
                          ? 'Completed'
                          : i == activeIdx
                          ? 'In Progress'
                          : 'Pending',
                      icon: HmIcon.laundry,
                      state: i < activeIdx
                          ? HmStepState.completed
                          : i == activeIdx
                          ? HmStepState.active
                          : HmStepState.pending,
                    ),
                ];

                final hasBreakdown = current.itemsBreakdown.isNotEmpty;
                final hasPhoto =
                    current.photoUrl != null &&
                    current.photoUrl!.trim().isNotEmpty;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HmHeroBanner(
                      eyebrow: 'Current Order',
                      title: current.orderCode,
                      subtitle:
                          'Placed: ${fmt.format(current.placedAt)} · ${current.clothesCount} items${current.pickupWindow != null && current.pickupWindow!.isNotEmpty ? ' · ${current.pickupWindow}' : ''}',
                      lineArtAsset: HmAssets.laundryLineArt,
                      trailingWidth: 88,
                    ),
                    if (hasBreakdown || hasPhoto) ...[
                      const SizedBox(height: 12),
                      HmCard(
                        onTap: () => _showOrderDetails(current),
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            if (hasPhoto) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: HmSmartImage(
                                  source: current.photoUrl!,
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    width: 48,
                                    height: 48,
                                    color: HmColors.surfaceMuted,
                                    alignment: Alignment.center,
                                    child: const HmSvgIcon(
                                      HmIcon.camera,
                                      size: 18,
                                      color: HmColors.textMuted,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    hasBreakdown
                                        ? 'Clothing Breakdown (${current.clothesCount} items)'
                                        : 'Laundry Bag Photo Attached',
                                    style: HmTypography.base(
                                      size: 13,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  if (hasBreakdown)
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        for (final entry
                                            in current.itemsBreakdown.entries)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: HmColors.primarySoft,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color:
                                                    HmColors.primarySoftBorder,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                HmSmartImage(
                                                  source:
                                                      HmCatalogAssets.clothingPathForKey(
                                                        entry.key,
                                                      ),
                                                  width: 18,
                                                  height: 18,
                                                  fit: BoxFit.contain,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  '${HmCatalogAssets.labelForKey(entry.key)} × ${entry.value}',
                                                  style: HmTypography.base(
                                                    size: 11,
                                                    weight: FontWeight.w600,
                                                    color: HmColors.primaryDark,
                                                    tabular: true,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    )
                                  else
                                    Text(
                                      'Tap to view bag photo and order notes',
                                      style: HmTypography.base(
                                        size: 12,
                                        color: HmColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const HmSvgIcon(
                              HmIcon.chevronRight,
                              size: 18,
                              color: HmColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Text(
                      'Tracking Timeline',
                      style: HmTypography.base(
                        size: 16,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    HmVerticalTimeline(steps: steps),
                    const SizedBox(height: 16),
                    HmOutlinedButton(
                      label: 'Order Details',
                      icon: HmIcon.infoCircle,
                      onPressed: () => _showOrderDetails(current),
                    ),
                    const SizedBox(height: 10),
                    HmPrimaryButton(
                      label: 'New Laundry Pickup',
                      icon: HmIcon.plus,
                      onPressed: _placeNewOrder,
                    ),
                    if (orders.length > 1) ...[
                      const SizedBox(height: 22),
                      Text(
                        'Recent Orders',
                        style: HmTypography.base(
                          size: 15,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final o in orders.skip(1)) ...[
                        HmCard(
                          onTap: () => _showOrderDetails(o),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: HmColors.primarySoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: const HmSvgIcon(
                                  HmIcon.laundry,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${o.orderCode} · ${o.clothesCount} items',
                                      style: HmTypography.base(
                                        size: 14,
                                        weight: FontWeight.w700,
                                        tabular: true,
                                      ),
                                    ),
                                    Text(
                                      fmt.format(o.placedAt),
                                      style: HmTypography.base(
                                        size: 12,
                                        color: HmColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              HmStatusPill(
                                label: o.stage.label,
                                tone: _stageTone(o.stage),
                                compact: true,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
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

class _LaundryPickupSheet extends ConsumerStatefulWidget {
  const _LaundryPickupSheet({required this.hostelId});

  final String hostelId;

  @override
  ConsumerState<_LaundryPickupSheet> createState() =>
      _LaundryPickupSheetState();
}

class _LaundryPickupSheetState extends ConsumerState<_LaundryPickupSheet> {
  static const List<String> _pickupWindows = [
    'Morning (8–10 AM)',
    'Afternoon (2–4 PM)',
    'Evening (5–7 PM)',
  ];

  final Map<String, int> _counts = {
    for (final item in HmCatalogAssets.clothingItems) item.key: 0,
  };
  final TextEditingController _notesCtrl = TextEditingController();
  final ImageCompressionService _compressor = const ImageCompressionService();

  String _pickupWindow = _pickupWindows.first;
  Uint8List? _photoBytes;
  String? _photoMime;
  int? _compressedBytesLen;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  int get _totalClothes => _counts.values.fold<int>(0, (a, b) => a + b);

  Map<String, int> get _selectedBreakdown => {
    for (final entry in _counts.entries)
      if (entry.value > 0) entry.key: entry.value,
  };

  Future<void> _pickBagPhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        imageQuality: 80,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final dataUri = _compressor.compressToDataUri(bytes);
      final decoded = HmSmartImage.tryDecodeDataUri(dataUri);
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _photoMime = picked.mimeType ?? 'image/jpeg';
        _compressedBytesLen = decoded?.length ?? bytes.length;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not process bag photo: $e');
    }
  }

  Future<void> _submit() async {
    final total = _totalClothes;
    if (total <= 0) {
      setState(() => _error = 'Select at least 1 clothing item.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(servicesCommunityRepositoryProvider)
          .createLaundryOrder(
            hostelId: widget.hostelId,
            clothesCount: total,
            itemsBreakdown: _selectedBreakdown,
            photoBytes: _photoBytes,
            photoMimeType: _photoMime,
            pickupWindow: _pickupWindow,
            notes: _notesCtrl.text.trim().isEmpty
                ? null
                : _notesCtrl.text.trim(),
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final total = _totalClothes;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: HmColors.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'New Laundry Pickup',
                          style: HmTypography.base(
                            size: 18,
                            weight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Tap + / - to count each clothing type.',
                          style: HmTypography.base(
                            size: 12,
                            color: HmColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  HmStatusPill(
                    label: '$total items',
                    tone: total > 0
                        ? HmPillTone.primarySoft
                        : HmPillTone.neutral,
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: HmColors.errorSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: HmColors.error.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    _error!,
                    style: HmTypography.base(
                      size: 12,
                      weight: FontWeight.w500,
                      color: HmColors.error,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              for (final item in HmCatalogAssets.clothingItems) ...[
                _ClothingStepperRow(
                  item: item,
                  count: _counts[item.key] ?? 0,
                  onDecrement: () {
                    final cur = _counts[item.key] ?? 0;
                    if (cur > 0) {
                      setState(() => _counts[item.key] = cur - 1);
                    }
                  },
                  onIncrement: () {
                    final cur = _counts[item.key] ?? 0;
                    if (cur < 99) {
                      setState(() => _counts[item.key] = cur + 1);
                    }
                  },
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: HmColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: HmColors.primarySoftBorder),
                ),
                child: Row(
                  children: [
                    const HmSvgIcon(HmIcon.laundry, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Total Clothes Count',
                        style: HmTypography.base(
                          size: 13,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '$total items',
                      style: HmTypography.base(
                        size: 15,
                        weight: FontWeight.w700,
                        color: HmColors.primaryDark,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Preferred Pickup Window',
                style: HmTypography.base(size: 13, weight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final win in _pickupWindows)
                    ChoiceChip(
                      label: Text(win),
                      selected: _pickupWindow == win,
                      showCheckmark: false,
                      selectedColor: HmColors.primarySoft,
                      backgroundColor: HmColors.surface,
                      side: BorderSide(
                        color: _pickupWindow == win
                            ? HmColors.primary
                            : HmColors.border,
                      ),
                      labelStyle: HmTypography.base(
                        size: 12,
                        weight: FontWeight.w600,
                        color: _pickupWindow == win
                            ? HmColors.primaryDark
                            : HmColors.textPrimary,
                      ),
                      onSelected: (_) => setState(() => _pickupWindow = win),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Laundry Bag Photo (Optional)',
                style: HmTypography.base(size: 13, weight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              if (_photoBytes != null)
                HmCard(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          _photoBytes!,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _compressedBytesLen != null
                                  ? 'Compressed (${(_compressedBytesLen! / 1024).toStringAsFixed(0)} KB)'
                                  : 'Bag photo attached',
                              style: HmTypography.base(
                                size: 12,
                                color: HmColors.textSecondary,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _pickBagPhoto,
                            child: const Text('Replace'),
                          ),
                          TextButton(
                            onPressed: () => setState(() {
                              _photoBytes = null;
                              _photoMime = null;
                              _compressedBytesLen = null;
                            }),
                            child: Text(
                              'Remove',
                              style: HmTypography.base(
                                size: 13,
                                weight: FontWeight.w600,
                                color: HmColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              else
                HmOutlinedButton(
                  label: 'Upload Bag Photo (Optional)',
                  icon: HmIcon.camera,
                  onPressed: _pickBagPhoto,
                ),
              const SizedBox(height: 14),
              HmTextField(
                controller: _notesCtrl,
                label: 'Notes (Optional)',
                hintText: 'Separate whites, delicate wash, or pickup note',
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: HmOutlinedButton(
                      label: 'Cancel',
                      onPressed: _submitting
                          ? null
                          : () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: HmPrimaryButton(
                      label: total > 0
                          ? 'Place Order ($total)'
                          : 'Select Clothes',
                      isLoading: _submitting,
                      backgroundColor: total > 0
                          ? HmColors.primary
                          : HmColors.textSecondary,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClothingStepperRow extends StatelessWidget {
  const _ClothingStepperRow({
    required this.item,
    required this.count,
    required this.onDecrement,
    required this.onIncrement,
  });

  final HmCatalogItem item;
  final int count;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final active = count > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: active ? HmColors.primarySoft : HmColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? HmColors.primarySoftBorder : HmColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: HmColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: HmColors.border),
            ),
            child: HmSmartImage(
              source: HmCatalogAssets.catalogUri(item.key),
              width: 36,
              height: 36,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              item.label,
              style: HmTypography.base(
                size: 14,
                weight: FontWeight.w600,
                color: HmColors.textPrimary,
              ),
            ),
          ),
          _StepperButton(
            icon: Icons.remove,
            enabled: count > 0,
            tooltip: 'Decrease ${item.label}',
            onTap: onDecrement,
          ),
          SizedBox(
            width: 32,
            child: Center(
              child: Text(
                '$count',
                style: HmTypography.base(
                  size: 14,
                  weight: FontWeight.w700,
                  tabular: true,
                  color: active ? HmColors.primaryDark : HmColors.textSecondary,
                ),
              ),
            ),
          ),
          _StepperButton(
            icon: Icons.add,
            enabled: count < 99,
            tooltip: 'Increase ${item.label}',
            onTap: onIncrement,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.enabled,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: enabled ? HmColors.surface : HmColors.surfaceMuted,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: enabled ? HmColors.primary : HmColors.border,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 18,
            color: enabled ? HmColors.primary : HmColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _LaundryOrderDetailsSheet extends StatelessWidget {
  const _LaundryOrderDetailsSheet({required this.order});

  final LaundryOrder order;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM y, h:mm a');
    final hasBreakdown = order.itemsBreakdown.isNotEmpty;
    final hasPhoto =
        order.photoUrl != null && order.photoUrl!.trim().isNotEmpty;
    final hasNotes = order.notes != null && order.notes!.trim().isNotEmpty;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: HmColors.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Order Details',
                          style: HmTypography.base(
                            size: 18,
                            weight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          order.orderCode,
                          style: HmTypography.base(
                            size: 13,
                            weight: FontWeight.w600,
                            color: HmColors.primaryDark,
                            tabular: true,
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
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const HmSvgIcon(HmIcon.close, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              HmCard(
                color: HmColors.primarySoft,
                borderColor: HmColors.primarySoftBorder,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Total Clothes',
                            style: HmTypography.base(
                              size: 12,
                              color: HmColors.textSecondary,
                            ),
                          ),
                        ),
                        Text(
                          '${order.clothesCount} items',
                          style: HmTypography.base(
                            size: 15,
                            weight: FontWeight.w700,
                            tabular: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Placed At',
                            style: HmTypography.base(
                              size: 12,
                              color: HmColors.textSecondary,
                            ),
                          ),
                        ),
                        Text(
                          fmt.format(order.placedAt),
                          style: HmTypography.base(
                            size: 13,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    if (order.pickupWindow != null &&
                        order.pickupWindow!.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Pickup Window',
                              style: HmTypography.base(
                                size: 12,
                                color: HmColors.textSecondary,
                              ),
                            ),
                          ),
                          Text(
                            order.pickupWindow!,
                            style: HmTypography.base(
                              size: 13,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Clothing Breakdown',
                style: HmTypography.base(size: 15, weight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (hasBreakdown)
                for (final entry in order.itemsBreakdown.entries) ...[
                  HmCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: HmColors.primarySoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: HmSmartImage(
                            source: HmCatalogAssets.clothingPathForKey(
                              entry.key,
                            ),
                            width: 32,
                            height: 32,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            HmCatalogAssets.labelForKey(entry.key),
                            style: HmTypography.base(
                              size: 14,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                        HmStatusPill(
                          label: '× ${entry.value}',
                          tone: HmPillTone.primarySoft,
                          compact: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ]
              else
                HmCard(
                  child: Text(
                    'Total ${order.clothesCount} items (no per-item breakdown recorded).',
                    style: HmTypography.base(
                      size: 13,
                      color: HmColors.textSecondary,
                    ),
                  ),
                ),
              if (hasNotes) ...[
                const SizedBox(height: 12),
                Text(
                  'Pickup Notes',
                  style: HmTypography.base(size: 15, weight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                HmCard(
                  child: Text(
                    order.notes!,
                    style: HmTypography.base(
                      size: 13,
                      color: HmColors.textPrimary,
                    ),
                  ),
                ),
              ],
              if (hasPhoto) ...[
                const SizedBox(height: 12),
                Text(
                  'Laundry Bag Photo',
                  style: HmTypography.base(size: 15, weight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: HmSmartImage(
                    source: order.photoUrl!,
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => HmCard(
                      child: Row(
                        children: [
                          const HmSvgIcon(
                            HmIcon.camera,
                            size: 20,
                            color: HmColors.textMuted,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Bag photo unavailable',
                            style: HmTypography.base(
                              size: 13,
                              color: HmColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Anchored to Board 12 Hostel Fees & Paid Receipts download.
class HostelFeesScreen extends ConsumerWidget {
  const HostelFeesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feesAsync = ref.watch(feeRecordsProvider);
    final receiptsAsync = ref.watch(feeReceiptsProvider);
    final dateFmt = DateFormat('MMM d, y');

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Hostel Fees')),
      body: ListView(
        padding: HmSpacing.screenPadding,
        children: [
          feesAsync.when(
            loading: () =>
                const HmLoadingView(message: 'Loading fee ledger...'),
            error: (e, _) => HmErrorView(
              title: 'Could not load fee ledger',
              message: e.toString(),
              onRetry: () => ref.invalidate(feeRecordsProvider),
            ),
            data: (fees) {
              if (fees.isEmpty) {
                return const HmEmptyState(
                  title: 'No fee records issued',
                  message:
                      'Semester fee assessments and verified payment records from your institution appear here.',
                );
              }
              final f = fees.first;
              return HmCard(
                color: HmColors.primarySoft,
                borderColor: HmColors.primarySoftBorder,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Current Period',
                            style: HmTypography.base(
                              size: 11,
                              color: HmColors.textSecondary,
                            ),
                          ),
                          Text(
                            f.semesterLabel,
                            style: HmTypography.base(
                              size: 15,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${f.currencySymbol} ${f.amountDue.toStringAsFixed(0)}',
                          style: HmTypography.base(
                            size: 20,
                            weight: FontWeight.w700,
                            tabular: true,
                          ),
                        ),
                        HmStatusPill(
                          label: f.status.toUpperCase(),
                          tone: f.status == 'paid'
                              ? HmPillTone.success
                              : HmPillTone.amber,
                          compact: true,
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          Text(
            'Paid Receipts',
            style: HmTypography.base(size: 16, weight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          receiptsAsync.when(
            loading: () => const HmLoadingView(message: 'Loading receipts...'),
            error: (e, _) => HmErrorView(
              title: 'Could not load receipts',
              message: e.toString(),
              onRetry: () => ref.invalidate(feeReceiptsProvider),
            ),
            data: (receipts) {
              if (receipts.isEmpty) {
                return const HmEmptyState(
                  title: 'No payment receipts yet',
                  message:
                      'Only verified institutional payment records generate downloadable receipts.',
                );
              }
              return Column(
                children: [
                  for (final r in receipts) ...[
                    HmCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.receiptNumber,
                                  style: HmTypography.base(
                                    size: 14,
                                    weight: FontWeight.w700,
                                    tabular: true,
                                  ),
                                ),
                                Text(
                                  '${r.details} · ${dateFmt.format(r.paidAt)}',
                                  style: HmTypography.base(
                                    size: 12,
                                    color: HmColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  '${r.currencySymbol} ${r.amount.toStringAsFixed(2)}',
                                  style: HmTypography.base(
                                    size: 13,
                                    weight: FontWeight.w600,
                                    color: HmColors.primaryDark,
                                    tabular: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          HmOutlinedButton(
                            label: 'Download',
                            icon: HmIcon.download,
                            fullWidth: false,
                            onPressed: () => ref
                                .read(receiptPdfServiceProvider)
                                .downloadOrShareReceipt(r),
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
    );
  }
}

/// Anchored to Board 04 Screen 4 & Board 12 Visitor Registration.
class VisitorRegistrationScreen extends ConsumerStatefulWidget {
  const VisitorRegistrationScreen({super.key});

  @override
  ConsumerState<VisitorRegistrationScreen> createState() =>
      _VisitorRegistrationScreenState();
}

class _VisitorRegistrationScreenState
    extends ConsumerState<VisitorRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _purposeCtrl = TextEditingController();
  String _relation = 'Parent';
  DateTime _visitDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _visitTime = const TimeOfDay(hour: 10, minute: 30);
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _purposeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final hostelId = ref.read(currentMembershipProvider).valueOrNull?.hostelId;
    if (hostelId == null || hostelId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Hostel assignment is required before registering a visitor.',
          ),
        ),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref
          .read(operationsRepositoryProvider)
          .createVisitorRequest(
            hostelId: hostelId,
            visitorName: _nameCtrl.text,
            relationship: _relation,
            visitDate: _visitDate,
            visitTime: _visitTime.format(context),
            purpose: _purposeCtrl.text,
          );
      _nameCtrl.clear();
      _purposeCtrl.clear();
      ref.invalidate(myVisitorsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Visitor request submitted.')),
        );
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
    final visitorsAsync = ref.watch(myVisitorsProvider);
    final dateFmt = DateFormat('d MMM y');

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Visitor Registration')),
      body: ListView(
        padding: HmSpacing.screenPadding,
        children: [
          Center(child: SvgPicture.asset(HmAssets.visitorBadge, width: 88)),
          const SizedBox(height: 12),
          Text(
            'Register a Visitor',
            textAlign: TextAlign.center,
            style: HmTypography.base(size: 20, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Create a visitor entry request for your guests to access the hostel.',
            textAlign: TextAlign.center,
            style: HmTypography.base(size: 13, color: HmColors.textSecondary),
          ),
          const SizedBox(height: 16),
          HmCard(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HmTextField(
                    controller: _nameCtrl,
                    label: 'Visitor Name *',
                    hintText: 'Enter full name',
                    prefixIcon: HmIcon.profile,
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Required.' : null,
                  ),
                  const SizedBox(height: 12),
                  HmDropdownField<String>(
                    label: 'Relation *',
                    value: _relation,
                    prefixIcon: HmIcon.users,
                    items: const [
                      DropdownMenuItem(value: 'Parent', child: Text('Parent')),
                      DropdownMenuItem(
                        value: 'Guardian',
                        child: Text('Guardian'),
                      ),
                      DropdownMenuItem(
                        value: 'Sibling',
                        child: Text('Sibling'),
                      ),
                      DropdownMenuItem(value: 'Guest', child: Text('Guest')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _relation = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: HmCard(
                          onTap: () async {
                            final d = await showDatePicker(
                              context: context,
                              initialDate: _visitDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(
                                const Duration(days: 90),
                              ),
                            );
                            if (d != null) setState(() => _visitDate = d);
                          },
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Visit Date *',
                                style: HmTypography.base(
                                  size: 11,
                                  color: HmColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                dateFmt.format(_visitDate),
                                style: HmTypography.base(
                                  size: 14,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: HmCard(
                          onTap: () async {
                            final t = await showTimePicker(
                              context: context,
                              initialTime: _visitTime,
                            );
                            if (t != null) setState(() => _visitTime = t);
                          },
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Visit Time *',
                                style: HmTypography.base(
                                  size: 11,
                                  color: HmColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _visitTime.format(context),
                                style: HmTypography.base(
                                  size: 14,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  HmTextField(
                    controller: _purposeCtrl,
                    label: 'Purpose *',
                    hintText: 'Enter purpose of visit',
                    maxLines: 3,
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Required.' : null,
                  ),
                  const SizedBox(height: 16),
                  HmPrimaryButton(
                    label: 'Submit Request',
                    isLoading: _submitting,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Recent Visitor Requests',
            style: HmTypography.base(size: 15, weight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          visitorsAsync.when(
            loading: () => const HmLoadingView(message: 'Loading visitors...'),
            error: (e, _) => HmErrorView(
              title: 'Could not load visitor requests',
              message: e.toString(),
              onRetry: () => ref.invalidate(myVisitorsProvider),
            ),
            data: (visitors) {
              if (visitors.isEmpty) {
                return const HmEmptyState(
                  title: 'No visitor requests yet',
                  message: 'Submitted visitor entries will appear here.',
                );
              }
              return Column(
                children: [
                  for (final v in visitors) ...[
                    HmCard(
                      child: Row(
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
                                  '${dateFmt.format(v.visitDate)} · ${v.visitTime} · ${v.purpose}',
                                  style: HmTypography.base(
                                    size: 12,
                                    color: HmColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          HmStatusPill(
                            label: v.status,
                            tone: v.status == 'approved'
                                ? HmPillTone.success
                                : v.status == 'declined'
                                ? HmPillTone.error
                                : HmPillTone.amber,
                            compact: true,
                          ),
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
    );
  }
}
