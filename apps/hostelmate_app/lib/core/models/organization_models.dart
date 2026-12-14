import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'user_role.dart';

bool parseBool(Object? raw, {bool fallback = false}) {
  if (raw is bool) return raw;
  if (raw is num) return raw != 0;
  if (raw is String) {
    final lower = raw.trim().toLowerCase();
    if (lower == 'true' || lower == '1' || lower == 'yes') return true;
    if (lower == 'false' || lower == '0' || lower == 'no') return false;
  }
  return fallback;
}

DateTime? parseDateTime(Object? raw) {
  if (raw == null) return null;
  if (raw is Timestamp) return raw.toDate();
  if (raw is DateTime) return raw;
  if (raw is String && raw.trim().isNotEmpty) {
    return DateTime.tryParse(raw.trim());
  }
  if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
  return null;
}

@immutable
class Organization {
  const Organization({
    required this.id,
    required this.name,
    required this.code,
    required this.timezone,
    required this.currencyCode,
    required this.currencySymbol,
    required this.createdAt,
  });

  factory Organization.fromJson(Map<String, dynamic> json) {
    return Organization(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      timezone: json['timezone']?.toString() ?? 'UTC',
      currencyCode: json['currency_code']?.toString() ?? 'INR',
      currencySymbol: json['currency_symbol']?.toString() ?? '₹',
      createdAt: parseDateTime(json['created_at']) ?? DateTime.now(),
    );
  }

  final String id;
  final String name;
  final String code;
  final String timezone;
  final String currencyCode;
  final String currencySymbol;
  final DateTime createdAt;
}

@immutable
class Hostel {
  const Hostel({
    required this.id,
    required this.organizationId,
    required this.name,
    required this.code,
    required this.location,
    required this.totalCapacity,
    required this.createdAt,
  });

  factory Hostel.fromJson(Map<String, dynamic> json) {
    return Hostel(
      id: json['id']?.toString() ?? '',
      organizationId: json['organization_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      totalCapacity: (json['total_capacity'] as num?)?.toInt() ?? 0,
      createdAt: parseDateTime(json['created_at']) ?? DateTime.now(),
    );
  }

  final String id;
  final String organizationId;
  final String name;
  final String code;
  final String location;
  final int totalCapacity;
  final DateTime createdAt;
}

@immutable
class HostelBlock {
  const HostelBlock({
    required this.id,
    required this.hostelId,
    required this.name,
    required this.floorsCount,
  });

  factory HostelBlock.fromJson(Map<String, dynamic> json) {
    return HostelBlock(
      id: json['id']?.toString() ?? '',
      hostelId: json['hostel_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      floorsCount: (json['floors_count'] as num?)?.toInt() ?? 1,
    );
  }

  final String id;
  final String hostelId;
  final String name;
  final int floorsCount;
}

@immutable
class Room {
  const Room({
    required this.id,
    required this.hostelId,
    required this.blockId,
    required this.blockName,
    required this.roomNumber,
    required this.floor,
    required this.capacity,
    required this.occupiedCount,
  });

  factory Room.fromJson(Map<String, dynamic> json) {
    return Room(
      id: json['id']?.toString() ?? '',
      hostelId: json['hostel_id']?.toString() ?? '',
      blockId: json['block_id']?.toString() ?? '',
      blockName: json['block_name']?.toString() ?? '',
      roomNumber: json['room_number']?.toString() ?? '',
      floor: (json['floor'] as num?)?.toInt() ?? 1,
      capacity: (json['capacity'] as num?)?.toInt() ?? 0,
      occupiedCount: (json['occupied_count'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String hostelId;
  final String blockId;
  final String blockName;
  final String roomNumber;
  final int floor;
  final int capacity;
  final int occupiedCount;

  int get availableBeds => (capacity - occupiedCount).clamp(0, capacity);
  bool get isFull => capacity > 0 && occupiedCount >= capacity;
  bool get isPartiallyOccupied => occupiedCount > 0 && occupiedCount < capacity;
}

@immutable
class Bed {
  const Bed({
    required this.id,
    required this.roomId,
    required this.bedLabel,
    required this.isOccupied,
  });

  factory Bed.fromJson(Map<String, dynamic> json) {
    return Bed(
      id: json['id']?.toString() ?? '',
      roomId: json['room_id']?.toString() ?? '',
      bedLabel: json['bed_label']?.toString() ?? '',
      isOccupied: parseBool(json['is_occupied']),
    );
  }

  final String id;
  final String roomId;
  final String bedLabel;
  final bool isOccupied;
}

@immutable
class Profile {
  const Profile({
    required this.id,
    required this.email,
    required this.fullName,
    this.phone,
    this.studentRollNo,
    this.program,
    this.batch,
    this.avatarPath,
    this.avatarUrl,
    this.dutyShift,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      phone: json['phone']?.toString(),
      studentRollNo: json['student_roll_no']?.toString(),
      program: json['program']?.toString(),
      batch: json['batch']?.toString(),
      avatarPath: json['avatar_path']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
      dutyShift: json['duty_shift']?.toString(),
    );
  }

  final String id;
  final String email;
  final String fullName;
  final String? phone;
  final String? studentRollNo;
  final String? program;
  final String? batch;
  final String? avatarPath;
  final String? avatarUrl;
  final String? dutyShift;

  String get firstName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'User';
    return trimmed.split(RegExp(r'\s+')).first;
  }
}

@immutable
class Membership {
  const Membership({
    required this.id,
    required this.userId,
    required this.organizationId,
    required this.role,
    required this.status,
    this.memberName,
    this.memberEmail,
    this.hostelId,
    this.hostelName,
    this.blockName,
    this.roomId,
    this.roomNumber,
    this.bedLabel,
    this.organizationName,
    this.currencySymbol = '₹',
    this.adminProvisioned = false,
  });

  factory Membership.fromJson(Map<String, dynamic> json) {
    return Membership(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      organizationId: json['organization_id']?.toString() ?? '',
      role: UserRole.fromDb(json['role']?.toString()),
      status: MembershipStatus.fromDb(json['status']?.toString()),
      memberName: json['member_name']?.toString(),
      memberEmail: json['member_email']?.toString(),
      hostelId: json['hostel_id']?.toString(),
      hostelName: json['hostel_name']?.toString(),
      blockName: json['block_name']?.toString(),
      roomId: json['room_id']?.toString(),
      roomNumber: json['room_number']?.toString(),
      bedLabel: json['bed_label']?.toString(),
      organizationName: json['organization_name']?.toString(),
      currencySymbol: json['currency_symbol']?.toString() ?? '₹',
      adminProvisioned: parseBool(json['admin_provisioned']),
    );
  }

  final String id;
  final String userId;
  final String organizationId;
  final UserRole role;
  final MembershipStatus status;
  final String? memberName;
  final String? memberEmail;
  final String? hostelId;
  final String? hostelName;
  final String? blockName;
  final String? roomId;
  final String? roomNumber;
  final String? bedLabel;
  final String? organizationName;
  final String currencySymbol;
  final bool adminProvisioned;

  String get displayName {
    final name = memberName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    final email = memberEmail?.trim() ?? '';
    if (email.isNotEmpty) return email;
    return userId.substring(0, userId.length.clamp(0, 8));
  }

  String get locationSubtitle {
    final parts = [
      if (hostelName != null && hostelName!.isNotEmpty) hostelName!,
      if (blockName != null && blockName!.isNotEmpty) blockName!,
    ];
    return parts.isEmpty ? 'Campus Residence' : parts.join(', ');
  }
}

@immutable
class EmergencyContact {
  const EmergencyContact({
    required this.id,
    required this.hostelId,
    required this.label,
    required this.roleTitle,
    required this.phoneNumber,
    required this.availability,
  });

  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      id: json['id']?.toString() ?? '',
      hostelId: json['hostel_id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      roleTitle: json['role_title']?.toString() ?? '',
      phoneNumber: json['phone_number']?.toString() ?? '',
      availability: json['availability']?.toString() ?? '',
    );
  }

  final String id;
  final String hostelId;
  final String label;
  final String roleTitle;
  final String phoneNumber;
  final String availability;
}

@immutable
class StaffInvite {
  const StaffInvite({
    required this.id,
    required this.organizationId,
    required this.email,
    required this.role,
    required this.status,
    required this.expiresAt,
    this.hostelId,
  });

  factory StaffInvite.fromJson(Map<String, dynamic> json) {
    return StaffInvite(
      id: json['id']?.toString() ?? '',
      organizationId: json['organization_id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: UserRole.fromDb(json['role']?.toString()),
      status: json['status']?.toString() ?? 'pending',
      expiresAt: parseDateTime(json['expires_at']) ?? DateTime.now(),
      hostelId: json['hostel_id']?.toString(),
    );
  }

  final String id;
  final String organizationId;
  final String email;
  final UserRole role;
  final String status;
  final DateTime expiresAt;
  final String? hostelId;
}
