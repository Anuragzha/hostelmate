import 'package:flutter/foundation.dart';
import 'organization_models.dart';

enum RepairCategory {
  plumbing('plumbing', 'Plumbing'),
  electrical('electrical', 'Electrical'),
  ac('ac', 'AC'),
  fan('fan', 'Fan'),
  furniture('furniture', 'Furniture'),
  other('other', 'Other');

  const RepairCategory(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static RepairCategory fromDb(String? raw) {
    return RepairCategory.values.firstWhere(
      (c) => c.dbValue == raw,
      orElse: () => RepairCategory.other,
    );
  }
}

enum RepairPriority {
  high('high', 'High'),
  medium('medium', 'Medium'),
  low('low', 'Low');

  const RepairPriority(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static RepairPriority fromDb(String? raw) {
    return RepairPriority.values.firstWhere(
      (p) => p.dbValue == raw,
      orElse: () => RepairPriority.medium,
    );
  }
}

enum RepairStatus {
  open('open', 'Open'),
  assigned('assigned', 'Assigned'),
  inProgress('in_progress', 'In progress'),
  resolved('resolved', 'Resolved'),
  reopened('reopened', 'Reopened');

  const RepairStatus(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static RepairStatus fromDb(String? raw) {
    return RepairStatus.values.firstWhere(
      (s) => s.dbValue == raw,
      orElse: () => RepairStatus.open,
    );
  }
}

@immutable
class RepairStatusEvent {
  const RepairStatusEvent({
    required this.id,
    required this.repairId,
    required this.status,
    required this.note,
    required this.createdAt,
  });

  factory RepairStatusEvent.fromJson(Map<String, dynamic> json) {
    return RepairStatusEvent(
      id: json['id']?.toString() ?? '',
      repairId: json['repair_id']?.toString() ?? '',
      status: RepairStatus.fromDb(json['status']?.toString()),
      note: json['note']?.toString() ?? '',
      createdAt: parseDateTime(json['created_at']) ?? DateTime.now(),
    );
  }

  final String id;
  final String repairId;
  final RepairStatus status;
  final String note;
  final DateTime createdAt;
}

@immutable
class RepairRequest {
  const RepairRequest({
    required this.id,
    required this.ticketNumber,
    required this.hostelId,
    required this.roomId,
    required this.roomLabel,
    required this.blockLabel,
    required this.category,
    required this.priority,
    required this.status,
    required this.title,
    required this.description,
    required this.createdAt,
    this.assignedToId,
    this.assignedToName,
    this.assignedToPhone,
    this.beforePhotoUrl,
    this.afterPhotoUrl,
    this.resolutionNotes,
    this.materialsUsed,
    this.studentRating,
    this.history = const [],
  });

  factory RepairRequest.fromJson(Map<String, dynamic> json) {
    final historyRaw = json['history'];
    return RepairRequest(
      id: json['id']?.toString() ?? '',
      ticketNumber: (json['ticket_number'] as num?)?.toInt() ?? 0,
      hostelId: json['hostel_id']?.toString() ?? '',
      roomId: json['room_id']?.toString() ?? '',
      roomLabel: json['room_label']?.toString() ?? '',
      blockLabel: json['block_label']?.toString() ?? '',
      category: RepairCategory.fromDb(json['category']?.toString()),
      priority: RepairPriority.fromDb(json['priority']?.toString()),
      status: RepairStatus.fromDb(json['status']?.toString()),
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      createdAt: parseDateTime(json['created_at']) ?? DateTime.now(),
      assignedToId: json['assigned_to_id']?.toString(),
      assignedToName: json['assigned_to_name']?.toString(),
      assignedToPhone: json['assigned_to_phone']?.toString(),
      beforePhotoUrl: json['before_photo_url']?.toString(),
      afterPhotoUrl: json['after_photo_url']?.toString(),
      resolutionNotes: json['resolution_notes']?.toString(),
      materialsUsed: json['materials_used']?.toString(),
      studentRating: (json['student_rating'] as num?)?.toInt(),
      history: historyRaw is List
          ? historyRaw
                .whereType<Map<String, dynamic>>()
                .map(RepairStatusEvent.fromJson)
                .toList()
          : const [],
    );
  }

  final String id;
  final int ticketNumber;
  final String hostelId;
  final String roomId;
  final String roomLabel;
  final String blockLabel;
  final RepairCategory category;
  final RepairPriority priority;
  final RepairStatus status;
  final String title;
  final String description;
  final DateTime createdAt;
  final String? assignedToId;
  final String? assignedToName;
  final String? assignedToPhone;
  final String? beforePhotoUrl;
  final String? afterPhotoUrl;
  final String? resolutionNotes;
  final String? materialsUsed;
  final int? studentRating;
  final List<RepairStatusEvent> history;
}

enum LeaveStatus {
  pending('pending', 'Pending'),
  approved('approved', 'Approved'),
  declined('declined', 'Declined'),
  cancelled('cancelled', 'Cancelled');

  const LeaveStatus(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static LeaveStatus fromDb(String? raw) {
    return LeaveStatus.values.firstWhere(
      (s) => s.dbValue == raw,
      orElse: () => LeaveStatus.pending,
    );
  }
}

@immutable
class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.roomLabel,
    required this.hostelName,
    required this.startDate,
    required this.endDate,
    required this.reason,
    required this.destination,
    required this.contactPhone,
    required this.status,
    required this.createdAt,
    this.studentNote,
    this.decisionReason,
  });

  factory LeaveRequest.fromJson(Map<String, dynamic> json) {
    return LeaveRequest(
      id: json['id']?.toString() ?? '',
      studentId: json['student_id']?.toString() ?? '',
      studentName: json['student_name']?.toString() ?? '',
      roomLabel: json['room_label']?.toString() ?? '',
      hostelName: json['hostel_name']?.toString() ?? '',
      startDate: parseDateTime(json['start_date']) ?? DateTime.now(),
      endDate: parseDateTime(json['end_date']) ?? DateTime.now(),
      reason: json['reason']?.toString() ?? '',
      destination: json['destination']?.toString() ?? '',
      contactPhone: json['contact_phone']?.toString() ?? '',
      status: LeaveStatus.fromDb(json['status']?.toString()),
      createdAt: parseDateTime(json['created_at']) ?? DateTime.now(),
      studentNote: json['student_note']?.toString(),
      decisionReason: json['decision_reason']?.toString(),
    );
  }

  final String id;
  final String studentId;
  final String studentName;
  final String roomLabel;
  final String hostelName;
  final DateTime startDate;
  final DateTime endDate;
  final String reason;
  final String destination;
  final String contactPhone;
  final LeaveStatus status;
  final DateTime createdAt;
  final String? studentNote;
  final String? decisionReason;
}

enum GatePassStatus {
  active('active', 'Approved'),
  used('used', 'Verified'),
  expired('expired', 'Expired'),
  revoked('revoked', 'Revoked');

  const GatePassStatus(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static GatePassStatus fromDb(String? raw) {
    return GatePassStatus.values.firstWhere(
      (s) => s.dbValue == raw,
      orElse: () => GatePassStatus.active,
    );
  }
}

@immutable
class GatePass {
  const GatePass({
    required this.id,
    required this.leaveRequestId,
    required this.qrToken,
    required this.studentName,
    required this.roomLabel,
    required this.validFrom,
    required this.validUntil,
    required this.status,
    this.scannedAt,
  });

  factory GatePass.fromJson(Map<String, dynamic> json) {
    return GatePass(
      id: json['id']?.toString() ?? '',
      leaveRequestId: json['leave_request_id']?.toString() ?? '',
      qrToken: json['qr_token']?.toString() ?? '',
      studentName: json['student_name']?.toString() ?? '',
      roomLabel: json['room_label']?.toString() ?? '',
      validFrom: parseDateTime(json['valid_from']) ?? DateTime.now(),
      validUntil: parseDateTime(json['valid_until']) ?? DateTime.now(),
      status: GatePassStatus.fromDb(json['status']?.toString()),
      scannedAt: parseDateTime(json['scanned_at']),
    );
  }

  final String id;
  final String leaveRequestId;

  /// Non-PII opaque signed token verified server-side via Edge Function.
  final String qrToken;
  final String studentName;
  final String roomLabel;
  final DateTime validFrom;
  final DateTime validUntil;
  final GatePassStatus status;
  final DateTime? scannedAt;
}

@immutable
class VisitorRecord {
  const VisitorRecord({
    required this.id,
    required this.visitorName,
    required this.relationship,
    required this.visitDate,
    required this.visitTime,
    required this.purpose,
    required this.status,
    required this.createdAt,
  });

  factory VisitorRecord.fromJson(Map<String, dynamic> json) {
    return VisitorRecord(
      id: json['id']?.toString() ?? '',
      visitorName: json['visitor_name']?.toString() ?? '',
      relationship: json['relationship']?.toString() ?? '',
      visitDate: parseDateTime(json['visit_date']) ?? DateTime.now(),
      visitTime: json['visit_time']?.toString() ?? '',
      purpose: json['purpose']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      createdAt: parseDateTime(json['created_at']) ?? DateTime.now(),
    );
  }

  final String id;
  final String visitorName;
  final String relationship;
  final DateTime visitDate;
  final String visitTime;
  final String purpose;
  final String status;
  final DateTime createdAt;
}

@immutable
class AttendanceSummary {
  const AttendanceSummary({
    required this.date,
    required this.presentCount,
    required this.totalResidents,
  });

  factory AttendanceSummary.fromJson(Map<String, dynamic> json) {
    return AttendanceSummary(
      date: parseDateTime(json['date']) ?? DateTime.now(),
      presentCount: (json['present_count'] as num?)?.toInt() ?? 0,
      totalResidents: (json['total_residents'] as num?)?.toInt() ?? 0,
    );
  }

  final DateTime date;
  final int presentCount;
  final int totalResidents;

  double get ratePercent =>
      totalResidents == 0 ? 0 : (presentCount / totalResidents) * 100.0;
}
