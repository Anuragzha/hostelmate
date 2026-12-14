import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import 'package:intl/intl.dart';
import '../../core/models/services_community_models.dart';
import '../../core/providers/app_providers.dart';

/// Anchored to Board 04 Screen 3: Persistent in-app Inbox with Realtime updates.
class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key});

  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> {
  String _filter = 'all'; // 'all' | 'notice' | 'update'
  StreamSubscription<NotificationItem>? _sub;
  bool _realtimeOffline = false;
  String _pushStatus = 'granted';

  @override
  void initState() {
    super.initState();
    _attachRealtime();
    _checkPushStatus();
  }

  Future<void> _checkPushStatus() async {
    final status = await ref
        .read(pushNotificationServiceProvider)
        .getPermissionStatus();
    if (mounted) {
      setState(() => _pushStatus = status);
    }
  }

  Future<void> _enablePush() async {
    final uid = ref.read(authRepositoryProvider).currentUserId;
    if (uid == null) return;
    final status = await ref
        .read(pushNotificationServiceProvider)
        .requestAndRegisterToken(uid: uid, config: ref.read(appConfigProvider));
    if (mounted) {
      setState(() => _pushStatus = status);
    }
  }

  void _attachRealtime() {
    try {
      final stream = ref
          .read(servicesCommunityRepositoryProvider)
          .subscribeNotifications();
      _sub = stream.listen(
        (_) {
          if (mounted) {
            setState(() => _realtimeOffline = false);
            ref.invalidate(notificationsProvider);
          }
        },
        onError: (_) {
          if (mounted) setState(() => _realtimeOffline = true);
        },
      );
    } catch (_) {
      _realtimeOffline = true;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inboxAsync = ref.watch(notificationsProvider);
    final dateFmt = DateFormat('d MMM');

    return RefreshIndicator(
      color: HmColors.primary,
      onRefresh: () async => ref.invalidate(notificationsProvider),
      child: ListView(
        padding: HmSpacing.screenPadding,
        children: [
          Text(
            'Inbox',
            style: HmTypography.base(
              size: 24,
              weight: FontWeight.w700,
              color: HmColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'In-app notices and service updates while connected.',
            style: HmTypography.base(size: 13, color: HmColors.textMuted),
          ),
          if (_pushStatus == 'default' || _pushStatus == 'denied') ...[
            const SizedBox(height: 12),
            HmCard(
              color: HmColors.primarySoft,
              borderColor: HmColors.primarySoftBorder,
              child: Row(
                children: [
                  const HmSvgIcon(HmIcon.bell, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _pushStatus == 'denied'
                          ? 'Push notifications are blocked in browser/device settings. Enable them to receive instant alerts.'
                          : 'Enable push notifications for instant leave, repair, and emergency alerts.',
                      style: HmTypography.base(
                        size: 12,
                        color: HmColors.textSecondary,
                      ),
                    ),
                  ),
                  if (_pushStatus == 'default') ...[
                    const SizedBox(width: 8),
                    HmPrimaryButton(
                      label: 'Enable',
                      fullWidth: false,
                      onPressed: _enablePush,
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (_realtimeOffline) ...[
            const SizedBox(height: 12),
            const HmUnavailableBanner(
              title: 'Live updates paused',
              message:
                  'Pull down to refresh missed messages. Background delivery is not guaranteed offline.',
              isOffline: true,
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _FilterChip(
                label: 'All',
                active: _filter == 'all',
                onTap: () => setState(() => _filter = 'all'),
              ),
              _FilterChip(
                label: 'Notices',
                icon: HmIcon.notice,
                active: _filter == 'notice',
                onTap: () => setState(() => _filter = 'notice'),
              ),
              _FilterChip(
                label: 'Updates',
                icon: HmIcon.infoCircle,
                active: _filter == 'update',
                onTap: () => setState(() => _filter = 'update'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          inboxAsync.when(
            loading: () => const HmLoadingView(message: 'Loading inbox...'),
            error: (e, _) => HmErrorView(
              title: 'Could not load inbox',
              message: e.toString(),
              onRetry: () => ref.invalidate(notificationsProvider),
            ),
            data: (items) {
              final filtered = items.where((item) {
                if (_filter == 'all') return true;
                return item.kind == _filter;
              }).toList();

              if (filtered.isEmpty) {
                return const HmEmptyState(
                  title: 'No messages yet',
                  message:
                      'Hostel notices, repair updates, and leave decisions will appear here.',
                  illustrationAsset: HmAssets.emptyInbox,
                );
              }

              return Column(
                children: [
                  for (final item in filtered) ...[
                    HmCard(
                      onTap: () async {
                        if (!item.isRead) {
                          await ref
                              .read(servicesCommunityRepositoryProvider)
                              .markNotificationRead(item.id);
                          ref.invalidate(notificationsProvider);
                        }
                        if (!context.mounted) return;
                        await showDialog<void>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text(item.title),
                            content: Text(item.body),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(ctx).pop(),
                                child: const Text('Close'),
                              ),
                            ],
                          ),
                        );
                      },
                      borderColor: item.isRead
                          ? HmColors.border
                          : HmColors.primarySoftBorder,
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: HmColors.primarySoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: HmSvgIcon(
                              item.kind == 'notice'
                                  ? HmIcon.notice
                                  : HmIcon.infoCircle,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: HmTypography.base(
                                          size: 14,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      dateFmt.format(item.createdAt),
                                      style: HmTypography.base(
                                        size: 11,
                                        color: HmColors.textMuted,
                                      ),
                                    ),
                                    if (!item.isRead) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: HmColors.primary,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  item.body,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: HmTypography.base(
                                    size: 12,
                                    color: HmColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          const HmSvgIcon(
                            HmIcon.chevronRight,
                            size: 18,
                            color: HmColors.textMuted,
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final HmIcon? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? HmColors.primary : HmColors.primarySoft,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                HmSvgIcon(
                  icon!,
                  size: 16,
                  color: active ? HmColors.textOnPrimary : HmColors.primary,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: HmTypography.base(
                  size: 13,
                  weight: FontWeight.w600,
                  color: active ? HmColors.textOnPrimary : HmColors.primaryDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
