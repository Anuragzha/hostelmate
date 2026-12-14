import 'package:flutter/foundation.dart';
import 'organization_models.dart';

enum MealType {
  breakfast('breakfast', 'Breakfast', '7:30 AM - 9:30 AM'),
  lunch('lunch', 'Lunch', '12:30 PM - 2:30 PM'),
  dinner('dinner', 'Dinner', '7:30 PM - 9:30 PM');

  const MealType(this.dbValue, this.label, this.defaultWindow);
  final String dbValue;
  final String label;
  final String defaultWindow;

  static MealType fromDb(String? raw) {
    return MealType.values.firstWhere(
      (m) => m.dbValue == raw,
      orElse: () => MealType.dinner,
    );
  }
}

@immutable
class MealSchedule {
  const MealSchedule({
    required this.id,
    required this.hostelId,
    required this.serviceDate,
    required this.mealType,
    required this.items,
    required this.startTime,
    required this.endTime,
    required this.bookingCutoffAt,
    this.imageUrl,
    this.itemPhotos = const {},
    this.isBookedByMe = false,
    this.myBookingId,
    this.confirmedBookingsCount = 0,
  });

  factory MealSchedule.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final rawItemPhotos = json['item_photos'];
    final parsedItemPhotos = <String, String>{};
    if (rawItemPhotos is Map) {
      for (final entry in rawItemPhotos.entries) {
        final key = entry.key.toString().trim();
        final value = entry.value?.toString().trim() ?? '';
        if (key.isNotEmpty && value.isNotEmpty) {
          parsedItemPhotos[key] = value;
        }
      }
    }
    return MealSchedule(
      id: json['id']?.toString() ?? '',
      hostelId: json['hostel_id']?.toString() ?? '',
      serviceDate: parseDateTime(json['service_date']) ?? DateTime.now(),
      mealType: MealType.fromDb(json['meal_type']?.toString()),
      items: rawItems is List
          ? rawItems.map((e) => e.toString()).toList()
          : const [],
      startTime: json['start_time']?.toString() ?? '',
      endTime: json['end_time']?.toString() ?? '',
      bookingCutoffAt:
          parseDateTime(json['booking_cutoff_at']) ?? DateTime.now(),
      imageUrl: (json['image_url'] ?? json['meal_photo_url'])?.toString(),
      itemPhotos: parsedItemPhotos,
      isBookedByMe: parseBool(json['is_booked_by_me']),
      myBookingId: json['my_booking_id']?.toString(),
      confirmedBookingsCount:
          (json['confirmed_bookings_count'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String hostelId;
  final DateTime serviceDate;
  final MealType mealType;
  final List<String> items;
  final String startTime;
  final String endTime;
  final DateTime bookingCutoffAt;
  final String? imageUrl;
  final Map<String, String> itemPhotos;
  final bool isBookedByMe;
  final String? myBookingId;
  final int confirmedBookingsCount;

  String get itemsSummary => items.join(', ');
  String get windowLabel => '$startTime - $endTime';
  bool get isPastCutoff => DateTime.now().isAfter(bookingCutoffAt);

  /// Returns an explicit per-dish photo (`catalog:<key>`, data URI, or URL)
  /// if configured on [itemPhotos], matching exact or case-insensitive dish name.
  String? customPhotoForItem(String dishName) {
    final trimmed = dishName.trim();
    if (trimmed.isEmpty || itemPhotos.isEmpty) return null;
    final direct = itemPhotos[trimmed];
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    final lower = trimmed.toLowerCase();
    for (final entry in itemPhotos.entries) {
      if (entry.key.trim().toLowerCase() == lower &&
          entry.value.trim().isNotEmpty) {
        return entry.value.trim();
      }
    }
    return null;
  }

  MealSchedule copyWith({
    String? id,
    String? hostelId,
    DateTime? serviceDate,
    MealType? mealType,
    List<String>? items,
    String? startTime,
    String? endTime,
    DateTime? bookingCutoffAt,
    String? imageUrl,
    Map<String, String>? itemPhotos,
    bool? isBookedByMe,
    String? myBookingId,
    int? confirmedBookingsCount,
  }) {
    return MealSchedule(
      id: id ?? this.id,
      hostelId: hostelId ?? this.hostelId,
      serviceDate: serviceDate ?? this.serviceDate,
      mealType: mealType ?? this.mealType,
      items: items ?? this.items,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      bookingCutoffAt: bookingCutoffAt ?? this.bookingCutoffAt,
      imageUrl: imageUrl ?? this.imageUrl,
      itemPhotos: itemPhotos ?? this.itemPhotos,
      isBookedByMe: isBookedByMe ?? this.isBookedByMe,
      myBookingId: myBookingId ?? this.myBookingId,
      confirmedBookingsCount:
          confirmedBookingsCount ?? this.confirmedBookingsCount,
    );
  }
}

enum StockCategory {
  grains('grains', 'Grains'),
  dairy('dairy', 'Dairy'),
  vegetables('vegetables', 'Vegetables'),
  oils('oils', 'Oils & Spices'),
  other('other', 'Other');

  const StockCategory(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static StockCategory fromDb(String? raw) {
    return StockCategory.values.firstWhere(
      (c) => c.dbValue == raw,
      orElse: () => StockCategory.other,
    );
  }
}

@immutable
class StockItem {
  const StockItem({
    required this.id,
    required this.hostelId,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.lowStockThreshold,
  });

  factory StockItem.fromJson(Map<String, dynamic> json) {
    return StockItem(
      id: json['id']?.toString() ?? '',
      hostelId: json['hostel_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      category: StockCategory.fromDb(json['category']?.toString()),
      quantity: (json['quantity'] as num?)?.toDouble() ?? 0,
      unit: json['unit']?.toString() ?? 'kg',
      lowStockThreshold:
          (json['low_stock_threshold'] as num?)?.toDouble() ?? 10,
    );
  }

  final String id;
  final String hostelId;
  final String name;
  final StockCategory category;
  final double quantity;
  final String unit;
  final double lowStockThreshold;

  bool get isLowStock => quantity <= lowStockThreshold;
}

@immutable
class WasteLog {
  const WasteLog({
    required this.id,
    required this.hostelId,
    required this.serviceDate,
    required this.mealType,
    required this.platesWasted,
    required this.weightKg,
    this.notes,
  });

  factory WasteLog.fromJson(Map<String, dynamic> json) {
    return WasteLog(
      id: json['id']?.toString() ?? '',
      hostelId: json['hostel_id']?.toString() ?? '',
      serviceDate: parseDateTime(json['service_date']) ?? DateTime.now(),
      mealType: MealType.fromDb(json['meal_type']?.toString()),
      platesWasted: (json['plates_wasted'] as num?)?.toInt() ?? 0,
      weightKg: (json['weight_kg'] as num?)?.toDouble() ?? 0,
      notes: json['notes']?.toString(),
    );
  }

  final String id;
  final String hostelId;
  final DateTime serviceDate;
  final MealType mealType;
  final int platesWasted;
  final double weightKg;
  final String? notes;
}

@immutable
class ForecastPoint {
  const ForecastPoint({required this.label, required this.plates});

  factory ForecastPoint.fromJson(Map<String, dynamic> json) {
    return ForecastPoint(
      label: json['label']?.toString() ?? '',
      plates: (json['plates'] as num?)?.toDouble() ?? 0,
    );
  }

  final String label;
  final double plates;
}

/// Strict server-evaluated forecast result.
/// Never substitutes confirmed booking counts or arbitrary estimates when history is insufficient.
@immutable
class MealForecastResult {
  const MealForecastResult({
    required this.status,
    required this.message,
    this.predictedDiners,
    this.modelMae,
    this.baselineMae,
    this.weeklySeries = const [],
  });

  factory MealForecastResult.insufficientHistory([String? reason]) {
    return MealForecastResult(
      status: 'insufficient_history',
      message:
          reason ??
          'Insufficient historical meal check-in data to train and validate a forecast model against baseline.',
    );
  }

  factory MealForecastResult.fromJson(Map<String, dynamic> json) {
    final seriesRaw = json['weekly_series'];
    return MealForecastResult(
      status: json['status']?.toString() ?? 'insufficient_history',
      message: json['message']?.toString() ?? '',
      predictedDiners: (json['predicted_diners'] as num?)?.toInt(),
      modelMae: (json['model_mae'] as num?)?.toDouble(),
      baselineMae: (json['baseline_mae'] as num?)?.toDouble(),
      weeklySeries: seriesRaw is List
          ? seriesRaw
                .whereType<Map<String, dynamic>>()
                .map(ForecastPoint.fromJson)
                .toList()
          : const [],
    );
  }

  final String status;
  final String message;
  final int? predictedDiners;
  final double? modelMae;
  final double? baselineMae;
  final List<ForecastPoint> weeklySeries;

  bool get isReady => status == 'ready' && predictedDiners != null;
}
