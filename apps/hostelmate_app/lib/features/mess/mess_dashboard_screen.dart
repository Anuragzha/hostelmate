import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/models/mess_models.dart';
import '../../core/models/organization_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/image_compression_service.dart';

final messStockProvider = FutureProvider<List<StockItem>>((ref) async {
  final hostelId = ref.watch(currentMembershipProvider).valueOrNull?.hostelId;
  if (hostelId == null || hostelId.isEmpty) return const [];
  return ref.watch(messRepositoryProvider).fetchStockItems(hostelId);
});

final messWasteProvider = FutureProvider<List<WasteLog>>((ref) async {
  final hostelId = ref.watch(currentMembershipProvider).valueOrNull?.hostelId;
  if (hostelId == null || hostelId.isEmpty) return const [];
  return ref.watch(messRepositoryProvider).fetchWasteLogs(hostelId);
});

final messForecastProvider =
    FutureProvider.family<MealForecastResult, MealType>((ref, meal) async {
      final hostelId = ref
          .watch(currentMembershipProvider)
          .valueOrNull
          ?.hostelId;
      if (hostelId == null || hostelId.isEmpty) {
        return MealForecastResult.insufficientHistory();
      }
      return ref
          .watch(messRepositoryProvider)
          .fetchForecast(hostelId: hostelId, mealType: meal);
    });

final messTodaySchedulesProvider = FutureProvider<List<MealSchedule>>((
  ref,
) async {
  final hostelId = ref.watch(currentMembershipProvider).valueOrNull?.hostelId;
  if (hostelId == null || hostelId.isEmpty) return const [];
  return ref
      .watch(messRepositoryProvider)
      .fetchMealSchedules(hostelId: hostelId, date: DateTime.now());
});

final messSchedulesForDateProvider =
    FutureProvider.family<List<MealSchedule>, String>((ref, dateKey) async {
      final hostelId = ref
          .watch(currentMembershipProvider)
          .valueOrNull
          ?.hostelId;
      if (hostelId == null || hostelId.isEmpty) return const [];
      final parsed = DateTime.tryParse(dateKey) ?? DateTime.now();
      return ref
          .watch(messRepositoryProvider)
          .fetchMealSchedules(hostelId: hostelId, date: parsed);
    });

/// Anchored to Boards 06 & 11: Mess Manager Dashboard (Overview, Menu, Stock, Profile).
class MessDashboardScreen extends ConsumerStatefulWidget {
  const MessDashboardScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  ConsumerState<MessDashboardScreen> createState() =>
      _MessDashboardScreenState();
}

class _MessDashboardScreenState extends ConsumerState<MessDashboardScreen> {
  static const List<String> _startTimeOptions = [
    '6:30 AM',
    '7:00 AM',
    '7:30 AM',
    '8:00 AM',
    '12:00 PM',
    '12:30 PM',
    '1:00 PM',
    '4:30 PM',
    '7:00 PM',
    '7:30 PM',
    '8:00 PM',
  ];

  static const List<String> _endTimeOptions = [
    '9:00 AM',
    '9:30 AM',
    '10:00 AM',
    '2:00 PM',
    '2:30 PM',
    '3:00 PM',
    '6:00 PM',
    '9:00 PM',
    '9:30 PM',
    '10:00 PM',
  ];

  final _compressor = const ImageCompressionService();

  late int _tabIndex;
  MealType _selectedMeal = MealType.dinner;
  DateTime _menuDate = DateTime.now();
  final List<TextEditingController> _menuItemCtrls = [
    TextEditingController(),
    TextEditingController(),
  ];
  final List<String?> _itemPhotoOverrides = [null, null];
  String? _mealPhotoOverride;
  TimeOfDay _bookingCutoffTime = const TimeOfDay(hour: 17, minute: 30);
  String _startTime = '7:30 PM';
  String _endTime = '9:30 PM';
  String? _hydratedScheduleKey;
  bool _dirtyMenuForm = false;
  bool _savingMenu = false;

  final _stockSearchCtrl = TextEditingController();
  String _stockFilter = 'All';
  bool _uploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 3);
    _applyDefaultWindowForMeal(_selectedMeal);
  }

  @override
  void dispose() {
    for (final c in _menuItemCtrls) {
      c.dispose();
    }
    _stockSearchCtrl.dispose();
    super.dispose();
  }

  String _dateKey(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  void _applyDefaultWindowForMeal(MealType meal) {
    switch (meal) {
      case MealType.breakfast:
        _startTime = '7:30 AM';
        _endTime = '9:30 AM';
        _bookingCutoffTime = const TimeOfDay(hour: 6, minute: 30);
      case MealType.lunch:
        _startTime = '12:30 PM';
        _endTime = '2:30 PM';
        _bookingCutoffTime = const TimeOfDay(hour: 10, minute: 30);
      case MealType.dinner:
        _startTime = '7:30 PM';
        _endTime = '9:30 PM';
        _bookingCutoffTime = const TimeOfDay(hour: 17, minute: 30);
    }
  }

  void _syncMenuFormIfNeeded(List<MealSchedule> schedules) {
    final key = '${_dateKey(_menuDate)}_${_selectedMeal.dbValue}';
    if (_hydratedScheduleKey == key || _dirtyMenuForm) return;

    MealSchedule? match;
    for (final s in schedules) {
      if (s.mealType == _selectedMeal) {
        match = s;
        break;
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_hydratedScheduleKey == key || _dirtyMenuForm) return;
      setState(() {
        _hydratedScheduleKey = key;
        for (final c in _menuItemCtrls) {
          c.dispose();
        }
        _menuItemCtrls.clear();
        _itemPhotoOverrides.clear();

        if (match != null && match.items.isNotEmpty) {
          for (final item in match.items) {
            _menuItemCtrls.add(TextEditingController(text: item));
            _itemPhotoOverrides.add(match.customPhotoForItem(item));
          }
          _startTime = match.startTime.isNotEmpty
              ? match.startTime
              : _startTime;
          _endTime = match.endTime.isNotEmpty ? match.endTime : _endTime;
          _mealPhotoOverride = match.imageUrl;
          _bookingCutoffTime = TimeOfDay.fromDateTime(match.bookingCutoffAt);
        } else {
          _menuItemCtrls.addAll([
            TextEditingController(),
            TextEditingController(),
          ]);
          _itemPhotoOverrides.addAll([null, null]);
          _mealPhotoOverride = null;
          _applyDefaultWindowForMeal(_selectedMeal);
        }
      });
    });
  }

  void _onChangeMenuMealOrDate({MealType? meal, DateTime? date}) {
    setState(() {
      if (meal != null) _selectedMeal = meal;
      if (date != null) _menuDate = date;
      _hydratedScheduleKey = null;
      _dirtyMenuForm = false;
    });
  }

  String _effectiveMealPhotoSource() {
    final custom = _mealPhotoOverride?.trim() ?? '';
    if (custom.isNotEmpty) return custom;
    return HmCatalogAssets.mealPhotoForType(_selectedMeal.dbValue);
  }

  String _dishPhotoSourceAt(int index) {
    if (index >= 0 && index < _itemPhotoOverrides.length) {
      final override = _itemPhotoOverrides[index]?.trim() ?? '';
      if (override.isNotEmpty) return override;
    }
    final name = index >= 0 && index < _menuItemCtrls.length
        ? _menuItemCtrls[index].text.trim()
        : '';
    if (name.isEmpty) {
      return HmCatalogAssets.mealPhotoForType(_selectedMeal.dbValue);
    }
    return HmCatalogAssets.dishPhotoForName(name);
  }

  Map<String, String> _buildItemPhotosForSave() {
    final map = <String, String>{};
    for (var i = 0; i < _menuItemCtrls.length; i++) {
      final name = _menuItemCtrls[i].text.trim();
      if (name.isEmpty) continue;
      final override = i < _itemPhotoOverrides.length
          ? _itemPhotoOverrides[i]?.trim()
          : null;
      if (override != null && override.isNotEmpty) {
        map[name] = override;
      } else {
        final matchedPath = HmCatalogAssets.dishPhotoForName(name);
        final matchedItem = HmCatalogAssets.all.where(
          (e) => e.assetPath == matchedPath,
        );
        if (matchedItem.isNotEmpty) {
          map[name] = HmCatalogAssets.catalogUri(matchedItem.first.key);
        }
      }
    }
    return map;
  }

  String _mealPhotoForSave() {
    final custom = _mealPhotoOverride?.trim() ?? '';
    if (custom.isNotEmpty) return custom;
    final defaultPath = HmCatalogAssets.mealPhotoForType(_selectedMeal.dbValue);
    final match = HmCatalogAssets.all.where((e) => e.assetPath == defaultPath);
    if (match.isNotEmpty) {
      return HmCatalogAssets.catalogUri(match.first.key);
    }
    return HmCatalogAssets.catalogUri(HmCatalogAssets.keyDinnerDalRoti);
  }

  DateTime _effectiveBookingCutoffDateTime() {
    return DateTime(
      _menuDate.year,
      _menuDate.month,
      _menuDate.day,
      _bookingCutoffTime.hour,
      _bookingCutoffTime.minute,
    );
  }

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(unreadNotificationsCountProvider);
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final membership = ref.watch(currentMembershipProvider).valueOrNull;

    return HmStaffTopNavShell(
      roleBadge: 'MESS MANAGER',
      variant: HmTopNavVariant.inlineHeader,
      unreadCount: unread,
      onNotificationTap: () => context.push('/inbox'),
      currentIndex: _tabIndex,
      onSelect: (idx) => setState(() => _tabIndex = idx),
      items: const [
        HmNavItem(
          label: 'Overview',
          icon: HmIcon.home,
          activeIcon: HmIcon.homeActive,
        ),
        HmNavItem(label: 'Menu', icon: HmIcon.mess),
        HmNavItem(label: 'Stock', icon: HmIcon.stock),
        HmNavItem(
          label: 'Profile',
          icon: HmIcon.profile,
          activeIcon: HmIcon.profileActive,
        ),
      ],
      body: switch (_tabIndex) {
        0 => _buildOverview(profile, membership),
        1 => _buildEditMenu(membership),
        2 => _buildInventory(membership),
        _ => _buildProfile(profile, membership),
      },
    );
  }

  Widget _buildOverview(Profile? profile, Membership? membership) {
    final schedulesAsync = ref.watch(messTodaySchedulesProvider);
    final forecastAsync = ref.watch(messForecastProvider(_selectedMeal));
    final wasteAsync = ref.watch(messWasteProvider);
    final fmt = DateFormat('MMM d');
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    final bookingsCount = (schedulesAsync.valueOrNull ?? const <MealSchedule>[])
        .where((s) => s.mealType == _selectedMeal)
        .fold<int>(0, (sum, s) => sum + s.confirmedBookingsCount);

    void openCheckIn() {
      final scheds = schedulesAsync.valueOrNull ?? const <MealSchedule>[];
      final match = scheds.where((s) => s.mealType == _selectedMeal).toList();
      if (match.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Publish today\'s menu schedule for this meal first.',
            ),
          ),
        );
        return;
      }
      _recordCheckInDialog(match.first.id);
    }

    if (isMobile) {
      final forecast = forecastAsync.valueOrNull;
      return ListView(
        padding: HmSpacing.screenPadding,
        children: [
          Row(
            children: [
              HmAvatar(
                fullName: profile?.fullName ?? 'Mess Manager',
                imageUrl: profile?.avatarUrl,
                size: 46,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mess Manager',
                      style: HmTypography.base(
                        size: 12,
                        color: HmColors.textMuted,
                        weight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      profile?.fullName ?? 'Mess Manager',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: HmTypography.base(
                        size: 17,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      membership?.locationSubtitle ?? 'Dining Hall',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: HmColors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: const HmSvgIcon(
                        HmIcon.kitchenHat,
                        size: 20,
                        color: HmColors.textOnPrimary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kitchen Overview',
                            style: HmTypography.base(
                              size: 18,
                              weight: FontWeight.w700,
                              color: HmColors.textOnPrimary,
                            ),
                          ),
                          Text(
                            '${_selectedMeal.label} · ${DateFormat('EEE, d MMM').format(DateTime.now())}',
                            style: HmTypography.base(
                              size: 12,
                              color: HmColors.primarySoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: HmColors.surface,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<MealType>(
                          value: _selectedMeal,
                          isDense: true,
                          dropdownColor: HmColors.surface,
                          style: HmTypography.base(
                            size: 12,
                            weight: FontWeight.w600,
                            color: HmColors.textPrimary,
                          ),
                          icon: const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: HmSvgIcon(
                              HmIcon.chevronDown,
                              size: 14,
                              color: HmColors.textPrimary,
                            ),
                          ),
                          items: [
                            for (final m in MealType.values)
                              DropdownMenuItem(
                                value: m,
                                child: Text(
                                  m.label,
                                  style: HmTypography.base(
                                    size: 12,
                                    weight: FontWeight.w600,
                                    color: HmColors.textPrimary,
                                  ),
                                ),
                              ),
                          ],
                          onChanged: (m) {
                            if (m != null) setState(() => _selectedMeal = m);
                          },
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
                child: HmQuickActionTile(
                  icon: HmIcon.mess,
                  label: 'Menu',
                  onTap: () => setState(() => _tabIndex = 1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: HmQuickActionTile(
                  icon: HmIcon.stock,
                  label: 'Stock',
                  onTap: () => setState(() => _tabIndex = 2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: HmQuickActionTile(
                  icon: HmIcon.waste,
                  label: 'Waste',
                  onTap: () {
                    final hid = membership?.hostelId;
                    if (hid != null) {
                      _recordWasteDialog(hid);
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '${_selectedMeal.label} Forecast',
            style: HmTypography.base(size: 16, weight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          HmCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      const HmSvgIcon(HmIcon.users, size: 22),
                      const SizedBox(height: 6),
                      Text(
                        (forecast != null && forecast.isReady)
                            ? '${forecast.predictedDiners}'
                            : 'Insufficient history',
                        textAlign: TextAlign.center,
                        style: HmTypography.base(
                          size: (forecast != null && forecast.isReady)
                              ? 22
                              : 14,
                          weight: FontWeight.w700,
                          tabular: true,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Forecast diners',
                        style: HmTypography.base(
                          size: 12,
                          color: HmColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 56, color: HmColors.border),
                Expanded(
                  child: Column(
                    children: [
                      const HmSvgIcon(HmIcon.calendar, size: 22),
                      const SizedBox(height: 6),
                      Text(
                        '$bookingsCount',
                        style: HmTypography.base(
                          size: 22,
                          weight: FontWeight.w700,
                          tabular: true,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Bookings',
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
          ),
          const SizedBox(height: 12),
          HmCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              children: [
                HmListRow(
                  icon: HmIcon.waste,
                  title: 'Record Waste',
                  subtitle:
                      'Log leftover food for ${_selectedMeal.label.toLowerCase()}',
                  onTap: membership?.hostelId == null
                      ? null
                      : () => _recordWasteDialog(membership!.hostelId!),
                ),
                const Divider(),
                HmListRow(
                  icon: HmIcon.checkCircle,
                  title: 'Record Diner Check-In',
                  subtitle:
                      'Check in resident for ${_selectedMeal.label.toLowerCase()}',
                  onTap: openCheckIn,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _buildWeeklyDemandCard(forecastAsync),
          const SizedBox(height: 14),
          _buildWasteLogCard(wasteAsync, fmt),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kitchen Dashboard',
                    style: HmTypography.base(size: 24, weight: FontWeight.w700),
                  ),
                  Text(
                    'Real-time mess operations, confirmed bookings, forecast, and waste tracking',
                    style: HmTypography.base(
                      size: 13,
                      color: HmColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 210,
              child: HmDropdownField<MealType>(
                value: _selectedMeal,
                items: [
                  for (final m in MealType.values)
                    DropdownMenuItem(value: m, child: Text(m.label)),
                ],
                onChanged: (m) {
                  if (m != null) setState(() => _selectedMeal = m);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, c) {
            final forecast = forecastAsync.valueOrNull;
            final cols = c.maxWidth >= 780 ? 3 : 1;
            final cards = [
              HmStatCard(
                icon: HmIcon.mess,
                label: '${_selectedMeal.label} ML Forecast',
                value: (forecast != null && forecast.isReady)
                    ? '${forecast.predictedDiners} plates'
                    : 'Insufficient history',
                subtitle:
                    forecast?.message ??
                    'Forecast activates once historical check-ins support baseline evaluation.',
                backgroundColor: HmColors.primarySoft,
              ),
              HmStatCard(
                icon: HmIcon.users,
                label: 'Confirmed Bookings',
                value: '$bookingsCount plates',
                subtitle: 'Live resident meal bookings',
              ),
              HmCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Record Waste',
                      style: HmTypography.base(
                        size: 13,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    HmOutlinedButton(
                      label: '+ Record Waste',
                      icon: HmIcon.waste,
                      onPressed: membership?.hostelId == null
                          ? null
                          : () => _recordWasteDialog(membership!.hostelId!),
                    ),
                    const SizedBox(height: 8),
                    HmOutlinedButton(
                      label: 'Record Diner Check-In',
                      icon: HmIcon.checkCircle,
                      onPressed: openCheckIn,
                    ),
                  ],
                ),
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
        LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 820;
            final forecastCard = _buildWeeklyDemandCard(forecastAsync);
            final wasteCard = _buildWasteLogCard(wasteAsync, fmt);

            if (!wide) {
              return Column(
                children: [forecastCard, const SizedBox(height: 12), wasteCard],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: forecastCard),
                const SizedBox(width: 14),
                Expanded(flex: 2, child: wasteCard),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildWeeklyDemandCard(AsyncValue<MealForecastResult> forecastAsync) {
    return HmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weekly Demand (${_selectedMeal.label})',
            style: HmTypography.base(size: 16, weight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          forecastAsync.when(
            loading: () =>
                const HmLoadingView(message: 'Evaluating forecast...'),
            error: (e, _) => HmUnavailableBanner(
              title: 'Forecast service unavailable',
              message: e.toString(),
            ),
            data: (res) {
              if (!res.isReady || res.weeklySeries.isEmpty) {
                return HmEmptyState(
                  title: 'Insufficient historical demand data',
                  message: res.message.isNotEmpty
                      ? res.message
                      : 'No chart is fabricated until historical meal check-ins are collected and validated against baseline.',
                );
              }
              return SizedBox(
                height: 200,
                child: _RealDemandLineChart(series: res.weeklySeries),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWasteLogCard(
    AsyncValue<List<WasteLog>> wasteAsync,
    DateFormat fmt,
  ) {
    return HmCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const HmSvgIcon(HmIcon.waste, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Waste Log (Recent)',
                  style: HmTypography.base(size: 16, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          wasteAsync.when(
            loading: () => const HmLoadingView(),
            error: (e, _) => HmErrorView(
              title: 'Could not load waste log',
              message: e.toString(),
            ),
            data: (logs) {
              if (logs.isEmpty) {
                return const HmEmptyState(
                  title: 'No waste logs recorded',
                  message: 'Log leftover food quantities after meal service.',
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final l in logs.take(5)) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${fmt.format(l.serviceDate)}, ${l.mealType.label}',
                            style: HmTypography.base(size: 13),
                          ),
                        ),
                        Text(
                          '${l.platesWasted} plates (${l.weightKg.toStringAsFixed(1)} kg)',
                          style: HmTypography.base(
                            size: 13,
                            weight: FontWeight.w700,
                            tabular: true,
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                  ],
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _showWasteHistoryDialog(logs),
                      icon: const HmSvgIcon(HmIcon.arrowRight, size: 16),
                      label: Text(
                        'View waste history',
                        style: HmTypography.base(
                          size: 13,
                          weight: FontWeight.w600,
                          color: HmColors.primary,
                        ),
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
  }

  Future<void> _showWasteHistoryDialog(List<WasteLog> logs) async {
    final fmt = DateFormat('EEE, d MMM yyyy');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Waste Log History'),
        content: SizedBox(
          width: 460,
          height: 360,
          child: ListView.separated(
            itemCount: logs.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (_, idx) {
              final l = logs[idx];
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${fmt.format(l.serviceDate)} · ${l.mealType.label}',
                  style: HmTypography.base(size: 14, weight: FontWeight.w600),
                ),
                subtitle: (l.notes != null && l.notes!.isNotEmpty)
                    ? Text(
                        l.notes!,
                        style: HmTypography.base(
                          size: 12,
                          color: HmColors.textSecondary,
                        ),
                      )
                    : null,
                trailing: Text(
                  '${l.platesWasted} plates\n${l.weightKg.toStringAsFixed(1)} kg',
                  textAlign: TextAlign.right,
                  style: HmTypography.base(
                    size: 13,
                    weight: FontWeight.w700,
                    tabular: true,
                  ),
                ),
              );
            },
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

  Widget _buildEditMenu(Membership? membership) {
    final dateKey = _dateKey(_menuDate);
    final schedulesAsync = ref.watch(messSchedulesForDateProvider(dateKey));
    final schedules = schedulesAsync.valueOrNull;
    if (schedules != null) {
      _syncMenuFormIfNeeded(schedules);
    }

    final previewEntries = <(String, String)>[
      for (var i = 0; i < _menuItemCtrls.length; i++)
        if (_menuItemCtrls[i].text.trim().isNotEmpty)
          (_menuItemCtrls[i].text.trim(), _dishPhotoSourceAt(i)),
    ];

    final startOptions = [
      ..._startTimeOptions,
      if (!_startTimeOptions.contains(_startTime)) _startTime,
    ];
    final endOptions = [
      ..._endTimeOptions,
      if (!_endTimeOptions.contains(_endTime)) _endTime,
    ];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Edit Menu',
          style: HmTypography.base(size: 24, weight: FontWeight.w700),
        ),
        Text(
          'Create or update the mess menu, dish photos, and booking cutoff',
          style: HmTypography.base(size: 13, color: HmColors.textSecondary),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 820;
            final form = HmCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: HmDropdownField<MealType>(
                          key: ValueKey('menu_meal_${_selectedMeal.dbValue}'),
                          label: 'Meal *',
                          value: _selectedMeal,
                          items: [
                            for (final m in MealType.values)
                              DropdownMenuItem(value: m, child: Text(m.label)),
                          ],
                          onChanged: (m) {
                            if (m != null) _onChangeMenuMealOrDate(meal: m);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Service Date *',
                              style: HmTypography.base(
                                size: 13,
                                weight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            HmCard(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                              onTap: () async {
                                final d = await showDatePicker(
                                  context: context,
                                  initialDate: _menuDate,
                                  firstDate: DateTime.now().subtract(
                                    const Duration(days: 1),
                                  ),
                                  lastDate: DateTime.now().add(
                                    const Duration(days: 30),
                                  ),
                                );
                                if (d != null) {
                                  _onChangeMenuMealOrDate(date: d);
                                }
                              },
                              child: Row(
                                children: [
                                  const HmSvgIcon(HmIcon.calendar, size: 17),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      DateFormat(
                                        'EEE, d MMM',
                                      ).format(_menuDate),
                                      style: HmTypography.base(
                                        size: 13,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Meal Photo',
                    style: HmTypography.base(size: 13, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: HmColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: HmColors.border),
                    ),
                    child: Row(
                      children: [
                        HmCatalogImage(
                          source: _effectiveMealPhotoSource(),
                          fallbackAsset: HmCatalogAssets.mealPhotoForType(
                            _selectedMeal.dbValue,
                          ),
                          width: 72,
                          height: 54,
                          fit: BoxFit.cover,
                          borderRadius: 8,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              HmOutlinedButton(
                                label: 'Preset Photo',
                                fullWidth: false,
                                onPressed: () async {
                                  final picked = await _pickCatalogFoodDialog(
                                    title: 'Select Meal Photo',
                                  );
                                  if (picked != null) {
                                    setState(() {
                                      _mealPhotoOverride = picked;
                                      _dirtyMenuForm = true;
                                    });
                                  }
                                },
                              ),
                              HmOutlinedButton(
                                label: 'Upload Photo',
                                icon: HmIcon.camera,
                                fullWidth: false,
                                onPressed: () async {
                                  final uri = await _pickAndCompressFoodPhoto();
                                  if (uri != null) {
                                    setState(() {
                                      _mealPhotoOverride = uri;
                                      _dirtyMenuForm = true;
                                    });
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Menu Items *',
                    style: HmTypography.base(size: 13, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < _menuItemCtrls.length; i++) ...[
                    Row(
                      children: [
                        InkWell(
                          onTap: () => _openDishEditDialog(i),
                          borderRadius: BorderRadius.circular(8),
                          child: HmCatalogImage(
                            source: _dishPhotoSourceAt(i),
                            fallbackAsset: HmCatalogAssets.mealPhotoForType(
                              _selectedMeal.dbValue,
                            ),
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                            borderRadius: 8,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: HmTextField(
                            controller: _menuItemCtrls[i],
                            hintText: 'Enter dish name',
                            onChanged: (_) =>
                                setState(() => _dirtyMenuForm = true),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: 'Edit dish & photo',
                          onPressed: () => _openDishEditDialog(i),
                          icon: const HmSvgIcon(
                            HmIcon.edit,
                            size: 18,
                            color: HmColors.primary,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove item',
                          onPressed: _menuItemCtrls.length <= 1
                              ? null
                              : () => setState(() {
                                  _menuItemCtrls.removeAt(i).dispose();
                                  if (i < _itemPhotoOverrides.length) {
                                    _itemPhotoOverrides.removeAt(i);
                                  }
                                  _dirtyMenuForm = true;
                                }),
                          icon: const HmSvgIcon(
                            HmIcon.trash,
                            size: 18,
                            color: HmColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  Align(
                    alignment: Alignment.centerLeft,
                    child: HmOutlinedButton(
                      label: '+ Add item',
                      fullWidth: false,
                      onPressed: () => setState(() {
                        _menuItemCtrls.add(TextEditingController());
                        _itemPhotoOverrides.add(null);
                        _dirtyMenuForm = true;
                      }),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: HmDropdownField<String>(
                          key: ValueKey('start_$_startTime'),
                          label: 'Start Time *',
                          value: _startTime,
                          items: [
                            for (final t in startOptions)
                              DropdownMenuItem(value: t, child: Text(t)),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setState(() {
                                _startTime = v;
                                _dirtyMenuForm = true;
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: HmDropdownField<String>(
                          key: ValueKey('end_$_endTime'),
                          label: 'End Time *',
                          value: _endTime,
                          items: [
                            for (final t in endOptions)
                              DropdownMenuItem(value: t, child: Text(t)),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              setState(() {
                                _endTime = v;
                                _dirtyMenuForm = true;
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  HmCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _bookingCutoffTime,
                      );
                      if (picked != null) {
                        setState(() {
                          _bookingCutoffTime = picked;
                          _dirtyMenuForm = true;
                        });
                      }
                    },
                    child: Row(
                      children: [
                        const HmSvgIcon(HmIcon.clock, size: 17),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Booking Cutoff: ${_bookingCutoffTime.format(context)} on ${DateFormat('d MMM').format(_menuDate)}',
                            style: HmTypography.base(
                              size: 13,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const HmSvgIcon(
                          HmIcon.edit,
                          size: 15,
                          color: HmColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  HmPrimaryButton(
                    label: 'Publish Menu',
                    icon: HmIcon.send,
                    isLoading: _savingMenu,
                    onPressed:
                        membership?.hostelId == null ||
                            previewEntries.isEmpty ||
                            _savingMenu
                        ? null
                        : () => _publishMenu(
                            membership!.hostelId!,
                            previewEntries.map((e) => e.$1).toList(),
                          ),
                  ),
                ],
              ),
            );

            final preview = HmCard(
              color: HmColors.primarySoft.withValues(alpha: 0.45),
              borderColor: HmColors.primarySoftBorder,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const HmSvgIcon(HmIcon.mess, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Menu Preview',
                          style: HmTypography.base(
                            size: 15,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        DateFormat('EEE, d MMM').format(_menuDate),
                        style: HmTypography.base(
                          size: 12,
                          color: HmColors.textSecondary,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  HmCatalogImage(
                    source: _effectiveMealPhotoSource(),
                    fallbackAsset: HmCatalogAssets.mealPhotoForType(
                      _selectedMeal.dbValue,
                    ),
                    height: 112,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    borderRadius: 10,
                  ),
                  const SizedBox(height: 10),
                  HmStatusPill(label: _selectedMeal.label),
                  const SizedBox(height: 10),
                  if (previewEntries.isEmpty)
                    Text(
                      'Add menu items to preview.',
                      style: HmTypography.base(
                        size: 13,
                        color: HmColors.textMuted,
                      ),
                    )
                  else
                    for (final entry in previewEntries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            HmCatalogImage(
                              source: entry.$2,
                              fallbackAsset: HmCatalogAssets.dishPhotoForName(
                                entry.$1,
                              ),
                              width: 28,
                              height: 28,
                              fit: BoxFit.cover,
                              borderRadius: 6,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                entry.$1,
                                style: HmTypography.base(
                                  size: 14,
                                  weight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  const Divider(),
                  const SizedBox(height: 6),
                  Text(
                    'Serving Time\n$_startTime - $_endTime\nBooking Cutoff: ${_bookingCutoffTime.format(context)}',
                    style: HmTypography.base(size: 13, weight: FontWeight.w600),
                  ),
                ],
              ),
            );

            if (!wide) {
              return Column(
                children: [form, const SizedBox(height: 14), preview],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: form),
                const SizedBox(width: 16),
                Expanded(flex: 2, child: preview),
              ],
            );
          },
        ),
      ],
    );
  }

  Future<void> _publishMenu(String hostelId, List<String> items) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _savingMenu = true);
    try {
      await ref
          .read(messRepositoryProvider)
          .upsertMealSchedule(
            hostelId: hostelId,
            serviceDate: _menuDate,
            mealType: _selectedMeal,
            items: items,
            startTime: _startTime,
            endTime: _endTime,
            imageUrl: _mealPhotoForSave(),
            itemPhotos: _buildItemPhotosForSave(),
            bookingCutoffAt: _effectiveBookingCutoffDateTime(),
          );
      _dirtyMenuForm = false;
      _hydratedScheduleKey = null;
      ref.invalidate(messTodaySchedulesProvider);
      ref.invalidate(messSchedulesForDateProvider(_dateKey(_menuDate)));
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Meal menu published.')),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _savingMenu = false);
    }
  }

  Future<String?> _pickAndCompressFoodPhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (picked == null) return null;
      final bytes = await picked.readAsBytes();
      return _compressor.compressToDataUri(bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not process photo: $e')));
      }
      return null;
    }
  }

  Future<String?> _pickCatalogFoodDialog({required String title}) async {
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final preset in HmCatalogAssets.foodPresets)
                  InkWell(
                    onTap: () => Navigator.of(
                      ctx,
                    ).pop(HmCatalogAssets.catalogUri(preset.key)),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 118,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: HmColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: HmColors.border),
                      ),
                      child: Column(
                        children: [
                          HmCatalogImage(
                            source: preset.assetPath,
                            width: 72,
                            height: 54,
                            fit: BoxFit.cover,
                            borderRadius: 8,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            preset.label,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: HmTypography.base(
                              size: 12,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _openDishEditDialog(int index) async {
    final nameCtrl = TextEditingController(text: _menuItemCtrls[index].text);
    String? tempPhoto = _itemPhotoOverrides[index];

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Edit Dish'),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HmTextField(
                    controller: nameCtrl,
                    label: 'Dish name',
                    hintText: 'e.g. Dal Makhani',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      HmCatalogImage(
                        source:
                            tempPhoto ??
                            HmCatalogAssets.dishPhotoForName(nameCtrl.text),
                        fallbackAsset: HmCatalogAssets.mealPhotoForType(
                          _selectedMeal.dbValue,
                        ),
                        width: 56,
                        height: 56,
                        borderRadius: 8,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            HmOutlinedButton(
                              label: 'Upload Photo',
                              icon: HmIcon.camera,
                              fullWidth: false,
                              onPressed: () async {
                                final uri = await _pickAndCompressFoodPhoto();
                                if (uri != null && ctx.mounted) {
                                  setS(() => tempPhoto = uri);
                                }
                              },
                            ),
                            if (tempPhoto != null)
                              TextButton(
                                onPressed: () => setS(() => tempPhoto = null),
                                child: const Text('Auto-match'),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Or pick preset dish photo',
                    style: HmTypography.base(size: 12, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final preset in HmCatalogAssets.foodPresets)
                        InkWell(
                          onTap: () => setS(
                            () => tempPhoto = HmCatalogAssets.catalogUri(
                              preset.key,
                            ),
                          ),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color:
                                    tempPhoto ==
                                        HmCatalogAssets.catalogUri(preset.key)
                                    ? HmColors.primary
                                    : HmColors.border,
                                width:
                                    tempPhoto ==
                                        HmCatalogAssets.catalogUri(preset.key)
                                    ? 2
                                    : 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                HmCatalogImage(
                                  source: preset.assetPath,
                                  width: 44,
                                  height: 44,
                                  borderRadius: 6,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  preset.label,
                                  style: HmTypography.base(size: 10),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      setState(() {
        _menuItemCtrls[index].text = nameCtrl.text.trim();
        while (_itemPhotoOverrides.length <= index) {
          _itemPhotoOverrides.add(null);
        }
        _itemPhotoOverrides[index] = tempPhoto;
        _dirtyMenuForm = true;
      });
    }
    nameCtrl.dispose();
  }

  Widget _buildInventory(Membership? membership) {
    final stockAsync = ref.watch(messStockProvider);
    final filterLabels = ['All', for (final c in StockCategory.values) c.label];

    return ListView(
      padding: const EdgeInsets.all(20),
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
                  'Stock List',
                  style: HmTypography.base(size: 24, weight: FontWeight.w700),
                ),
                Text(
                  'Track mess inventory, quantities, and low-stock items',
                  style: HmTypography.base(
                    size: 13,
                    color: HmColors.textSecondary,
                  ),
                ),
              ],
            ),
            HmPrimaryButton(
              label: '+ Add Stock',
              fullWidth: false,
              onPressed: membership?.hostelId == null
                  ? null
                  : () => _addStockDialog(membership!.hostelId!),
            ),
          ],
        ),
        const SizedBox(height: 14),
        HmTextField(
          controller: _stockSearchCtrl,
          hintText: 'Search stock item',
          prefixIcon: HmIcon.search,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final f in filterLabels)
              ChoiceChip(
                selected: _stockFilter == f,
                label: Text(f),
                selectedColor: HmColors.primary,
                backgroundColor: HmColors.surface,
                labelStyle: HmTypography.base(
                  size: 12,
                  weight: FontWeight.w600,
                  color: _stockFilter == f
                      ? HmColors.textOnPrimary
                      : HmColors.textPrimary,
                ),
                onSelected: (_) => setState(() => _stockFilter = f),
              ),
          ],
        ),
        const SizedBox(height: 14),
        stockAsync.when(
          loading: () => const HmLoadingView(message: 'Loading inventory...'),
          error: (e, _) =>
              HmErrorView(title: 'Could not load stock', message: e.toString()),
          data: (items) {
            final q = _stockSearchCtrl.text.trim().toLowerCase();
            final filtered = items.where((item) {
              final fOk =
                  _stockFilter == 'All' || item.category.label == _stockFilter;
              final qOk = q.isEmpty || item.name.toLowerCase().contains(q);
              return fOk && qOk;
            }).toList();

            if (filtered.isEmpty) {
              return HmEmptyState(
                title: 'No inventory items yet',
                message:
                    'Add grains, dairy, produce, and cooking staples to monitor low-stock alerts.',
                actionLabel: '+ Add Stock',
                onAction: membership?.hostelId == null
                    ? null
                    : () => _addStockDialog(membership!.hostelId!),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HmCard(
                  child: Column(
                    children: [
                      for (final item in filtered) ...[
                        InkWell(
                          onTap: membership?.hostelId == null
                              ? null
                              : () => _addStockDialog(
                                  membership!.hostelId!,
                                  existing: item,
                                ),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: item.isLowStock
                                  ? HmColors.amberSoft.withValues(alpha: 0.45)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: item.isLowStock
                                        ? HmColors.amberSoft
                                        : HmColors.primarySoft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  alignment: Alignment.center,
                                  child: HmSvgIcon(
                                    _stockIcon(item.category),
                                    size: 19,
                                    color: item.isLowStock
                                        ? HmColors.amber
                                        : HmColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: HmTypography.base(
                                          size: 14,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        item.category.label,
                                        style: HmTypography.base(
                                          size: 12,
                                          color: HmColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${item.quantity.toStringAsFixed(1)} ${item.unit}',
                                  style: HmTypography.base(
                                    size: 14,
                                    weight: FontWeight.w700,
                                    tabular: true,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                HmStatusPill(
                                  label: item.isLowStock
                                      ? 'Low Stock'
                                      : 'In Stock',
                                  tone: item.isLowStock
                                      ? HmPillTone.amber
                                      : HmPillTone.success,
                                  compact: true,
                                ),
                                const SizedBox(width: 6),
                                const HmSvgIcon(
                                  HmIcon.chevronRight,
                                  size: 16,
                                  color: HmColors.textMuted,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Divider(),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                HmOutlinedButton(
                  label: 'Update Stock',
                  icon: HmIcon.checkCircle,
                  onPressed: membership?.hostelId == null
                      ? null
                      : () => _addStockDialog(membership!.hostelId!),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildProfile(Profile? profile, Membership? membership) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HmCard(
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          HmAvatar(
                            fullName: profile?.fullName ?? 'Mess Manager',
                            imageUrl: profile?.avatarUrl,
                            size: 88,
                            showBorder: true,
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: InkWell(
                              onTap: _uploadingAvatar
                                  ? null
                                  : _pickAndUploadAvatar,
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: HmColors.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: HmColors.surface,
                                    width: 2,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: _uploadingAvatar
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: HmColors.textOnPrimary,
                                        ),
                                      )
                                    : const HmSvgIcon(
                                        HmIcon.camera,
                                        size: 15,
                                        color: HmColors.textOnPrimary,
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        profile?.fullName ?? 'Mess Manager',
                        style: HmTypography.base(
                          size: 20,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          const HmStatusPill(label: 'Mess Manager'),
                          HmStatusPill(
                            label: membership?.hostelName ?? 'Main Dining Hall',
                            tone: HmPillTone.neutral,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                HmCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 6, 4, 2),
                        child: Text(
                          'Shifts',
                          style: HmTypography.base(
                            size: 12,
                            weight: FontWeight.w700,
                            color: HmColors.textMuted,
                          ),
                        ),
                      ),
                      HmListRow(
                        icon: HmIcon.calendar,
                        title: 'My Shifts',
                        subtitle: profile?.dutyShift ?? 'Configured by admin',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                HmCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Column(
                    children: [
                      if (profile != null) ...[
                        HmListRow(
                          icon: HmIcon.profile,
                          title: 'Personal details',
                          subtitle: 'Name, contact phone, role title',
                          onTap: () => _editPersonalDetails(profile),
                        ),
                        const Divider(),
                      ],
                      HmListRow(
                        icon: HmIcon.bell,
                        title: 'Notifications',
                        subtitle: 'Kitchen, stock and booking alerts',
                        onTap: () => context.push('/inbox'),
                      ),
                      const Divider(),
                      HmListRow(
                        icon: HmIcon.settings,
                        title: 'Settings',
                        subtitle:
                            'Account email, verification & password reset',
                        onTap: profile == null
                            ? null
                            : () => _openSettingsDialog(profile),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                HmCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: HmListRow(
                    icon: HmIcon.signOut,
                    title: 'Sign Out',
                    iconColor: HmColors.error,
                    iconBackgroundColor: HmColors.errorSoft,
                    titleColor: HmColors.error,
                    onTap: () async {
                      await ref.read(authRepositoryProvider).signOut();
                      if (mounted) context.go('/sign-in');
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickAndUploadAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 720,
      imageQuality: 80,
    );
    if (picked == null) return;
    setState(() => _uploadingAvatar = true);
    try {
      final bytes = await picked.readAsBytes();
      final mime =
          picked.mimeType ??
          (picked.name.endsWith('.png') ? 'image/png' : 'image/jpeg');
      await ref
          .read(profileMembershipRepositoryProvider)
          .uploadAvatar(bytes, mime);
      ref.invalidate(currentProfileProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Avatar upload failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _editPersonalDetails(Profile profile) async {
    final nameCtrl = TextEditingController(text: profile.fullName);
    final phoneCtrl = TextEditingController(text: profile.phone ?? '');
    final programCtrl = TextEditingController(text: profile.program ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Personal details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              HmTextField(controller: nameCtrl, label: 'Full name'),
              const SizedBox(height: 10),
              HmTextField(
                controller: phoneCtrl,
                label: 'Contact phone',
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 10),
              HmTextField(controller: programCtrl, label: 'Role title'),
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
    );
    if (saved == true) {
      try {
        await ref
            .read(profileMembershipRepositoryProvider)
            .updateMyProfile(
              fullName: nameCtrl.text,
              phone: phoneCtrl.text,
              program: programCtrl.text,
            );
        ref.invalidate(currentProfileProvider);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Profile update failed: $e')));
        }
      }
    }
    nameCtrl.dispose();
    phoneCtrl.dispose();
    programCtrl.dispose();
  }

  Future<void> _openSettingsDialog(Profile profile) async {
    final authRepo = ref.read(authRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Account Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HmListRow(
              icon: HmIcon.mail,
              title: 'Email',
              subtitle: profile.email,
            ),
            const Divider(),
            HmListRow(
              icon: HmIcon.shield,
              title: 'Email Verification',
              subtitle: authRepo.isEmailVerified
                  ? 'Verified'
                  : 'Pending verification',
            ),
            const Divider(),
            HmListRow(
              icon: HmIcon.lock,
              title: 'Send Password Reset Email',
              subtitle: 'Receive a secure password reset link',
              onTap: () async {
                Navigator.of(ctx).pop();
                try {
                  await authRepo.sendPasswordReset(profile.email);
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        'Password reset email sent to ${profile.email}.',
                      ),
                    ),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Could not send reset email: $e')),
                  );
                }
              },
            ),
          ],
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

  HmIcon _stockIcon(StockCategory cat) => switch (cat) {
    StockCategory.grains => HmIcon.grain,
    StockCategory.dairy => HmIcon.dairy,
    StockCategory.vegetables => HmIcon.produce,
    StockCategory.oils => HmIcon.oil,
    StockCategory.other => HmIcon.stock,
  };

  Future<void> _recordWasteDialog(String hostelId) async {
    final platesCtrl = TextEditingController();
    final weightCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Record Waste (${_selectedMeal.label})'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HmTextField(
              controller: platesCtrl,
              label: 'Plates equivalent',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            HmTextField(
              controller: weightCtrl,
              label: 'Weight (kg)',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            HmTextField(controller: notesCtrl, label: 'Notes (optional)'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save Log'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ref
            .read(messRepositoryProvider)
            .recordWaste(
              hostelId: hostelId,
              serviceDate: DateTime.now(),
              mealType: _selectedMeal,
              platesWasted: int.tryParse(platesCtrl.text.trim()) ?? 0,
              weightKg: double.tryParse(weightCtrl.text.trim()) ?? 0,
              notes: notesCtrl.text,
            );
        ref.invalidate(messWasteProvider);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }
    platesCtrl.dispose();
    weightCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<void> _recordCheckInDialog(String scheduleId) async {
    final userCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Record ${_selectedMeal.label} Check-In'),
        content: HmTextField(
          controller: userCtrl,
          label: 'Resident User ID',
          hintText: 'Scan or enter resident UUID',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Check In'),
          ),
        ],
      ),
    );
    if (ok == true && userCtrl.text.trim().isNotEmpty) {
      try {
        await ref
            .read(messRepositoryProvider)
            .recordMealCheckIn(
              scheduleId: scheduleId,
              studentUserId: userCtrl.text.trim(),
            );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Diner check-in recorded.')),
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
    userCtrl.dispose();
  }

  Future<void> _addStockDialog(String hostelId, {StockItem? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final qtyCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'kg');
    final thresholdCtrl = TextEditingController(
      text: existing != null
          ? existing.lowStockThreshold.toStringAsFixed(1)
          : '10',
    );
    var cat = existing?.category ?? StockCategory.grains;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(
            existing == null ? 'Add / Adjust Stock' : 'Adjust ${existing.name}',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (existing != null) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Current stock: ${existing.quantity.toStringAsFixed(1)} ${existing.unit}',
                      style: HmTypography.base(
                        size: 13,
                        weight: FontWeight.w600,
                        color: HmColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                HmTextField(
                  controller: nameCtrl,
                  label: 'Item name',
                  enabled: existing == null,
                ),
                const SizedBox(height: 10),
                HmDropdownField<StockCategory>(
                  label: 'Category',
                  value: cat,
                  items: [
                    for (final c in StockCategory.values)
                      DropdownMenuItem(value: c, child: Text(c.label)),
                  ],
                  onChanged: (v) {
                    if (v != null) setS(() => cat = v);
                  },
                ),
                const SizedBox(height: 10),
                HmTextField(
                  controller: qtyCtrl,
                  label: existing == null
                      ? 'Initial quantity'
                      : 'Quantity delta (+ add / - deduct)',
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                    decimal: true,
                  ),
                ),
                const SizedBox(height: 10),
                HmTextField(
                  controller: unitCtrl,
                  label: 'Unit (kg, L, pcs)',
                  enabled: existing == null,
                ),
                const SizedBox(height: 10),
                HmTextField(
                  controller: thresholdCtrl,
                  label: 'Low stock threshold',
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
              child: const Text('Update Stock'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await ref
          .read(messRepositoryProvider)
          .addOrAdjustStock(
            hostelId: hostelId,
            itemId: existing?.id,
            name: nameCtrl.text,
            category: cat,
            deltaQuantity: double.tryParse(qtyCtrl.text.trim()) ?? 0,
            unit: unitCtrl.text,
            lowStockThreshold: double.tryParse(thresholdCtrl.text.trim()) ?? 10,
          );
      ref.invalidate(messStockProvider);
    }
    nameCtrl.dispose();
    qtyCtrl.dispose();
    unitCtrl.dispose();
    thresholdCtrl.dispose();
  }
}

class _RealDemandLineChart extends StatelessWidget {
  const _RealDemandLineChart({required this.series});
  final List<ForecastPoint> series;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DemandChartPainter(series),
      child: const SizedBox.expand(),
    );
  }
}

class _DemandChartPainter extends CustomPainter {
  const _DemandChartPainter(this.series);
  final List<ForecastPoint> series;

  @override
  void paint(Canvas canvas, Size size) {
    if (series.length < 2) return;
    final rawMax = series.fold<double>(
      1,
      (m, p) => p.plates > m ? p.plates : m,
    );
    final rawMin = series.fold<double>(
      rawMax,
      (m, p) => p.plates < m ? p.plates : m,
    );
    final minAxis = (rawMin - 10).clamp(0.0, rawMax).floorToDouble();
    final maxAxis = (rawMax + 10).ceilToDouble();
    final range = (maxAxis - minAxis) <= 0 ? 1.0 : (maxAxis - minAxis);

    const padLeft = 42.0;
    const padRight = 14.0;
    const padTop = 12.0;
    const padBottom = 26.0;
    final w = size.width - padLeft - padRight;
    final h = size.height - padBottom - padTop;

    final gridPaint = Paint()
      ..color = HmColors.border
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = padTop + (h / 3) * i;
      canvas.drawLine(
        Offset(padLeft, y),
        Offset(size.width - padRight, y),
        gridPaint,
      );
      final tickVal = (maxAxis - (range / 3) * i).round();
      final tickTp = TextPainter(
        text: TextSpan(
          text: '$tickVal',
          style: HmTypography.base(
            size: 10,
            color: HmColors.textMuted,
            tabular: true,
          ),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      tickTp.paint(
        canvas,
        Offset(padLeft - tickTp.width - 6, y - tickTp.height / 2),
      );
    }

    final points = <Offset>[];
    for (var i = 0; i < series.length; i++) {
      final x = padLeft + (i / (series.length - 1)) * w;
      final norm = ((series[i].plates - minAxis) / range).clamp(0.0, 1.0);
      final y = padTop + h * (1 - norm);
      points.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      linePath.lineTo(points[i].dx, points[i].dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, padTop + h)
      ..lineTo(points.first.dx, padTop + h)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..color = HmColors.primarySoft.withValues(alpha: 0.7)
        ..style = PaintingStyle.fill,
    );

    canvas.drawPath(
      linePath,
      Paint()
        ..color = HmColors.primary
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );

    final dotPaint = Paint()..color = HmColors.primary;
    for (var i = 0; i < points.length; i++) {
      canvas.drawCircle(points[i], 3.5, dotPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: series[i].label,
          style: HmTypography.base(size: 10, color: HmColors.textMuted),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(points[i].dx - tp.width / 2, padTop + h + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _DemandChartPainter oldDelegate) =>
      oldDelegate.series != series;
}
