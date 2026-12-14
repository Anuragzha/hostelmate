import 'package:flutter/material.dart';
import '../icons/app_icon_registry.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import 'hm_brand_header.dart';

class HmNavItem {
  const HmNavItem({
    required this.label,
    required this.icon,
    this.activeIcon,
    this.badgeCount = 0,
  });

  final String label;
  final HmIcon icon;
  final HmIcon? activeIcon;
  final int badgeCount;
}

/// Canonical 4-tab mobile shell anchored to Board 01 / 04 / 07: Home, Services, Inbox, Profile.
class HmMobileRootShell extends StatelessWidget {
  const HmMobileRootShell({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    required this.body,
    this.appBar,
    this.floatingActionButton,
  });

  final List<HmNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HmColors.background,
      appBar: appBar,
      body: SafeArea(
        top: appBar == null,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: body,
          ),
        ),
      ),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: HmColors.surface,
          border: Border(top: BorderSide(color: HmColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _BottomNavTile(
                      item: items[i],
                      isActive: i == currentIndex,
                      onTap: () => onTap(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavTile extends StatelessWidget {
  const _BottomNavTile({
    required this.item,
    required this.isActive,
    required this.onTap,
  });

  final HmNavItem item;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? HmColors.primary : HmColors.textMuted;
    final icon = isActive ? (item.activeIcon ?? item.icon) : item.icon;
    return Semantics(
      button: true,
      selected: isActive,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  HmSvgIcon(icon, size: 22, color: color),
                  if (item.badgeCount > 0)
                    Positioned(
                      right: -4,
                      top: -2,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: HmColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: HmTypography.base(
                  size: 11,
                  weight: isActive ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Persistent desktop sidebar shell anchored to Board 08 (>= 1100px sidebar, < 1100px Drawer).
class HmAdminSidebarShell extends StatelessWidget {
  const HmAdminSidebarShell({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    required this.body,
    required this.roleBadge,
    this.unreadCount = 0,
    this.onNotificationTap,
    this.topTrailing,
  });

  final List<HmNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final Widget body;
  final String roleBadge;
  final int unreadCount;
  final VoidCallback? onNotificationTap;
  final Widget? topTrailing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop =
            constraints.maxWidth >= HmSpacing.desktopSidebarBreakpoint;

        return Scaffold(
          backgroundColor: HmColors.background,
          drawer: isDesktop
              ? null
              : Drawer(
                  backgroundColor: HmColors.surface,
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: HmBrandLogo(),
                        ),
                        const Divider(),
                        const SizedBox(height: 8),
                        Expanded(
                          child: _SidebarNavList(
                            items: items,
                            currentIndex: currentIndex,
                            onSelect: (idx) {
                              Navigator.of(context).pop();
                              onSelect(idx);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          body: SafeArea(
            child: Column(
              children: [
                Builder(
                  builder: (ctx) => HmTopBrandBar(
                    roleBadge: roleBadge,
                    unreadCount: unreadCount,
                    onNotificationTap: onNotificationTap,
                    trailing: topTrailing,
                    leading: isDesktop
                        ? null
                        : IconButton(
                            tooltip: 'Open navigation menu',
                            onPressed: () => Scaffold.of(ctx).openDrawer(),
                            icon: const HmSvgIcon(
                              HmIcon.services,
                              size: 20,
                              color: HmColors.textPrimary,
                            ),
                          ),
                  ),
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isDesktop)
                        Container(
                          width: 224,
                          decoration: const BoxDecoration(
                            color: HmColors.surface,
                            border: Border(
                              right: BorderSide(color: HmColors.border),
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 16,
                          ),
                          child: _SidebarNavList(
                            items: items,
                            currentIndex: currentIndex,
                            onSelect: onSelect,
                          ),
                        ),
                      Expanded(child: body),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SidebarNavList extends StatelessWidget {
  const _SidebarNavList({
    required this.items,
    required this.currentIndex,
    required this.onSelect,
  });

  final List<HmNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 4),
      itemBuilder: (context, index) {
        final item = items[index];
        final active = index == currentIndex;
        return Material(
          color: active ? HmColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: () => onSelect(index),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: HmSpacing.minTouchTarget,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  HmSvgIcon(
                    active ? (item.activeIcon ?? item.icon) : item.icon,
                    size: 20,
                    color: active
                        ? HmColors.textOnPrimary
                        : HmColors.textSecondary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.label,
                      style: HmTypography.base(
                        size: 14,
                        weight: active ? FontWeight.w600 : FontWeight.w500,
                        color: active
                            ? HmColors.textOnPrimary
                            : HmColors.textPrimary,
                      ),
                    ),
                  ),
                  if (item.badgeCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? HmColors.textOnPrimary
                            : HmColors.primarySoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${item.badgeCount}',
                        style: HmTypography.base(
                          size: 11,
                          weight: FontWeight.w700,
                          color: HmColors.primaryDark,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

enum HmTopNavVariant { pillBar, solidTealBar, mintStripBar, inlineHeader }

/// Responsive desktop/tablet staff & web shell matching Boards 09, 10, 11, 12, 13.
class HmStaffTopNavShell extends StatelessWidget {
  const HmStaffTopNavShell({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    required this.body,
    required this.roleBadge,
    this.variant = HmTopNavVariant.pillBar,
    this.unreadCount = 0,
    this.onNotificationTap,
    this.brandSubtitle,
  });

  final List<HmNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final Widget body;
  final String roleBadge;
  final HmTopNavVariant variant;
  final int unreadCount;
  final VoidCallback? onNotificationTap;
  final String? brandSubtitle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 800;

        return Scaffold(
          backgroundColor: HmColors.background,
          drawer: isCompact
              ? Drawer(
                  backgroundColor: HmColors.surface,
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: HmBrandLogo(subtitle: brandSubtitle),
                        ),
                        const Divider(),
                        const SizedBox(height: 8),
                        Expanded(
                          child: _SidebarNavList(
                            items: items,
                            currentIndex: currentIndex,
                            onSelect: (idx) {
                              Navigator.of(context).pop();
                              onSelect(idx);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : null,
          body: SafeArea(
            child: Column(
              children: [
                Builder(builder: (ctx) => _buildHeader(ctx, isCompact)),
                if (!isCompact && variant != HmTopNavVariant.inlineHeader)
                  _buildSubNavBar(),
                Expanded(child: body),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, bool isCompact) {
    final inlineNav = (!isCompact && variant == HmTopNavVariant.inlineHeader)
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                _TopNavButton(
                  item: items[i],
                  active: i == currentIndex,
                  onTap: () => onSelect(i),
                  activeBg: HmColors.primarySoft,
                  activeFg: HmColors.primaryDark,
                  inactiveFg: HmColors.textSecondary,
                ),
                if (i < items.length - 1) const SizedBox(width: 6),
              ],
            ],
          )
        : null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: const BoxDecoration(
        color: HmColors.surface,
        border: Border(bottom: BorderSide(color: HmColors.border)),
      ),
      child: Row(
        children: [
          if (isCompact) ...[
            IconButton(
              tooltip: 'Open navigation menu',
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: const HmSvgIcon(
                HmIcon.services,
                size: 20,
                color: HmColors.textPrimary,
              ),
            ),
            const SizedBox(width: 4),
          ],
          HmBrandLogo(iconSize: 26, fontSize: 18, subtitle: brandSubtitle),
          if (brandSubtitle == null) ...[
            const SizedBox(width: 8),
            Container(width: 1, height: 18, color: HmColors.border),
            const SizedBox(width: 8),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    roleBadge,
                    maxLines: 1,
                    style: HmTypography.base(
                      size: 13,
                      weight: FontWeight.w700,
                      color: HmColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ] else
            const Spacer(),
          const SizedBox(width: 4),
          if (inlineNav != null) ...[inlineNav, const SizedBox(width: 12)],
          if (onNotificationTap != null)
            HmNotificationBellButton(
              unreadCount: unreadCount,
              onPressed: onNotificationTap!,
            ),
        ],
      ),
    );
  }

  Widget _buildSubNavBar() {
    final bg = switch (variant) {
      HmTopNavVariant.solidTealBar => HmColors.primary,
      HmTopNavVariant.mintStripBar => HmColors.primarySoft,
      HmTopNavVariant.pillBar => HmColors.surface,
      HmTopNavVariant.inlineHeader => HmColors.surface,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        border: const Border(bottom: BorderSide(color: HmColors.border)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            _TopNavButton(
              item: items[i],
              active: i == currentIndex,
              onTap: () => onSelect(i),
              activeBg: variant == HmTopNavVariant.solidTealBar
                  ? HmColors.primaryDark
                  : HmColors.primary,
              activeFg: HmColors.textOnPrimary,
              inactiveFg: variant == HmTopNavVariant.solidTealBar
                  ? HmColors.textOnPrimary.withValues(alpha: 0.88)
                  : HmColors.textPrimary,
            ),
            if (i < items.length - 1) const SizedBox(width: 10),
          ],
        ],
      ),
    );
  }
}

class _TopNavButton extends StatelessWidget {
  const _TopNavButton({
    required this.item,
    required this.active,
    required this.onTap,
    required this.activeBg,
    required this.activeFg,
    required this.inactiveFg,
  });

  final HmNavItem item;
  final bool active;
  final VoidCallback onTap;
  final Color activeBg;
  final Color activeFg;
  final Color inactiveFg;

  @override
  Widget build(BuildContext context) {
    final fg = active ? activeFg : inactiveFg;
    return Material(
      color: active ? activeBg : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              HmSvgIcon(
                active ? (item.activeIcon ?? item.icon) : item.icon,
                size: 18,
                color: fg,
              ),
              const SizedBox(width: 8),
              Text(
                item.label,
                style: HmTypography.base(
                  size: 13,
                  weight: active ? FontWeight.w600 : FontWeight.w500,
                  color: fg,
                ),
              ),
              if (item.badgeCount > 0) ...[
                const SizedBox(width: 6),
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: HmColors.primary,
                    shape: BoxShape.circle,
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
