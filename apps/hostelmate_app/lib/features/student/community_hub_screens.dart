import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/models/organization_models.dart';
import '../../core/models/services_community_models.dart';
import '../../core/models/user_role.dart';
import '../../core/providers/app_providers.dart';

final communityPostsProvider = FutureProvider<List<CommunityPost>>((ref) async {
  final orgId = ref
      .watch(currentMembershipProvider)
      .valueOrNull
      ?.organizationId;
  if (orgId == null || orgId.isEmpty) return const [];
  return ref
      .watch(servicesCommunityRepositoryProvider)
      .fetchCommunityPosts(orgId);
});

final marketplaceProvider = FutureProvider<List<MarketplaceListing>>((
  ref,
) async {
  final orgId = ref
      .watch(currentMembershipProvider)
      .valueOrNull
      ?.organizationId;
  if (orgId == null || orgId.isEmpty) return const [];
  return ref
      .watch(servicesCommunityRepositoryProvider)
      .fetchMarketplaceListings(orgId);
});

final lostFoundProvider = FutureProvider<List<LostFoundItem>>((ref) async {
  final orgId = ref
      .watch(currentMembershipProvider)
      .valueOrNull
      ?.organizationId;
  if (orgId == null || orgId.isEmpty) return const [];
  return ref
      .watch(servicesCommunityRepositoryProvider)
      .fetchLostFoundItems(orgId);
});

final sharedExpensesProvider = FutureProvider<List<SharedExpense>>((ref) async {
  final roomId = ref.watch(currentMembershipProvider).valueOrNull?.roomId;
  if (roomId == null || roomId.isEmpty) return const [];
  return ref
      .watch(servicesCommunityRepositoryProvider)
      .fetchSharedExpenses(roomId);
});

final settlementsProvider = FutureProvider<List<Settlement>>((ref) async {
  final roomId = ref.watch(currentMembershipProvider).valueOrNull?.roomId;
  if (roomId == null || roomId.isEmpty) return const [];
  return ref
      .watch(servicesCommunityRepositoryProvider)
      .fetchSettlements(roomId);
});

final emergencyContactsProvider = FutureProvider<List<EmergencyContact>>((
  ref,
) async {
  final hostelId = ref.watch(currentMembershipProvider).valueOrNull?.hostelId;
  if (hostelId == null || hostelId.isEmpty) return const [];
  return ref
      .watch(servicesCommunityRepositoryProvider)
      .fetchEmergencyContacts(hostelId);
});

/// Anchored to Board 05 Screen 1: Student Community.
class StudentCommunityScreen extends ConsumerStatefulWidget {
  const StudentCommunityScreen({super.key});

  @override
  ConsumerState<StudentCommunityScreen> createState() =>
      _StudentCommunityScreenState();
}

class _StudentCommunityScreenState
    extends ConsumerState<StudentCommunityScreen> {
  String _kind = 'post'; // 'post' | 'group' | 'event' | 'poll'

  Future<void> _createPostDialog() async {
    final orgId = ref
        .read(currentMembershipProvider)
        .valueOrNull
        ?.organizationId;
    if (orgId == null) return;
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    final optsCtrl = TextEditingController();
    var kind = _kind;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Create Community Post'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                HmDropdownField<String>(
                  label: 'Type',
                  value: kind,
                  items: const [
                    DropdownMenuItem(
                      value: 'post',
                      child: Text('Discussion Post'),
                    ),
                    DropdownMenuItem(
                      value: 'group',
                      child: Text('Study / Activity Group'),
                    ),
                    DropdownMenuItem(
                      value: 'event',
                      child: Text('Campus Event'),
                    ),
                    DropdownMenuItem(
                      value: 'poll',
                      child: Text('Community Poll'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setS(() => kind = v);
                  },
                ),
                const SizedBox(height: 10),
                HmTextField(controller: titleCtrl, label: 'Title'),
                const SizedBox(height: 10),
                HmTextField(
                  controller: bodyCtrl,
                  label: 'Details',
                  maxLines: 3,
                ),
                if (kind == 'poll') ...[
                  const SizedBox(height: 10),
                  HmTextField(
                    controller: optsCtrl,
                    label: 'Poll options (comma-separated)',
                    hintText: 'Option A, Option B',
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
              child: const Text('Publish'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      final opts = kind == 'poll'
          ? optsCtrl.text
                .split(',')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList()
          : const <String>[];
      await ref
          .read(servicesCommunityRepositoryProvider)
          .createCommunityPost(
            organizationId: orgId,
            kind: kind,
            title: titleCtrl.text,
            body: bodyCtrl.text,
            pollOptions: opts,
          );
      ref.invalidate(communityPostsProvider);
    }
    titleCtrl.dispose();
    bodyCtrl.dispose();
    optsCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final postsAsync = ref.watch(communityPostsProvider);

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Student Community')),
      body: RefreshIndicator(
        color: HmColors.primary,
        onRefresh: () async => ref.invalidate(communityPostsProvider),
        child: ListView(
          padding: HmSpacing.screenPadding,
          children: [
            const HmHeroBanner(
              eyebrow: 'Student Community',
              title: 'Connect, Share,\nCollaborate',
              lineArtAsset: HmAssets.communityLineArt,
              trailingWidth: 165,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                for (final item in [
                  ('Posts', HmIcon.posts, 'post'),
                  ('Groups', HmIcon.users, 'group'),
                  ('Events', HmIcon.calendar, 'event'),
                  ('Polls', HmIcon.polls, 'poll'),
                ]) ...[
                  Expanded(
                    child: HmQuickActionTile(
                      icon: item.$2,
                      label: item.$1,
                      backgroundColor: _kind == item.$3
                          ? HmColors.primary
                          : HmColors.primarySoft,
                      iconColor: _kind == item.$3
                          ? HmColors.textOnPrimary
                          : HmColors.primary,
                      onTap: () => setState(() => _kind = item.$3),
                    ),
                  ),
                  if (item.$3 != 'poll') const SizedBox(width: 8),
                ],
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Text(
                  'Recent Discussions',
                  style: HmTypography.base(size: 16, weight: FontWeight.w700),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => context.push('/student/marketplace'),
                  child: const Text('Marketplace'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            postsAsync.when(
              loading: () => const HmLoadingView(message: 'Loading posts...'),
              error: (e, _) => HmErrorView(
                title: 'Could not load community',
                message: e.toString(),
                onRetry: () => ref.invalidate(communityPostsProvider),
              ),
              data: (posts) {
                final filtered = posts.where((p) => p.kind == _kind).toList();
                if (filtered.isEmpty) {
                  return HmEmptyState(
                    title: 'No ${_kind}s yet',
                    message:
                        'Start the first authentic discussion, study group, event, or poll for your hostel.',
                    actionLabel: 'Create Post',
                    onAction: _createPostDialog,
                  );
                }
                return Column(
                  children: [
                    for (final p in filtered) ...[
                      HmCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: HmColors.primarySoft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  alignment: Alignment.center,
                                  child: const HmSvgIcon(
                                    HmIcon.posts,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.title,
                                        style: HmTypography.base(
                                          size: 14,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${p.authorName} · ${p.replyCount} replies',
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
                            if (p.body.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                p.body,
                                style: HmTypography.base(
                                  size: 13,
                                  color: HmColors.textSecondary,
                                ),
                              ),
                            ],
                            if (p.pollOptions.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              for (var i = 0; i < p.pollOptions.length; i++)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: HmOutlinedButton(
                                    label:
                                        '${p.pollOptions[i]} (${i < p.pollCounts.length ? p.pollCounts[i] : 0})',
                                    onPressed: () async {
                                      await ref
                                          .read(
                                            servicesCommunityRepositoryProvider,
                                          )
                                          .votePoll(
                                            postId: p.id,
                                            optionIndex: i,
                                          );
                                      ref.invalidate(communityPostsProvider);
                                    },
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            HmPrimaryButton(
              label: 'Create Post',
              icon: HmIcon.edit,
              onPressed: _createPostDialog,
            ),
          ],
        ),
      ),
    );
  }
}

/// Anchored to Board 05 Screen 2: Campus Marketplace.
class MarketplaceScreen extends ConsumerStatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  ConsumerState<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends ConsumerState<MarketplaceScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedCategory = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _listNewItem() async {
    final orgId = ref
        .read(currentMembershipProvider)
        .valueOrNull
        ?.organizationId;
    if (orgId == null) return;
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    var category = 'Books';
    Uint8List? photoBytes;
    String? photoMime;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('List an Item'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                HmTextField(controller: titleCtrl, label: 'Item title'),
                const SizedBox(height: 10),
                HmDropdownField<String>(
                  label: 'Category',
                  value: category,
                  items: const [
                    DropdownMenuItem(value: 'Books', child: Text('Books')),
                    DropdownMenuItem(
                      value: 'Electronics',
                      child: Text('Electronics'),
                    ),
                    DropdownMenuItem(
                      value: 'Furniture',
                      child: Text('Furniture'),
                    ),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (v) {
                    if (v != null) setS(() => category = v);
                  },
                ),
                const SizedBox(height: 10),
                HmTextField(
                  controller: priceCtrl,
                  label: 'Price',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                HmTextField(
                  controller: descCtrl,
                  label: 'Condition & details',
                  maxLines: 2,
                ),
                const SizedBox(height: 10),
                HmOutlinedButton(
                  label: photoBytes == null ? 'Upload Photo' : 'Photo Selected',
                  icon: HmIcon.camera,
                  onPressed: () async {
                    final picked = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 1200,
                      imageQuality: 80,
                    );
                    if (picked != null) {
                      final bytes = await picked.readAsBytes();
                      setS(() {
                        photoBytes = bytes;
                        photoMime = picked.mimeType ?? 'image/jpeg';
                      });
                    }
                  },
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
              child: const Text('Publish'),
            ),
          ],
        ),
      ),
    );
    final price = double.tryParse(priceCtrl.text.trim()) ?? 0;
    if (ok == true && titleCtrl.text.trim().isNotEmpty && price >= 0) {
      await ref
          .read(servicesCommunityRepositoryProvider)
          .createMarketplaceListing(
            organizationId: orgId,
            title: titleCtrl.text,
            description: descCtrl.text,
            category: category,
            price: price,
            photoBytes: photoBytes,
            photoMimeType: photoMime,
          );
      ref.invalidate(marketplaceProvider);
    }
    titleCtrl.dispose();
    descCtrl.dispose();
    priceCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final listingsAsync = ref.watch(marketplaceProvider);

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Marketplace')),
      body: ListView(
        padding: HmSpacing.screenPadding,
        children: [
          HmTextField(
            controller: _searchCtrl,
            hintText: 'Search items...',
            prefixIcon: HmIcon.search,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final cat in [
                'All',
                'Books',
                'Electronics',
                'Furniture',
              ]) ...[
                Expanded(
                  child: HmQuickActionTile(
                    icon: switch (cat) {
                      'Books' => HmIcon.document,
                      'Electronics' => HmIcon.ac,
                      'Furniture' => HmIcon.furniture,
                      _ => HmIcon.marketplace,
                    },
                    label: cat,
                    compact: true,
                    backgroundColor: _selectedCategory == cat
                        ? HmColors.primary
                        : HmColors.primarySoft,
                    iconColor: _selectedCategory == cat
                        ? HmColors.textOnPrimary
                        : HmColors.primary,
                    onTap: () => setState(() => _selectedCategory = cat),
                  ),
                ),
                if (cat != 'Furniture') const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 16),
          listingsAsync.when(
            loading: () => const HmLoadingView(message: 'Loading listings...'),
            error: (e, _) => HmErrorView(
              title: 'Could not load marketplace',
              message: e.toString(),
              onRetry: () => ref.invalidate(marketplaceProvider),
            ),
            data: (items) {
              final q = _searchCtrl.text.trim().toLowerCase();
              final filtered = items.where((item) {
                final catOk =
                    _selectedCategory == 'All' ||
                    item.category == _selectedCategory;
                final qOk =
                    q.isEmpty ||
                    item.title.toLowerCase().contains(q) ||
                    item.description.toLowerCase().contains(q);
                return catOk && qOk;
              }).toList();

              if (filtered.isEmpty) {
                return HmEmptyState(
                  title: 'No items listed yet',
                  message:
                      'List textbooks, electronics, or room gear for verified residents in your campus.',
                  actionLabel: 'List an Item',
                  onAction: _listNewItem,
                );
              }
              return Column(
                children: [
                  for (final item in filtered) ...[
                    HmCard(
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child:
                                item.imageUrl != null &&
                                    item.imageUrl!.isNotEmpty
                                ? HmSmartImage(
                                    source: item.imageUrl!,
                                    width: 74,
                                    height: 74,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    width: 74,
                                    height: 74,
                                    color: HmColors.primarySoft,
                                    alignment: Alignment.center,
                                    child: const HmSvgIcon(
                                      HmIcon.marketplace,
                                      size: 26,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  style: HmTypography.base(
                                    size: 14,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                if (item.description.isNotEmpty)
                                  Text(
                                    item.description,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: HmTypography.base(
                                      size: 12,
                                      color: HmColors.textMuted,
                                    ),
                                  ),
                                const SizedBox(height: 6),
                                Text(
                                  '${item.currencySymbol} ${item.price.toStringAsFixed(0)}',
                                  style: HmTypography.base(
                                    size: 15,
                                    weight: FontWeight.w700,
                                    color: HmColors.primary,
                                    tabular: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: item.isSaved
                                ? 'Remove bookmark'
                                : 'Save listing',
                            onPressed: () async {
                              try {
                                await ref
                                    .read(servicesCommunityRepositoryProvider)
                                    .setMarketplaceBookmark(
                                      item.id,
                                      !item.isSaved,
                                    );
                                ref.invalidate(marketplaceProvider);
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(e.toString())),
                                  );
                                }
                              }
                            },
                            icon: HmSvgIcon(
                              item.isSaved ? HmIcon.heartFilled : HmIcon.heart,
                              size: 20,
                              color: item.isSaved
                                  ? HmColors.primary
                                  : HmColors.textMuted,
                            ),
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
          const SizedBox(height: 14),
          HmPrimaryButton(
            label: 'List an Item',
            icon: HmIcon.plus,
            onPressed: _listNewItem,
          ),
        ],
      ),
    );
  }
}

/// Anchored to Board 05 Screen 3: Lost & Found.
class LostFoundScreen extends ConsumerStatefulWidget {
  const LostFoundScreen({super.key});

  @override
  ConsumerState<LostFoundScreen> createState() => _LostFoundScreenState();
}

class _LostFoundScreenState extends ConsumerState<LostFoundScreen> {
  String _kind = 'lost';

  Future<void> _reportItem() async {
    final orgId = ref
        .read(currentMembershipProvider)
        .valueOrNull
        ?.organizationId;
    if (orgId == null) return;
    final titleCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var kind = _kind;
    Uint8List? photoBytes;
    String? photoMime;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Report Lost or Found Item'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                HmDropdownField<String>(
                  label: 'Report Type',
                  value: kind,
                  items: const [
                    DropdownMenuItem(value: 'lost', child: Text('Lost Item')),
                    DropdownMenuItem(value: 'found', child: Text('Found Item')),
                  ],
                  onChanged: (v) {
                    if (v != null) setS(() => kind = v);
                  },
                ),
                const SizedBox(height: 10),
                HmTextField(controller: titleCtrl, label: 'Item name'),
                const SizedBox(height: 10),
                HmTextField(controller: locCtrl, label: 'Location'),
                const SizedBox(height: 10),
                HmTextField(
                  controller: descCtrl,
                  label: 'Description',
                  maxLines: 2,
                ),
                const SizedBox(height: 10),
                HmOutlinedButton(
                  label: photoBytes == null ? 'Attach Photo' : 'Photo Selected',
                  icon: HmIcon.camera,
                  onPressed: () async {
                    final picked = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 1200,
                      imageQuality: 80,
                    );
                    if (picked != null) {
                      final bytes = await picked.readAsBytes();
                      setS(() {
                        photoBytes = bytes;
                        photoMime = picked.mimeType ?? 'image/jpeg';
                      });
                    }
                  },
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
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await ref
          .read(servicesCommunityRepositoryProvider)
          .reportLostFoundItem(
            organizationId: orgId,
            kind: kind,
            title: titleCtrl.text,
            locationText: locCtrl.text,
            description: descCtrl.text,
            photoBytes: photoBytes,
            photoMimeType: photoMime,
          );
      ref.invalidate(lostFoundProvider);
    }
    titleCtrl.dispose();
    locCtrl.dispose();
    descCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(lostFoundProvider);
    final myUid = ref.watch(authRepositoryProvider).currentUserId;
    final myRole = ref.watch(currentMembershipProvider).valueOrNull?.role;
    final fmt = DateFormat('d MMM, h:mm a');

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Lost & Found')),
      body: ListView(
        padding: HmSpacing.screenPadding,
        children: [
          Row(
            children: [
              Expanded(
                child: HmPrimaryButton(
                  label: 'Lost',
                  backgroundColor: _kind == 'lost'
                      ? HmColors.primary
                      : HmColors.borderStrong,
                  onPressed: () => setState(() => _kind = 'lost'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: HmPrimaryButton(
                  label: 'Found',
                  backgroundColor: _kind == 'found'
                      ? HmColors.primary
                      : HmColors.borderStrong,
                  onPressed: () => setState(() => _kind = 'found'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          itemsAsync.when(
            loading: () => const HmLoadingView(message: 'Loading reports...'),
            error: (e, _) => HmErrorView(
              title: 'Could not load Lost & Found',
              message: e.toString(),
              onRetry: () => ref.invalidate(lostFoundProvider),
            ),
            data: (items) {
              final filtered = items.where((i) => i.kind == _kind).toList();
              if (filtered.isEmpty) {
                return HmEmptyState(
                  title: 'No $_kind items reported',
                  message:
                      'Report misplaced or recovered items so hostel mates can claim them.',
                  actionLabel: 'Report Item',
                  onAction: _reportItem,
                );
              }
              return Column(
                children: [
                  for (final item in filtered) ...[
                    HmCard(
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child:
                                item.imageUrl != null &&
                                    item.imageUrl!.isNotEmpty
                                ? HmSmartImage(
                                    source: item.imageUrl!,
                                    width: 66,
                                    height: 66,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    width: 66,
                                    height: 66,
                                    color: HmColors.primarySoft,
                                    alignment: Alignment.center,
                                    child: const HmSvgIcon(
                                      HmIcon.lostFound,
                                      size: 24,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${item.kind == 'lost' ? 'Lost' : 'Found'}: ${item.title}',
                                  style: HmTypography.base(
                                    size: 14,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${item.locationText} · ${fmt.format(item.createdAt)}',
                                  style: HmTypography.base(
                                    size: 12,
                                    color: HmColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              HmStatusPill(
                                label: item.status == 'resolved'
                                    ? 'Resolved'
                                    : (item.kind == 'found' ? 'Found' : 'Lost'),
                                tone:
                                    item.status == 'resolved' ||
                                        item.kind == 'found'
                                    ? HmPillTone.success
                                    : HmPillTone.error,
                                compact: true,
                              ),
                              if (item.status != 'resolved' &&
                                  (item.reporterId == myUid ||
                                      myRole == UserRole.warden ||
                                      myRole == UserRole.superAdmin)) ...[
                                const SizedBox(height: 6),
                                HmOutlinedButton(
                                  label: 'Mark Resolved',
                                  fullWidth: false,
                                  onPressed: () async {
                                    try {
                                      await ref
                                          .read(
                                            servicesCommunityRepositoryProvider,
                                          )
                                          .resolveLostFoundItem(item.id);
                                      ref.invalidate(lostFoundProvider);
                                    } catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(content: Text(e.toString())),
                                        );
                                      }
                                    }
                                  },
                                ),
                              ],
                            ],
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
          const SizedBox(height: 14),
          HmPrimaryButton(
            label: 'Report ${_kind == 'lost' ? 'Lost' : 'Found'} Item',
            icon: HmIcon.lostFound,
            onPressed: _reportItem,
          ),
        ],
      ),
    );
  }
}

/// Anchored to Board 05 Screen 4 & Board 13: Shared Expenses.
class SharedExpensesScreen extends ConsumerStatefulWidget {
  const SharedExpensesScreen({super.key});

  @override
  ConsumerState<SharedExpensesScreen> createState() =>
      _SharedExpensesScreenState();
}

class _SharedExpensesScreenState extends ConsumerState<SharedExpensesScreen> {
  Future<void> _splitExpenseDialog() async {
    final roomId = ref.read(currentMembershipProvider).valueOrNull?.roomId;
    if (roomId == null || roomId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Room assignment is required before splitting shared expenses.',
          ),
        ),
      );
      return;
    }
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final membersCtrl = TextEditingController(text: '2');
    var category = 'Groceries';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Split Room Expense'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                HmTextField(controller: titleCtrl, label: 'Expense title'),
                const SizedBox(height: 10),
                HmDropdownField<String>(
                  label: 'Category',
                  value: category,
                  items: const [
                    DropdownMenuItem(
                      value: 'Groceries',
                      child: Text('Groceries'),
                    ),
                    DropdownMenuItem(
                      value: 'Utilities',
                      child: Text('Utilities'),
                    ),
                    DropdownMenuItem(
                      value: 'Supplies',
                      child: Text('Supplies'),
                    ),
                    DropdownMenuItem(value: 'Other', child: Text('Other')),
                  ],
                  onChanged: (v) {
                    if (v != null) setS(() => category = v);
                  },
                ),
                const SizedBox(height: 10),
                HmTextField(
                  controller: amountCtrl,
                  label: 'Total amount',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 10),
                HmTextField(
                  controller: membersCtrl,
                  label: 'Members splitting',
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
              child: const Text('Save Split'),
            ),
          ],
        ),
      ),
    );
    final total = double.tryParse(amountCtrl.text.trim()) ?? 0;
    final members = int.tryParse(membersCtrl.text.trim()) ?? 1;
    if (ok == true && titleCtrl.text.trim().isNotEmpty && total > 0) {
      try {
        await ref
            .read(servicesCommunityRepositoryProvider)
            .createSharedExpense(
              roomId: roomId,
              title: titleCtrl.text,
              category: category,
              totalAmount: total,
              memberCount: members < 1 ? 1 : members,
            );
        ref.invalidate(sharedExpensesProvider);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }
    titleCtrl.dispose();
    amountCtrl.dispose();
    membersCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expensesAsync = ref.watch(sharedExpensesProvider);
    final settlementsAsync = ref.watch(settlementsProvider);
    final myUid = ref.watch(authRepositoryProvider).currentUserId;

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Shared Expenses')),
      body: ListView(
        padding: HmSpacing.screenPadding,
        children: [
          const HmHeroBanner(
            title: 'Track, Split,\nSettle Together',
            lineArtAsset: HmAssets.expensesLineArt,
            trailingWidth: 96,
          ),
          const SizedBox(height: 16),
          Text(
            'Current Expenses',
            style: HmTypography.base(size: 16, weight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          expensesAsync.when(
            loading: () => const HmLoadingView(message: 'Loading expenses...'),
            error: (e, _) => HmErrorView(
              title: 'Could not load shared expenses',
              message: e.toString(),
              onRetry: () => ref.invalidate(sharedExpensesProvider),
            ),
            data: (expenses) {
              if (expenses.isEmpty) {
                return HmEmptyState(
                  title: 'No shared expenses yet',
                  message:
                      'Split room groceries, electricity, or shared supplies transparently with roommates.',
                  actionLabel: 'Split Expense',
                  onAction: _splitExpenseDialog,
                );
              }
              return Column(
                children: [
                  for (final e in expenses) ...[
                    HmCard(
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
                            child: const HmSvgIcon(HmIcon.expenses, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.title,
                                  style: HmTypography.base(
                                    size: 14,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${e.memberCount} members · ${e.currencySymbol} ${e.totalAmount.toStringAsFixed(0)}',
                                  style: HmTypography.base(
                                    size: 12,
                                    color: HmColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              HmStatusPill(
                                label: e.isSettled
                                    ? 'Settled'
                                    : '${e.currencySymbol} ${e.perPersonShare.toStringAsFixed(0)} each',
                                tone: e.isSettled
                                    ? HmPillTone.success
                                    : HmPillTone.primarySoft,
                                compact: true,
                              ),
                              if (!e.isSettled &&
                                  (e.createdBy == myUid ||
                                      e.createdBy.isEmpty)) ...[
                                const SizedBox(height: 6),
                                HmOutlinedButton(
                                  label: 'Settle',
                                  fullWidth: false,
                                  onPressed: () async {
                                    try {
                                      await ref
                                          .read(
                                            servicesCommunityRepositoryProvider,
                                          )
                                          .recordSettlement(expenseId: e.id);
                                      ref.invalidate(sharedExpensesProvider);
                                      ref.invalidate(settlementsProvider);
                                    } catch (err) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(err.toString()),
                                          ),
                                        );
                                      }
                                    }
                                  },
                                ),
                              ],
                            ],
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
          const SizedBox(height: 12),
          HmPrimaryButton(
            label: 'Split Expense',
            icon: HmIcon.splitArrows,
            onPressed: _splitExpenseDialog,
          ),
          const SizedBox(height: 18),
          Text(
            'Recent Settlements',
            style: HmTypography.base(size: 16, weight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          settlementsAsync.when(
            loading: () =>
                const HmLoadingView(message: 'Loading settlements...'),
            error: (e, _) => HmErrorView(
              title: 'Could not load settlements',
              message: e.toString(),
            ),
            data: (settlements) {
              if (settlements.isEmpty) {
                return const HmEmptyState(
                  title: 'No settlements recorded',
                  message: 'Recorded offline roommate settlements appear here.',
                );
              }
              return Column(
                children: [
                  for (final s in settlements) ...[
                    HmCard(
                      child: HmListRow(
                        icon: HmIcon.checkCircle,
                        title: s.summaryText,
                        subtitle:
                            '${s.currencySymbol} ${s.amount.toStringAsFixed(0)}',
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

/// Anchored to Board 13: Help & Emergency.
/// Contacts loaded strictly from authorized hostel settings. Hold-to-Alert reflects
/// genuine submission, failure, and acknowledgment states without promising guaranteed response.
class EmergencyHelpScreen extends ConsumerStatefulWidget {
  const EmergencyHelpScreen({super.key});

  @override
  ConsumerState<EmergencyHelpScreen> createState() =>
      _EmergencyHelpScreenState();
}

class _EmergencyHelpScreenState extends ConsumerState<EmergencyHelpScreen> {
  bool _shareRoomLocation = true;
  bool _sending = false;
  EmergencyAlert? _lastAlert;
  String? _error;

  Future<void> _sendAlert() async {
    final membership = ref.read(currentMembershipProvider).valueOrNull;
    final hostelId = membership?.hostelId;
    if (hostelId == null || hostelId.isEmpty) {
      setState(() => _error = 'Hostel assignment required to dispatch alert.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final alert = await ref
          .read(servicesCommunityRepositoryProvider)
          .triggerEmergencyAlert(
            hostelId: hostelId,
            roomLabel: membership?.roomNumber ?? 'Unassigned',
            includeRoomLocation: _shareRoomLocation,
          );
      if (mounted) setState(() => _lastAlert = alert);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _refreshAlertStatus() async {
    final hostelId = ref.read(currentMembershipProvider).valueOrNull?.hostelId;
    if (hostelId == null || _lastAlert == null) return;
    try {
      final alerts = await ref
          .read(servicesCommunityRepositoryProvider)
          .fetchEmergencyAlerts(hostelId, mineOnly: true);
      final match = alerts.where((a) => a.id == _lastAlert!.id).toList();
      if (match.isNotEmpty && mounted) {
        setState(() => _lastAlert = match.first);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final contactsAsync = ref.watch(emergencyContactsProvider);
    final room = ref.watch(currentMembershipProvider).valueOrNull?.roomNumber;

    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: AppBar(title: const Text('Help & Emergency')),
      body: ListView(
        padding: HmSpacing.screenPadding,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: HmColors.errorSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const HmSvgIcon(
                  HmIcon.emergencySiren,
                  size: 22,
                  color: HmColors.error,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Help & Emergency',
                      style: HmTypography.base(
                        size: 20,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Contact authorized hostel staff or submit an in-app alert.',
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
          const SizedBox(height: 16),
          contactsAsync.when(
            loading: () => const HmLoadingView(message: 'Loading contacts...'),
            error: (e, _) => HmErrorView(
              title: 'Could not load emergency contacts',
              message: e.toString(),
              onRetry: () => ref.invalidate(emergencyContactsProvider),
            ),
            data: (contacts) {
              if (contacts.isEmpty) {
                return const HmEmptyState(
                  title: 'No emergency contacts configured',
                  message:
                      'Your institution administrator has not configured emergency numbers for this hostel yet.',
                );
              }
              return Column(
                children: [
                  for (final c in contacts) ...[
                    HmCard(
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: HmColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: const HmSvgIcon(
                              HmIcon.phone,
                              size: 18,
                              color: HmColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${c.roleTitle} (${c.label})',
                                  style: HmTypography.base(
                                    size: 14,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${c.phoneNumber} · ${c.availability}',
                                  style: HmTypography.base(
                                    size: 12,
                                    color: HmColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          HmOutlinedButton(
                            label: 'Call',
                            icon: HmIcon.phone,
                            fullWidth: false,
                            onPressed: c.phoneNumber.trim().isEmpty
                                ? null
                                : () => launchUrl(
                                    Uri.parse('tel:${c.phoneNumber.trim()}'),
                                  ),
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
          const SizedBox(height: 8),
          HmCard(
            child: Row(
              children: [
                const HmSvgIcon(HmIcon.location, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Share Room Location',
                        style: HmTypography.base(
                          size: 14,
                          weight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        room != null
                            ? 'Include room ($room) with hostel authorities during an alert.'
                            : 'Include room identifier with hostel authorities during an alert.',
                        style: HmTypography.base(
                          size: 12,
                          color: HmColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _shareRoomLocation,
                  onChanged: (v) => setState(() => _shareRoomLocation = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_error != null) ...[
            HmErrorView(title: 'Alert submission failed', message: _error!),
            const SizedBox(height: 12),
          ],
          if (_lastAlert != null) ...[
            HmUnavailableBanner(
              title: 'Alert status: ${_lastAlert!.status.toUpperCase()}',
              message: _lastAlert!.status == 'acknowledged'
                  ? 'Acknowledged by staff (${_lastAlert!.acknowledgedBy ?? 'Hostel Desk'}).'
                  : 'Alert recorded on server. Call local emergency services directly if immediate physical danger exists.',
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _refreshAlertStatus,
                child: const Text('Refresh acknowledgment status'),
              ),
            ),
            const SizedBox(height: 8),
          ],
          HmHoldToAlertButton(
            title: 'Hold to Alert',
            subtitle:
                'Press and hold for 3 seconds to submit an in-app alert to your hostel desk. Does not replace emergency phone calls.',
            isSending: _sending,
            onTriggered: _sendAlert,
          ),
        ],
      ),
    );
  }
}
