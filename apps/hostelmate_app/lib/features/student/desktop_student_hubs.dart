import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/models/operations_models.dart';
import '../../core/models/services_community_models.dart';
import '../../core/providers/app_providers.dart';
import 'community_hub_screens.dart';
import 'laundry_fees_visitors_screens.dart';

/// Anchored to Board 12: Desktop Student Services Bento (Laundry, Fees, Inbox, Visitors).
class StudentServicesHubScreen extends ConsumerStatefulWidget {
  const StudentServicesHubScreen({super.key});

  @override
  ConsumerState<StudentServicesHubScreen> createState() =>
      _StudentServicesHubScreenState();
}

class _StudentServicesHubScreenState
    extends ConsumerState<StudentServicesHubScreen> {
  final _visitorNameCtrl = TextEditingController();
  final _visitorTimeCtrl = TextEditingController(text: '10:30 AM');
  final _visitorPurposeCtrl = TextEditingController();
  String _visitorRelationship = 'Parent';
  DateTime _visitorDate = DateTime.now();
  bool _submittingVisitor = false;

  @override
  void dispose() {
    _visitorNameCtrl.dispose();
    _visitorTimeCtrl.dispose();
    _visitorPurposeCtrl.dispose();
    super.dispose();
  }

  void _clearVisitorForm() {
    setState(() {
      _visitorNameCtrl.clear();
      _visitorTimeCtrl.text = '10:30 AM';
      _visitorPurposeCtrl.clear();
      _visitorRelationship = 'Parent';
      _visitorDate = DateTime.now();
    });
  }

  Future<void> _submitVisitorForm() async {
    final hostelId = ref.read(currentMembershipProvider).valueOrNull?.hostelId;
    if (hostelId == null || hostelId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hostel assignment is required first.')),
      );
      return;
    }
    if (_visitorNameCtrl.text.trim().isEmpty ||
        _visitorPurposeCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter visitor name and purpose of visit.'),
        ),
      );
      return;
    }
    setState(() => _submittingVisitor = true);
    try {
      await ref
          .read(operationsRepositoryProvider)
          .createVisitorRequest(
            hostelId: hostelId,
            visitorName: _visitorNameCtrl.text.trim(),
            relationship: _visitorRelationship,
            visitDate: _visitorDate,
            visitTime: _visitorTimeCtrl.text.trim(),
            purpose: _visitorPurposeCtrl.text.trim(),
          );
      _clearVisitorForm();
      ref.invalidate(myVisitorsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Visitor approval request submitted.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _submittingVisitor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(unreadNotificationsCountProvider);
    final laundryAsync = ref.watch(laundryOrdersProvider);
    final feesAsync = ref.watch(feeRecordsProvider);
    final receiptsAsync = ref.watch(feeReceiptsProvider);
    final inboxAsync = ref.watch(notificationsProvider);
    final visitorsAsync = ref.watch(myVisitorsProvider);

    return HmStaffTopNavShell(
      roleBadge: 'STUDENT SERVICES',
      brandSubtitle: 'STUDENT SERVICES',
      variant: HmTopNavVariant.mintStripBar,
      unreadCount: unread,
      onNotificationTap: () => context.go('/inbox'),
      currentIndex: 1,
      onSelect: (idx) {
        switch (idx) {
          case 0:
            context.go('/student/home');
          case 1:
            context.go('/student/services');
          case 2:
            context.go('/inbox');
          case 3:
            context.go('/student/profile');
        }
      },
      items: [
        const HmNavItem(
          label: 'Home',
          icon: HmIcon.home,
          activeIcon: HmIcon.homeActive,
        ),
        const HmNavItem(
          label: 'Services',
          icon: HmIcon.services,
          activeIcon: HmIcon.servicesActive,
        ),
        HmNavItem(
          label: 'Inbox',
          icon: HmIcon.inbox,
          activeIcon: HmIcon.inboxActive,
          badgeCount: unread,
        ),
        const HmNavItem(
          label: 'Profile',
          icon: HmIcon.profile,
          activeIcon: HmIcon.profileActive,
        ),
      ],
      body: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 900;
          final laundryCard = _buildLaundryPanel(context, laundryAsync);
          final feesCard = _buildFeesPanel(
            context,
            ref,
            feesAsync,
            receiptsAsync,
          );
          final inboxCard = _buildInboxPanel(context, inboxAsync);
          final visitorsCard = _buildVisitorsPanel(context, visitorsAsync);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (wide) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: laundryCard),
                    const SizedBox(width: 16),
                    Expanded(child: feesCard),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: inboxCard),
                    const SizedBox(width: 16),
                    Expanded(child: visitorsCard),
                  ],
                ),
              ] else ...[
                laundryCard,
                const SizedBox(height: 14),
                feesCard,
                const SizedBox(height: 14),
                inboxCard,
                const SizedBox(height: 14),
                visitorsCard,
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildLaundryPanel(
    BuildContext context,
    AsyncValue<List<LaundryOrder>> laundryAsync,
  ) {
    final fmt = DateFormat('MMM d, h:mm a');
    return HmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const HmSvgIcon(HmIcon.laundry, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Laundry Tracking',
                      style: HmTypography.base(
                        size: 16,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Track your laundry pickup, progress, and delivery.',
                      style: HmTypography.base(
                        size: 12,
                        color: HmColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              HmOutlinedButton(
                label: 'Open',
                fullWidth: false,
                onPressed: () => context.push('/student/laundry'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          laundryAsync.when(
            loading: () => const HmLoadingView(),
            error: (e, _) =>
                HmErrorView(title: 'Laundry error', message: e.toString()),
            data: (orders) {
              if (orders.isEmpty) {
                return HmEmptyState(
                  title: 'No laundry orders',
                  message: 'Request a pickup to track laundry stages.',
                  actionLabel: 'Request Pickup',
                  onAction: () => context.push('/student/laundry'),
                );
              }
              final cur = orders.first;
              final activeIdx = LaundryStage.values.indexOf(cur.stage);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                                '${cur.orderCode} · ${cur.clothesCount} items${cur.pickupWindow != null && cur.pickupWindow!.isNotEmpty ? ' · ${cur.pickupWindow}' : ''}\n${fmt.format(cur.placedAt)}',
                                style: HmTypography.base(
                                  size: 13,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                            HmStatusPill(label: cur.stage.label, compact: true),
                          ],
                        ),
                        if (cur.itemsBreakdown.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final entry in cur.itemsBreakdown.entries)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: HmColors.surface,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: HmColors.primarySoftBorder,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      HmCatalogImage(
                                        source:
                                            HmCatalogAssets.clothingPathForKey(
                                              entry.key,
                                            ),
                                        width: 18,
                                        height: 18,
                                        borderRadius: 4,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        '${HmCatalogAssets.labelForKey(entry.key)} × ${entry.value}',
                                        style: HmTypography.base(
                                          size: 11,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  HmHorizontalTimeline(
                    steps: [
                      for (var i = 0; i < LaundryStage.values.length; i++)
                        HmTimelineStep(
                          title: LaundryStage.values[i].label,
                          state: i < activeIdx
                              ? HmStepState.completed
                              : i == activeIdx
                              ? HmStepState.active
                              : HmStepState.pending,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      HmOutlinedButton(
                        label: 'Order Details',
                        icon: HmIcon.infoCircle,
                        fullWidth: false,
                        onPressed: () => _showLaundryOrderDetails(context, cur),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  void _showLaundryOrderDetails(BuildContext context, LaundryOrder order) {
    final fmt = DateFormat('MMM d, h:mm a');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Order ${order.orderCode}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Stage: ${order.stage.label} · ${order.clothesCount} items',
                style: HmTypography.base(size: 13, weight: FontWeight.w600),
              ),
              Text(
                'Placed: ${fmt.format(order.placedAt)}',
                style: HmTypography.base(
                  size: 12,
                  color: HmColors.textSecondary,
                ),
              ),
              if (order.pickupWindow != null && order.pickupWindow!.isNotEmpty)
                Text(
                  'Pickup: ${order.pickupWindow}',
                  style: HmTypography.base(
                    size: 12,
                    color: HmColors.textSecondary,
                  ),
                ),
              if (order.itemsBreakdown.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Clothing Breakdown',
                  style: HmTypography.base(size: 13, weight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                for (final entry in order.itemsBreakdown.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        HmCatalogImage(
                          source: HmCatalogAssets.clothingPathForKey(entry.key),
                          width: 28,
                          height: 28,
                          borderRadius: 6,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            HmCatalogAssets.labelForKey(entry.key),
                            style: HmTypography.base(size: 13),
                          ),
                        ),
                        Text(
                          '× ${entry.value}',
                          style: HmTypography.base(
                            size: 13,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              if (order.notes != null && order.notes!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Notes: ${order.notes}',
                  style: HmTypography.base(
                    size: 12,
                    color: HmColors.textSecondary,
                  ),
                ),
              ],
              if (order.photoUrl != null && order.photoUrl!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Laundry Bag Photo',
                  style: HmTypography.base(size: 13, weight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: HmSmartImage(
                    source: order.photoUrl!,
                    width: double.infinity,
                    height: 160,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildFeesPanel(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<FeeRecord>> feesAsync,
    AsyncValue<List<FeeReceipt>> receiptsAsync,
  ) {
    final fmt = DateFormat('MMM d, y');
    return HmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const HmSvgIcon(HmIcon.fees, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hostel Fees',
                      style: HmTypography.base(
                        size: 16,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'View semester fee details and download payment receipts.',
                      style: HmTypography.base(
                        size: 12,
                        color: HmColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              HmOutlinedButton(
                label: 'View All',
                fullWidth: false,
                onPressed: () => context.push('/student/fees'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          feesAsync.when(
            loading: () => const HmLoadingView(),
            error: (e, _) =>
                HmErrorView(title: 'Fee ledger error', message: e.toString()),
            data: (fees) {
              if (fees.isEmpty) {
                return const HmEmptyState(
                  title: 'No fee records issued',
                  message: 'Fee assessments from administration appear here.',
                );
              }
              final f = fees.first;
              final receipts =
                  receiptsAsync.valueOrNull ?? const <FeeReceipt>[];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HmCard(
                    color: HmColors.primarySoft,
                    borderColor: HmColors.primarySoftBorder,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            f.semesterLabel,
                            style: HmTypography.base(
                              size: 14,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          '${f.currencySymbol} ${f.amountDue.toStringAsFixed(0)}',
                          style: HmTypography.base(
                            size: 18,
                            weight: FontWeight.w700,
                            tabular: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        HmStatusPill(
                          label: f.status.toUpperCase(),
                          tone: f.status == 'paid'
                              ? HmPillTone.success
                              : HmPillTone.amber,
                          compact: true,
                        ),
                      ],
                    ),
                  ),
                  if (receipts.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    for (final r in receipts.take(2))
                      HmListRow(
                        icon: HmIcon.document,
                        title: '${r.receiptNumber} · ${r.details}',
                        subtitle:
                            '${r.currencySymbol} ${r.amount.toStringAsFixed(0)} · ${fmt.format(r.paidAt)}',
                        trailing: HmOutlinedButton(
                          label: 'Download',
                          icon: HmIcon.download,
                          fullWidth: false,
                          onPressed: () => ref
                              .read(receiptPdfServiceProvider)
                              .downloadOrShareReceipt(r),
                        ),
                      ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInboxPanel(
    BuildContext context,
    AsyncValue<List<NotificationItem>> inboxAsync,
  ) {
    return HmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const HmSvgIcon(HmIcon.inbox, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Inbox',
                  style: HmTypography.base(size: 16, weight: FontWeight.w700),
                ),
              ),
              HmOutlinedButton(
                label: 'Open Inbox',
                fullWidth: false,
                onPressed: () => context.go('/inbox'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          inboxAsync.when(
            loading: () => const HmLoadingView(),
            error: (e, _) =>
                HmErrorView(title: 'Inbox error', message: e.toString()),
            data: (items) {
              if (items.isEmpty) {
                return const HmEmptyState(
                  title: 'No inbox messages',
                  message: 'Notices and service updates appear here.',
                );
              }
              return Column(
                children: [
                  for (final n in items.take(3))
                    HmListRow(
                      icon: n.kind == 'notice'
                          ? HmIcon.notice
                          : HmIcon.infoCircle,
                      title: n.title,
                      subtitle: n.body,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVisitorsPanel(
    BuildContext context,
    AsyncValue<List<VisitorRecord>> visitorsAsync,
  ) {
    final dateFmt = DateFormat('MMM d, y');
    return HmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const HmSvgIcon(HmIcon.visitor, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Visitor Registration',
                      style: HmTypography.base(
                        size: 16,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Register a visitor for hostel entry and request approval.',
                      style: HmTypography.base(
                        size: 12,
                        color: HmColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              HmOutlinedButton(
                label: 'History',
                fullWidth: false,
                onPressed: () => context.push('/student/visitors'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: HmTextField(
                  controller: _visitorNameCtrl,
                  label: 'Visitor Name *',
                  hintText: 'Full name',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: HmDropdownField<String>(
                  label: 'Relationship *',
                  value: _visitorRelationship,
                  items: const [
                    DropdownMenuItem(value: 'Parent', child: Text('Parent')),
                    DropdownMenuItem(value: 'Sibling', child: Text('Sibling')),
                    DropdownMenuItem(
                      value: 'Guardian',
                      child: Text('Guardian'),
                    ),
                    DropdownMenuItem(value: 'Friend', child: Text('Friend')),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _visitorRelationship = v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _visitorDate,
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 1),
                      ),
                      lastDate: DateTime.now().add(const Duration(days: 60)),
                    );
                    if (picked != null) {
                      setState(() => _visitorDate = picked);
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Visit Date *',
                    ),
                    child: Text(
                      dateFmt.format(_visitorDate),
                      style: HmTypography.base(size: 14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: HmTextField(
                  controller: _visitorTimeCtrl,
                  label: 'Arrival Time *',
                  hintText: '10:30 AM',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          HmTextField(
            controller: _visitorPurposeCtrl,
            label: 'Request Approval *',
            hintText: 'Purpose of visit',
            maxLines: 2,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              HmOutlinedButton(
                label: 'Clear',
                fullWidth: false,
                onPressed: _submittingVisitor ? null : _clearVisitorForm,
              ),
              const SizedBox(width: 10),
              HmPrimaryButton(
                label: 'Request Approval',
                icon: HmIcon.send,
                fullWidth: false,
                isLoading: _submittingVisitor,
                onPressed: _submitVisitorForm,
              ),
            ],
          ),
          const SizedBox(height: 12),
          visitorsAsync.when(
            loading: () => const HmLoadingView(),
            error: (e, _) =>
                HmErrorView(title: 'Visitor error', message: e.toString()),
            data: (visitors) {
              if (visitors.isEmpty) {
                return const HmEmptyState(
                  title: 'No visitor requests',
                  message: 'Submitted visitor entry requests appear here.',
                );
              }
              return Column(
                children: [
                  for (final v in visitors.take(2))
                    HmListRow(
                      icon: HmIcon.profile,
                      title: '${v.visitorName} (${v.relationship})',
                      subtitle: '${v.visitTime} · ${v.purpose}',
                      trailing: HmStatusPill(label: v.status, compact: true),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Anchored to Board 13: Desktop Student Community, Marketplace, Lost & Found, Expenses & Emergency Bento.
class StudentCommunityHubScreen extends ConsumerWidget {
  const StudentCommunityHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationsCountProvider);
    final listingsAsync = ref.watch(marketplaceProvider);
    final lostFoundAsync = ref.watch(lostFoundProvider);
    final expensesAsync = ref.watch(sharedExpensesProvider);
    final contactsAsync = ref.watch(emergencyContactsProvider);

    return HmStaffTopNavShell(
      roleBadge: 'STUDENT COMMUNITY',
      brandSubtitle: 'STUDENT COMMUNITY',
      variant: HmTopNavVariant.mintStripBar,
      unreadCount: unread,
      onNotificationTap: () => context.go('/inbox'),
      currentIndex: 1,
      onSelect: (idx) {
        switch (idx) {
          case 0:
            context.go('/student/home');
          case 1:
            context.go('/student/services');
          case 2:
            context.go('/inbox');
          case 3:
            context.go('/student/profile');
        }
      },
      items: [
        const HmNavItem(
          label: 'Home',
          icon: HmIcon.home,
          activeIcon: HmIcon.homeActive,
        ),
        const HmNavItem(
          label: 'Services',
          icon: HmIcon.services,
          activeIcon: HmIcon.servicesActive,
        ),
        HmNavItem(
          label: 'Inbox',
          icon: HmIcon.inbox,
          activeIcon: HmIcon.inboxActive,
          badgeCount: unread,
        ),
        const HmNavItem(
          label: 'Profile',
          icon: HmIcon.profile,
          activeIcon: HmIcon.profileActive,
        ),
      ],
      body: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 900;
          final marketCard = HmCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const HmSvgIcon(HmIcon.marketplace, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Campus Marketplace',
                        style: HmTypography.base(
                          size: 16,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    HmPrimaryButton(
                      label: '+ Sell Item',
                      fullWidth: false,
                      onPressed: () => context.push('/student/marketplace'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                listingsAsync.when(
                  loading: () => const HmLoadingView(),
                  error: (e, _) =>
                      HmErrorView(title: 'Error', message: e.toString()),
                  data: (items) {
                    if (items.isEmpty) {
                      return const HmEmptyState(
                        title: 'No marketplace items yet',
                        message:
                            'Verified resident listings appear here once published.',
                      );
                    }
                    return Column(
                      children: [
                        for (final item in items.take(4))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              onTap: () => context.push('/student/marketplace'),
                              borderRadius: BorderRadius.circular(10),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child:
                                        item.imageUrl != null &&
                                            item.imageUrl!.isNotEmpty
                                        ? HmSmartImage(
                                            source: item.imageUrl!,
                                            width: 48,
                                            height: 48,
                                            fit: BoxFit.cover,
                                          )
                                        : Container(
                                            width: 48,
                                            height: 48,
                                            color: HmColors.primarySoft,
                                            alignment: Alignment.center,
                                            child: const HmSvgIcon(
                                              HmIcon.marketplace,
                                              size: 20,
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.title,
                                          style: HmTypography.base(
                                            size: 14,
                                            weight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          item.category,
                                          style: HmTypography.base(
                                            size: 12,
                                            color: HmColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${item.currencySymbol} ${item.price.toStringAsFixed(0)}',
                                    style: HmTypography.base(
                                      size: 14,
                                      weight: FontWeight.w700,
                                      color: HmColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          );

          final lostCard = HmCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const HmSvgIcon(HmIcon.lostFound, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Lost & Found',
                        style: HmTypography.base(
                          size: 16,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    HmOutlinedButton(
                      label: '+ Report Item',
                      fullWidth: false,
                      onPressed: () => context.push('/student/lost-found'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                lostFoundAsync.when(
                  loading: () => const HmLoadingView(),
                  error: (e, _) =>
                      HmErrorView(title: 'Error', message: e.toString()),
                  data: (items) {
                    if (items.isEmpty) {
                      return const HmEmptyState(
                        title: 'No lost or found reports',
                        message: 'Report misplaced or recovered items.',
                      );
                    }
                    return Column(
                      children: [
                        for (final item in items.take(3))
                          HmListRow(
                            icon: HmIcon.lostFound,
                            title: item.title,
                            subtitle: item.locationText,
                            trailing: HmStatusPill(
                              label: item.kind.toUpperCase(),
                              tone: item.kind == 'found'
                                  ? HmPillTone.success
                                  : HmPillTone.error,
                              compact: true,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          );

          final expensesCard = HmCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const HmSvgIcon(HmIcon.expenses, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Shared Expenses',
                        style: HmTypography.base(
                          size: 16,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    HmPrimaryButton(
                      label: 'Split Expense',
                      fullWidth: false,
                      onPressed: () => context.push('/student/expenses'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                expensesAsync.when(
                  loading: () => const HmLoadingView(),
                  error: (e, _) =>
                      HmErrorView(title: 'Error', message: e.toString()),
                  data: (expenses) {
                    if (expenses.isEmpty) {
                      return const HmEmptyState(
                        title: 'No shared room expenses',
                        message: 'Track and split common room expenses here.',
                      );
                    }
                    return Column(
                      children: [
                        for (final ex in expenses.take(4))
                          HmListRow(
                            icon: HmIcon.expenses,
                            title: ex.title,
                            subtitle: '${ex.memberCount} members',
                            trailing: Text(
                              '${ex.currencySymbol} ${ex.totalAmount.toStringAsFixed(0)}',
                              style: HmTypography.base(
                                size: 13,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          );

          final emergencyCard = HmCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const HmSvgIcon(
                      HmIcon.emergencySiren,
                      size: 22,
                      color: HmColors.error,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Help & Emergency',
                        style: HmTypography.base(
                          size: 16,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    HmOutlinedButton(
                      label: 'Open Alert Panel',
                      fullWidth: false,
                      onPressed: () => context.push('/student/emergency'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                contactsAsync.when(
                  loading: () => const HmLoadingView(),
                  error: (e, _) =>
                      HmErrorView(title: 'Error', message: e.toString()),
                  data: (contacts) {
                    if (contacts.isEmpty) {
                      return const HmEmptyState(
                        title: 'No emergency contacts configured',
                        message:
                            'Authorized hostel emergency contacts appear here.',
                      );
                    }
                    return Column(
                      children: [
                        for (final ct in contacts.take(3))
                          HmListRow(
                            icon: HmIcon.phone,
                            title: '${ct.roleTitle} (${ct.label})',
                            subtitle: '${ct.phoneNumber} · ${ct.availability}',
                            trailing: HmOutlinedButton(
                              label: 'Call',
                              fullWidth: false,
                              onPressed: ct.phoneNumber.trim().isEmpty
                                  ? null
                                  : () => launchUrl(
                                      Uri.parse('tel:${ct.phoneNumber.trim()}'),
                                    ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          );

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (wide) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: marketCard),
                    const SizedBox(width: 16),
                    Expanded(child: lostCard),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: expensesCard),
                    const SizedBox(width: 16),
                    Expanded(child: emergencyCard),
                  ],
                ),
              ] else ...[
                marketCard,
                const SizedBox(height: 14),
                lostCard,
                const SizedBox(height: 14),
                expensesCard,
                const SizedBox(height: 14),
                emergencyCard,
              ],
            ],
          );
        },
      ),
    );
  }
}
