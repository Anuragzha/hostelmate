import 'package:flutter/foundation.dart';
import 'organization_models.dart';

enum LaundryStage {
  pickedUp('picked_up', 'Picked Up'),
  washing('washing', 'Washing'),
  drying('drying', 'Drying'),
  ironing('ironing', 'Ironing'),
  readyForPickup('ready_for_pickup', 'Ready for Pickup');

  const LaundryStage(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static LaundryStage fromDb(String? raw) {
    return LaundryStage.values.firstWhere(
      (s) => s.dbValue == raw,
      orElse: () => LaundryStage.pickedUp,
    );
  }
}

@immutable
class LaundryOrder {
  const LaundryOrder({
    required this.id,
    required this.orderCode,
    required this.clothesCount,
    required this.stage,
    required this.placedAt,
    this.pickupWindow,
    this.notes,
    this.itemsBreakdown = const <String, int>{},
    this.photoUrl,
  });

  factory LaundryOrder.fromJson(Map<String, dynamic> json) {
    final rawBreakdown = json['items_breakdown'];
    final breakdown = <String, int>{};
    if (rawBreakdown is Map) {
      for (final entry in rawBreakdown.entries) {
        final key = entry.key.toString().trim();
        final count = (entry.value as num?)?.toInt() ?? 0;
        if (key.isNotEmpty && count > 0) {
          breakdown[key] = count;
        }
      }
    }
    final rawCount = (json['clothes_count'] as num?)?.toInt();
    final computedCount = breakdown.values.fold<int>(0, (a, b) => a + b);
    return LaundryOrder(
      id: json['id']?.toString() ?? '',
      orderCode: json['order_code']?.toString() ?? '',
      clothesCount: rawCount ?? computedCount,
      stage: LaundryStage.fromDb(json['stage']?.toString()),
      placedAt: parseDateTime(json['placed_at']) ?? DateTime.now(),
      pickupWindow: json['pickup_window']?.toString(),
      notes: json['notes']?.toString(),
      itemsBreakdown: Map<String, int>.unmodifiable(breakdown),
      photoUrl: json['photo_url']?.toString(),
    );
  }

  final String id;
  final String orderCode;
  final int clothesCount;
  final LaundryStage stage;
  final DateTime placedAt;
  final String? pickupWindow;
  final String? notes;
  final Map<String, int> itemsBreakdown;
  final String? photoUrl;
}

@immutable
class FeeRecord {
  const FeeRecord({
    required this.id,
    required this.semesterLabel,
    required this.amountDue,
    required this.amountPaid,
    required this.currencySymbol,
    required this.status,
    required this.dueDate,
  });

  factory FeeRecord.fromJson(Map<String, dynamic> json) {
    return FeeRecord(
      id: json['id']?.toString() ?? '',
      semesterLabel: json['semester_label']?.toString() ?? '',
      amountDue: (json['amount_due'] as num?)?.toDouble() ?? 0,
      amountPaid: (json['amount_paid'] as num?)?.toDouble() ?? 0,
      currencySymbol: json['currency_symbol']?.toString() ?? '₹',
      status: json['status']?.toString() ?? 'unpaid',
      dueDate: parseDateTime(json['due_date']) ?? DateTime.now(),
    );
  }

  final String id;
  final String semesterLabel;
  final double amountDue;
  final double amountPaid;
  final String currencySymbol;
  final String status;
  final DateTime dueDate;
}

@immutable
class FeeReceipt {
  const FeeReceipt({
    required this.id,
    required this.receiptNumber,
    required this.details,
    required this.amount,
    required this.currencySymbol,
    required this.paidAt,
    this.studentName = '',
    this.roomLabel = '',
  });

  factory FeeReceipt.fromJson(Map<String, dynamic> json) {
    return FeeReceipt(
      id: json['id']?.toString() ?? '',
      receiptNumber: json['receipt_number']?.toString() ?? '',
      details: json['details']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      currencySymbol: json['currency_symbol']?.toString() ?? '₹',
      paidAt: parseDateTime(json['paid_at']) ?? DateTime.now(),
      studentName: json['student_name']?.toString() ?? '',
      roomLabel: json['room_label']?.toString() ?? '',
    );
  }

  final String id;
  final String receiptNumber;
  final String details;
  final double amount;
  final String currencySymbol;
  final DateTime paidAt;
  final String studentName;
  final String roomLabel;
}

@immutable
class Notice {
  const Notice({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.createdAt,
    this.authorName,
    this.isPinned = false,
  });

  factory Notice.fromJson(Map<String, dynamic> json) {
    return Notice(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      category: json['category']?.toString() ?? 'general',
      createdAt: parseDateTime(json['created_at']) ?? DateTime.now(),
      authorName: json['author_name']?.toString(),
      isPinned: parseBool(json['is_pinned']),
    );
  }

  final String id;
  final String title;
  final String body;
  final String category;
  final DateTime createdAt;
  final String? authorName;
  final bool isPinned;
}

@immutable
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.kind,
    required this.isRead,
    required this.createdAt,
    this.routeTarget,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      kind: json['kind']?.toString() ?? 'update',
      isRead: parseBool(json['is_read']),
      createdAt: parseDateTime(json['created_at']) ?? DateTime.now(),
      routeTarget: json['route_target']?.toString(),
    );
  }

  final String id;
  final String title;
  final String body;
  final String kind; // 'notice' | 'update'
  final bool isRead;
  final DateTime createdAt;
  final String? routeTarget;
}

@immutable
class CommunityPost {
  const CommunityPost({
    required this.id,
    required this.kind, // 'post' | 'group' | 'event' | 'poll'
    required this.title,
    required this.body,
    required this.authorName,
    required this.replyCount,
    required this.createdAt,
    this.pollOptions = const [],
    this.pollCounts = const [],
  });

  factory CommunityPost.fromJson(Map<String, dynamic> json) {
    final opts = json['poll_options'];
    final counts = json['poll_counts'];
    return CommunityPost(
      id: json['id']?.toString() ?? '',
      kind: json['kind']?.toString() ?? 'post',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      authorName: json['author_name']?.toString() ?? '',
      replyCount: (json['reply_count'] as num?)?.toInt() ?? 0,
      createdAt: parseDateTime(json['created_at']) ?? DateTime.now(),
      pollOptions: opts is List
          ? opts.map((e) => e.toString()).toList()
          : const [],
      pollCounts: counts is List
          ? counts.map((e) => (e as num?)?.toInt() ?? 0).toList()
          : const [],
    );
  }

  final String id;
  final String kind;
  final String title;
  final String body;
  final String authorName;
  final int replyCount;
  final DateTime createdAt;
  final List<String> pollOptions;
  final List<int> pollCounts;
}

@immutable
class MarketplaceListing {
  const MarketplaceListing({
    required this.id,
    required this.sellerId,
    required this.title,
    required this.description,
    required this.category,
    required this.price,
    required this.currencySymbol,
    required this.status,
    required this.createdAt,
    this.imageUrl,
    this.isSaved = false,
  });

  factory MarketplaceListing.fromJson(Map<String, dynamic> json) {
    return MarketplaceListing(
      id: json['id']?.toString() ?? '',
      sellerId: json['seller_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Other',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currencySymbol: json['currency_symbol']?.toString() ?? '₹',
      status: json['status']?.toString() ?? 'available',
      createdAt: parseDateTime(json['created_at']) ?? DateTime.now(),
      imageUrl: json['image_url']?.toString(),
      isSaved: parseBool(json['is_saved']),
    );
  }

  final String id;
  final String sellerId;
  final String title;
  final String description;
  final String category;
  final double price;
  final String currencySymbol;
  final String status;
  final DateTime createdAt;
  final String? imageUrl;
  final bool isSaved;
}

@immutable
class LostFoundItem {
  const LostFoundItem({
    required this.id,
    required this.kind, // 'lost' | 'found'
    required this.title,
    required this.locationText,
    required this.description,
    required this.status,
    required this.createdAt,
    this.imageUrl,
    this.reporterId = '',
  });

  factory LostFoundItem.fromJson(Map<String, dynamic> json) {
    return LostFoundItem(
      id: json['id']?.toString() ?? '',
      reporterId: json['reporter_id']?.toString() ?? '',
      kind: json['kind']?.toString() ?? 'lost',
      title: json['title']?.toString() ?? '',
      locationText: json['location_text']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'open',
      createdAt: parseDateTime(json['created_at']) ?? DateTime.now(),
      imageUrl: json['image_url']?.toString(),
    );
  }

  final String id;
  final String reporterId;
  final String kind;
  final String title;
  final String locationText;
  final String description;
  final String status;
  final DateTime createdAt;
  final String? imageUrl;
}

@immutable
class SharedExpense {
  const SharedExpense({
    required this.id,
    required this.title,
    required this.category,
    required this.totalAmount,
    required this.memberCount,
    required this.perPersonShare,
    required this.currencySymbol,
    required this.createdAt,
    this.isSettled = false,
    this.createdBy = '',
  });

  factory SharedExpense.fromJson(Map<String, dynamic> json) {
    final total = (json['total_amount'] as num?)?.toDouble() ?? 0;
    final members = (json['member_count'] as num?)?.toInt() ?? 1;
    return SharedExpense(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString() ?? 'General',
      totalAmount: total,
      memberCount: members < 1 ? 1 : members,
      perPersonShare:
          (json['per_person_share'] as num?)?.toDouble() ??
          (total / (members < 1 ? 1 : members)),
      currencySymbol: json['currency_symbol']?.toString() ?? '₹',
      createdAt: parseDateTime(json['created_at']) ?? DateTime.now(),
      isSettled: parseBool(json['is_settled']),
      createdBy: json['created_by']?.toString() ?? '',
    );
  }

  final String id;
  final String title;
  final String category;
  final double totalAmount;
  final int memberCount;
  final double perPersonShare;
  final String currencySymbol;
  final DateTime createdAt;
  final bool isSettled;
  final String createdBy;
}

@immutable
class Settlement {
  const Settlement({
    required this.id,
    required this.summaryText,
    required this.amount,
    required this.currencySymbol,
    required this.settledAt,
  });

  factory Settlement.fromJson(Map<String, dynamic> json) {
    return Settlement(
      id: json['id']?.toString() ?? '',
      summaryText: json['summary_text']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      currencySymbol: json['currency_symbol']?.toString() ?? '₹',
      settledAt: parseDateTime(json['settled_at']) ?? DateTime.now(),
    );
  }

  final String id;
  final String summaryText;
  final double amount;
  final String currencySymbol;
  final DateTime settledAt;
}

@immutable
class EmergencyAlert {
  const EmergencyAlert({
    required this.id,
    required this.hostelId,
    required this.senderName,
    required this.roomLabel,
    required this.includeRoomLocation,
    required this.status, // 'submitted' | 'acknowledged' | 'resolved'
    required this.createdAt,
    this.acknowledgedBy,
    this.acknowledgedAt,
  });

  factory EmergencyAlert.fromJson(Map<String, dynamic> json) {
    return EmergencyAlert(
      id: json['id']?.toString() ?? '',
      hostelId: json['hostel_id']?.toString() ?? '',
      senderName: json['sender_name']?.toString() ?? '',
      roomLabel: json['room_label']?.toString() ?? '',
      includeRoomLocation: parseBool(
        json['include_room_location'],
        fallback: true,
      ),
      status: json['status']?.toString() ?? 'submitted',
      createdAt: parseDateTime(json['created_at']) ?? DateTime.now(),
      acknowledgedBy: json['acknowledged_by']?.toString(),
      acknowledgedAt: parseDateTime(json['acknowledged_at']),
    );
  }

  final String id;
  final String hostelId;
  final String senderName;
  final String roomLabel;
  final bool includeRoomLocation;
  final String status;
  final DateTime createdAt;
  final String? acknowledgedBy;
  final DateTime? acknowledgedAt;
}

@immutable
class AuditEvent {
  const AuditEvent({
    required this.id,
    required this.actorName,
    required this.action,
    required this.targetTable,
    required this.createdAt,
  });

  factory AuditEvent.fromJson(Map<String, dynamic> json) {
    return AuditEvent(
      id: json['id']?.toString() ?? '',
      actorName: json['actor_name']?.toString() ?? '',
      action: json['action']?.toString() ?? '',
      targetTable: json['target_table']?.toString() ?? '',
      createdAt: parseDateTime(json['created_at']) ?? DateTime.now(),
    );
  }

  final String id;
  final String actorName;
  final String action;
  final String targetTable;
  final DateTime createdAt;
}
