import 'dart:async';
import 'dart:typed_data';
import 'package:hostelmate_app/core/models/mess_models.dart';
import 'package:hostelmate_app/core/models/operations_models.dart';
import 'package:hostelmate_app/core/models/organization_models.dart';
import 'package:hostelmate_app/core/models/services_community_models.dart';
import 'package:hostelmate_app/core/models/user_role.dart';
import 'package:hostelmate_app/core/repositories/hostelmate_repositories.dart';
import 'package:hostelmate_app/core/services/image_compression_service.dart';

/// Isolated test-only repository doubles. Never shipped in production `lib/`.
class TestAuthRepository implements AuthRepository {
  TestAuthRepository({
    String? initialUserId,
    this._emailVerified = true,
    this._email,
  }) : _userId = initialUserId;

  final _controller = StreamController<String?>.broadcast();
  String? _userId;
  bool _emailVerified;
  String? _email;

  @override
  Stream<String?> get sessionUserIdStream => _controller.stream;

  @override
  String? get currentUserId => _userId;

  @override
  bool get isEmailVerified => _emailVerified;

  @override
  String? get currentEmail => _email;

  @override
  Future<void> restoreSession() async {}

  @override
  Future<void> signIn(String email, String password) async {
    _userId = 'test-user-1';
    _email = email;
    _emailVerified = true;
    _controller.add(_userId);
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    _userId = 'test-user-new';
    _email = email;
    _emailVerified = false;
    _controller.add(_userId);
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> resendEmailVerification(String email) async {}

  @override
  Future<String?> handleAuthCallbackUri(Uri uri) async => null;

  @override
  Future<void> updatePassword(String newPassword) async {}

  @override
  Future<void> refreshSession() async {}

  @override
  Future<void> signOut() async {
    _userId = null;
    _controller.add(null);
  }

  void dispose() => _controller.close();
}

class TestProfileMembershipRepository implements ProfileMembershipRepository {
  TestProfileMembershipRepository({this.profile, this.membership});

  Profile? profile;
  Membership? membership;

  @override
  Future<Profile?> fetchMyProfile() async => profile;

  @override
  Future<Membership?> fetchActiveMembership() async => membership;

  @override
  Future<void> updateMyProfile({
    required String fullName,
    String? phone,
    String? program,
    String? batch,
    String? studentRollNo,
  }) async {
    if (profile != null) {
      profile = Profile(
        id: profile!.id,
        email: profile!.email,
        fullName: fullName,
        phone: phone ?? profile!.phone,
        program: program ?? profile!.program,
        batch: batch ?? profile!.batch,
        studentRollNo: studentRollNo ?? profile!.studentRollNo,
      );
    }
  }

  @override
  Future<String> uploadAvatar(Uint8List bytes, String mimeType) async =>
      'test://avatar';

  @override
  Future<void> joinWithHostelCode(String code) async {
    membership = Membership(
      id: 'm-pending',
      userId: profile?.id ?? 'test-user-1',
      organizationId: 'org-1',
      role: UserRole.student,
      status: MembershipStatus.pending,
    );
  }

  @override
  Future<void> claimBootstrapToken(String rawToken) async {}

  @override
  Future<void> bootstrapOrganization({
    required String name,
    required String code,
    required String timezone,
    required String currencyCode,
    required String currencySymbol,
    required String firstHostelName,
    required String firstHostelCode,
    required String firstHostelLocation,
    required String firstBlockName,
    required int floorCount,
    required int roomsPerFloor,
    required int bedsPerRoom,
    required String wardenPhone,
    required String officePhone,
  }) async {}
}

class TestAdminRepository implements AdminRepository {
  TestAdminRepository({
    this.hostels = const [],
    this.rooms = const [],
    this.memberships = const [],
  });

  List<Hostel> hostels;
  List<Room> rooms;
  List<Membership> memberships;
  List<AuditEvent> auditEvents = const [];
  final List<String> passwordResetEmails = [];

  @override
  Future<List<Hostel>> fetchHostels(String organizationId) async => hostels;

  @override
  Future<List<Room>> fetchRooms(String hostelId) async =>
      rooms.where((r) => r.hostelId == hostelId).toList();

  @override
  Future<List<Membership>> fetchMemberships(String organizationId) async =>
      memberships;

  @override
  Future<List<StaffInvite>> fetchStaffInvites(String organizationId) async =>
      const [];

  @override
  Future<List<AuditEvent>> fetchAuditEvents(String organizationId) async =>
      auditEvents;

  @override
  Future<Hostel> createHostel({
    required String organizationId,
    required String name,
    required String code,
    required String location,
    required String firstBlockName,
    required int floorCount,
    required int roomsPerFloor,
    required int bedsPerRoom,
    String? wardenPhone,
    String? officePhone,
  }) async {
    final hostelId = 'h-${hostels.length + 1}';
    final totalCapacity = floorCount * roomsPerFloor * bedsPerRoom;
    final created = Hostel(
      id: hostelId,
      organizationId: organizationId,
      name: name.trim(),
      code: code.trim().toUpperCase(),
      location: location.trim(),
      totalCapacity: totalCapacity,
      createdAt: DateTime.now(),
    );
    hostels = [...hostels, created];
    final blockName = firstBlockName.trim().isEmpty
        ? 'Block A'
        : firstBlockName.trim();
    final newRooms = <Room>[];
    for (var f = 1; f <= floorCount; f++) {
      for (var r = 1; r <= roomsPerFloor; r++) {
        newRooms.add(
          Room(
            id: '$hostelId-r-$f-$r',
            hostelId: hostelId,
            blockId: '$hostelId-b-1',
            blockName: blockName,
            roomNumber:
                '${blockName[0].toUpperCase()}-$f${r.toString().padLeft(2, '0')}',
            floor: f,
            capacity: bedsPerRoom,
            occupiedCount: 0,
          ),
        );
      }
    }
    rooms = [...rooms, ...newRooms];
    return created;
  }

  @override
  Future<Membership> createMemberAccount({
    required String organizationId,
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
    String? hostelId,
    String? roomId,
    String? phone,
    String? studentRollNo,
    bool sendVerificationEmail = true,
  }) async {
    final uid = 'u-${memberships.length + 1}';
    Hostel? hostel;
    if (hostelId != null && hostelId.isNotEmpty) {
      for (final h in hostels) {
        if (h.id == hostelId) {
          hostel = h;
          break;
        }
      }
    }
    Room? assignedRoom;
    if (roomId != null && roomId.isNotEmpty) {
      for (final r in rooms) {
        if (r.id == roomId) {
          assignedRoom = r;
          break;
        }
      }
    }
    final created = Membership(
      id: uid,
      userId: uid,
      organizationId: organizationId,
      role: role,
      status: MembershipStatus.active,
      memberName: fullName.trim(),
      memberEmail: email.trim().toLowerCase(),
      hostelId: hostel?.id ?? hostelId,
      hostelName: hostel?.name,
      blockName: assignedRoom?.blockName,
      roomId: assignedRoom?.id,
      roomNumber: assignedRoom?.roomNumber,
      bedLabel: assignedRoom == null
          ? null
          : 'Bed ${assignedRoom.occupiedCount + 1}',
      adminProvisioned: true,
    );
    memberships = [created, ...memberships];
    if (assignedRoom != null) {
      rooms = [
        for (final r in rooms)
          if (r.id == assignedRoom.id)
            Room(
              id: r.id,
              hostelId: r.hostelId,
              blockId: r.blockId,
              blockName: r.blockName,
              roomNumber: r.roomNumber,
              floor: r.floor,
              capacity: r.capacity,
              occupiedCount: r.occupiedCount + 1,
            )
          else
            r,
      ];
    }
    return created;
  }

  @override
  Future<void> sendMemberPasswordReset({
    required String organizationId,
    required String email,
    String? memberName,
  }) async {
    passwordResetEmails.add(email.trim().toLowerCase());
  }

  @override
  Future<void> approveMembership(String membershipId) =>
      reviewPendingMembership(membershipId: membershipId, approve: true);

  @override
  Future<void> reviewPendingMembership({
    required String membershipId,
    required bool approve,
  }) async {
    memberships = [
      for (final m in memberships)
        if (m.id == membershipId)
          Membership(
            id: m.id,
            userId: m.userId,
            organizationId: m.organizationId,
            role: m.role,
            status: approve
                ? MembershipStatus.active
                : MembershipStatus.revoked,
            memberName: m.memberName,
            memberEmail: m.memberEmail,
            hostelId: m.hostelId,
            hostelName: m.hostelName,
            blockName: m.blockName,
            roomId: m.roomId,
            roomNumber: m.roomNumber,
            bedLabel: m.bedLabel,
            organizationName: m.organizationName,
            currencySymbol: m.currencySymbol,
          )
        else
          m,
    ];
  }

  @override
  Future<void> assignResidentToRoom({
    required String membershipId,
    required String roomId,
  }) async {
    final mIdx = memberships.indexWhere((m) => m.id == membershipId);
    final rIdx = rooms.indexWhere((r) => r.id == roomId);
    if (mIdx < 0 || rIdx < 0) return;
    final member = memberships[mIdx];
    final targetRoom = rooms[rIdx];
    if (member.roomId == roomId) return;
    if (targetRoom.occupiedCount >= targetRoom.capacity) {
      throw Exception('Selected room is already full.');
    }

    Hostel? targetHostel;
    for (final h in hostels) {
      if (h.id == targetRoom.hostelId) {
        targetHostel = h;
        break;
      }
    }

    rooms = [
      for (final r in rooms)
        if (r.id == member.roomId)
          Room(
            id: r.id,
            hostelId: r.hostelId,
            blockId: r.blockId,
            blockName: r.blockName,
            roomNumber: r.roomNumber,
            floor: r.floor,
            capacity: r.capacity,
            occupiedCount: (r.occupiedCount - 1).clamp(0, 999),
          )
        else if (r.id == targetRoom.id)
          Room(
            id: r.id,
            hostelId: r.hostelId,
            blockId: r.blockId,
            blockName: r.blockName,
            roomNumber: r.roomNumber,
            floor: r.floor,
            capacity: r.capacity,
            occupiedCount: r.occupiedCount + 1,
          )
        else
          r,
    ];

    final nextOcc = targetRoom.occupiedCount + 1;
    memberships = [
      for (final m in memberships)
        if (m.id == membershipId)
          Membership(
            id: m.id,
            userId: m.userId,
            organizationId: m.organizationId,
            role: m.role,
            status: m.status,
            memberName: m.memberName,
            memberEmail: m.memberEmail,
            hostelId: targetRoom.hostelId,
            hostelName: targetHostel?.name ?? m.hostelName,
            blockName: targetRoom.blockName,
            roomId: targetRoom.id,
            roomNumber: targetRoom.roomNumber,
            bedLabel: 'Bed $nextOcc',
            organizationName: m.organizationName,
            currencySymbol: m.currencySymbol,
            adminProvisioned: m.adminProvisioned,
          )
        else
          m,
    ];
  }

  @override
  Future<void> inviteStaff({
    required String organizationId,
    required String email,
    required UserRole role,
    String? hostelId,
  }) async {}

  @override
  Future<void> updateMemberRole({
    required String membershipId,
    required UserRole role,
    required MembershipStatus status,
    String? hostelId,
  }) async {
    Hostel? hostel;
    if (hostelId != null && hostelId.isNotEmpty) {
      for (final h in hostels) {
        if (h.id == hostelId) {
          hostel = h;
          break;
        }
      }
    }
    final existing = memberships.firstWhere((m) => m.id == membershipId);
    final shouldVacate =
        existing.roomId != null &&
        existing.roomId!.isNotEmpty &&
        (role != UserRole.student ||
            status == MembershipStatus.suspended ||
            status == MembershipStatus.revoked ||
            (hostelId != null && hostelId != (existing.hostelId ?? '')));
    if (shouldVacate) {
      rooms = [
        for (final r in rooms)
          if (r.id == existing.roomId)
            Room(
              id: r.id,
              hostelId: r.hostelId,
              blockId: r.blockId,
              blockName: r.blockName,
              roomNumber: r.roomNumber,
              floor: r.floor,
              capacity: r.capacity,
              occupiedCount: (r.occupiedCount - 1).clamp(0, 999),
            )
          else
            r,
      ];
    }
    memberships = [
      for (final m in memberships)
        if (m.id == membershipId)
          Membership(
            id: m.id,
            userId: m.userId,
            organizationId: m.organizationId,
            role: role,
            status: status,
            memberName: m.memberName,
            memberEmail: m.memberEmail,
            hostelId: hostelId == null
                ? m.hostelId
                : (hostelId.isEmpty ? null : hostelId),
            hostelName: hostelId == null
                ? m.hostelName
                : (hostelId.isEmpty ? null : hostel?.name),
            blockName: shouldVacate ? null : m.blockName,
            roomId: shouldVacate ? null : m.roomId,
            roomNumber: shouldVacate ? null : m.roomNumber,
            bedLabel: shouldVacate ? null : m.bedLabel,
            organizationName: m.organizationName,
            currencySymbol: m.currencySymbol,
            adminProvisioned: m.adminProvisioned,
          )
        else
          m,
    ];
  }

  @override
  Future<String> generateHostelInviteCode({
    required String organizationId,
    required String hostelId,
    required Duration validFor,
  }) async => 'TESTCODE99';

  @override
  Future<List<FeeRecord>> fetchOrgFeeRecords(String organizationId) async =>
      const [];

  @override
  Future<void> createFeeRecord({
    required String organizationId,
    required String studentId,
    required String semesterLabel,
    required double amountDue,
    required String currencySymbol,
    required DateTime dueDate,
  }) async {}

  @override
  Future<void> issueFeeReceipt({
    required String feeRecordId,
    required double amount,
    required String details,
  }) async {}
}

class TestOperationsRepository implements OperationsRepository {
  TestOperationsRepository({
    this.repairs = const [],
    this.leaves = const [],
    this.gatePass,
    this.visitors = const [],
    this.attendance,
  });

  List<RepairRequest> repairs;
  List<LeaveRequest> leaves;
  GatePass? gatePass;
  List<VisitorRecord> visitors;
  AttendanceSummary? attendance;
  String? lastFetchRepairsHostelId;
  bool? lastFetchRepairsMineOnly;
  bool? lastFetchRepairsAssignedToMeOnly;

  @override
  Future<List<RepairRequest>> fetchRepairs({
    String? hostelId,
    bool mineOnly = false,
    bool assignedToMeOnly = false,
  }) async {
    lastFetchRepairsHostelId = hostelId;
    lastFetchRepairsMineOnly = mineOnly;
    lastFetchRepairsAssignedToMeOnly = assignedToMeOnly;
    return repairs;
  }

  @override
  Future<RepairRequest> fetchRepairDetail(String repairId) async =>
      repairs.firstWhere((r) => r.id == repairId);

  @override
  Future<void> createRepairRequest({
    required String hostelId,
    required String roomId,
    required RepairCategory category,
    required RepairPriority priority,
    required String title,
    required String description,
    Uint8List? photoBytes,
    String? photoMimeType,
  }) async {
    repairs = [
      ...repairs,
      RepairRequest(
        id: 'rep-${repairs.length + 1}',
        ticketNumber: 1000 + repairs.length + 1,
        hostelId: hostelId,
        roomId: roomId,
        roomLabel: 'T-101',
        blockLabel: 'Block T',
        category: category,
        priority: priority,
        status: RepairStatus.open,
        title: title,
        description: description,
        createdAt: DateTime.now(),
      ),
    ];
  }

  @override
  Future<void> assignRepair({
    required String repairId,
    required String staffUserId,
    required DateTime dueAt,
    String? remarks,
  }) async {}

  @override
  Future<void> startRepairWork(String repairId) async {}

  @override
  Future<void> resolveRepair({
    required String repairId,
    required String resolutionNotes,
    String? materialsUsed,
    Uint8List? afterPhotoBytes,
    String? afterPhotoMimeType,
  }) async {}

  @override
  Future<void> submitRepairFeedback({
    required String repairId,
    required int rating,
    required bool reopen,
    String? comment,
  }) async {}

  @override
  Future<List<LeaveRequest>> fetchLeaveRequests({
    String? hostelId,
    bool mineOnly = false,
  }) async => leaves;

  @override
  Future<void> applyLeave({
    required String hostelId,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
    required String destination,
    required String contactPhone,
    String? studentNote,
  }) async {}

  @override
  Future<void> decideLeave({
    required String leaveId,
    required bool approve,
    String? decisionReason,
  }) async {}

  @override
  Future<void> cancelLeave(String leaveId) async {}

  @override
  Future<GatePass?> fetchActiveGatePass() async => gatePass;

  @override
  Future<List<GatePass>> fetchHostelGatePasses(String hostelId) async =>
      gatePass == null ? const [] : [gatePass!];

  @override
  Future<void> revokeGatePass(String gatePassId) async {}

  @override
  Future<Map<String, dynamic>> verifyGatePassQr(String qrToken) async => {
    'valid': true,
    'token': qrToken,
  };

  @override
  Future<List<VisitorRecord>> fetchVisitors({
    String? hostelId,
    bool mineOnly = false,
  }) async => visitors;

  @override
  Future<void> createVisitorRequest({
    required String hostelId,
    required String visitorName,
    required String relationship,
    required DateTime visitDate,
    required String visitTime,
    required String purpose,
  }) async {}

  @override
  Future<void> reviewVisitor({
    required String visitorId,
    required String status,
  }) async {}

  @override
  Future<AttendanceSummary?> fetchTodayAttendance(String hostelId) async =>
      attendance;

  @override
  Future<void> markAttendance({
    required String hostelId,
    required String studentId,
    required String status,
  }) async {}
}

class TestMessRepository implements MessRepository {
  TestMessRepository({
    this.schedules = const [],
    this.stock = const [],
    this.waste = const [],
    MealForecastResult? forecast,
  }) : forecast = forecast ?? MealForecastResult.insufficientHistory();

  List<MealSchedule> schedules;
  List<StockItem> stock;
  List<WasteLog> waste;
  MealForecastResult forecast;

  @override
  Future<List<MealSchedule>> fetchMealSchedules({
    required String hostelId,
    required DateTime date,
  }) async => schedules;

  @override
  Future<void> toggleMealBooking({required MealSchedule schedule}) async {}

  @override
  Future<void> submitMealFeedback({
    required String scheduleId,
    required int rating,
    required List<String> tags,
    String? comment,
  }) async {}

  @override
  Future<void> upsertMealSchedule({
    required String hostelId,
    required DateTime serviceDate,
    required MealType mealType,
    required List<String> items,
    required String startTime,
    required String endTime,
    String? imageUrl,
    Map<String, String> itemPhotos = const {},
    DateTime? bookingCutoffAt,
  }) async {
    final dateKey = serviceDate.toIso8601String().split('T').first;
    final id = '${hostelId}_${dateKey}_${mealType.dbValue}';
    final existingIdx = schedules.indexWhere(
      (s) =>
          s.id == id ||
          (s.hostelId == hostelId &&
              s.mealType == mealType &&
              s.serviceDate.toIso8601String().split('T').first == dateKey),
    );
    final existing = existingIdx >= 0 ? schedules[existingIdx] : null;
    final cutoff =
        bookingCutoffAt ??
        DateTime(serviceDate.year, serviceDate.month, serviceDate.day, 23, 59);
    final cleanedPhotos = <String, String>{
      for (final entry in itemPhotos.entries)
        if (entry.key.trim().isNotEmpty && entry.value.trim().isNotEmpty)
          entry.key.trim(): entry.value.trim(),
    };
    final effectiveImageUrl = imageUrl == null
        ? existing?.imageUrl
        : (imageUrl.trim().isEmpty ? null : imageUrl.trim());
    final updated = MealSchedule.fromJson({
      'id': existing?.id ?? id,
      'hostel_id': hostelId,
      'service_date': dateKey,
      'meal_type': mealType.dbValue,
      'items': List<String>.from(items),
      'start_time': startTime.trim(),
      'end_time': endTime.trim(),
      'booking_cutoff_at': cutoff.toIso8601String(),
      'image_url': ?effectiveImageUrl,
      'item_photos': cleanedPhotos,
      'is_booked_by_me': existing?.isBookedByMe ?? false,
      if (existing?.myBookingId != null) 'my_booking_id': existing!.myBookingId,
      'confirmed_bookings_count': existing?.confirmedBookingsCount ?? 0,
    });
    if (existingIdx >= 0) {
      schedules = [
        for (var i = 0; i < schedules.length; i++)
          if (i == existingIdx) updated else schedules[i],
      ];
    } else {
      schedules = [...schedules, updated];
    }
  }

  @override
  Future<List<StockItem>> fetchStockItems(String hostelId) async => stock;

  @override
  Future<void> addOrAdjustStock({
    required String hostelId,
    String? itemId,
    required String name,
    required StockCategory category,
    required double deltaQuantity,
    required String unit,
    required double lowStockThreshold,
  }) async {}

  @override
  Future<List<WasteLog>> fetchWasteLogs(String hostelId) async => waste;

  @override
  Future<void> recordWaste({
    required String hostelId,
    required DateTime serviceDate,
    required MealType mealType,
    required int platesWasted,
    required double weightKg,
    String? notes,
  }) async {}

  @override
  Future<MealForecastResult> fetchForecast({
    required String hostelId,
    required MealType mealType,
  }) async => forecast;

  @override
  Future<void> recordMealCheckIn({
    required String scheduleId,
    required String studentUserId,
  }) async {}
}

class TestServicesCommunityRepository implements ServicesCommunityRepository {
  TestServicesCommunityRepository({
    this.laundry = const [],
    this.fees = const [],
    this.receipts = const [],
    this.notices = const [],
    this.notifications = const [],
    this.posts = const [],
    this.listings = const [],
    this.lostFound = const [],
    this.expenses = const [],
    this.settlements = const [],
    this.contacts = const [],
    this.alerts = const [],
  });

  List<LaundryOrder> laundry;
  List<FeeRecord> fees;
  List<FeeReceipt> receipts;
  List<Notice> notices;
  List<NotificationItem> notifications;
  List<CommunityPost> posts;
  List<MarketplaceListing> listings;
  List<LostFoundItem> lostFound;
  List<SharedExpense> expenses;
  List<Settlement> settlements;
  List<EmergencyContact> contacts;
  List<EmergencyAlert> alerts;
  bool? lastFetchAlertsMineOnly;

  @override
  Future<List<LaundryOrder>> fetchLaundryOrders() async => laundry;

  @override
  Future<List<LaundryOrder>> fetchHostelLaundry(String hostelId) async =>
      laundry;

  @override
  Future<void> advanceLaundryOrder(String orderId, LaundryStage current) async {
    final nextIndex = current.index + 1;
    if (nextIndex >= LaundryStage.values.length) return;
    laundry = [
      for (final o in laundry)
        if (o.id == orderId && o.stage == current)
          LaundryOrder(
            id: o.id,
            orderCode: o.orderCode,
            clothesCount: o.clothesCount,
            stage: LaundryStage.values[nextIndex],
            placedAt: o.placedAt,
            pickupWindow: o.pickupWindow,
            notes: o.notes,
            itemsBreakdown: o.itemsBreakdown,
            photoUrl: o.photoUrl,
          )
        else
          o,
    ];
  }

  @override
  Future<void> createLaundryOrder({
    required String hostelId,
    required int clothesCount,
    Map<String, int> itemsBreakdown = const {},
    Uint8List? photoBytes,
    String? photoMimeType,
    String? pickupWindow,
    String? notes,
  }) async {
    final filteredBreakdown = <String, int>{
      for (final entry in itemsBreakdown.entries)
        if (entry.key.trim().isNotEmpty && entry.value > 0)
          entry.key.trim(): entry.value,
    };
    final effectiveCount = clothesCount > 0
        ? clothesCount
        : filteredBreakdown.values.fold<int>(0, (a, b) => a + b);
    String? photoUrl;
    if (photoBytes != null && photoBytes.isNotEmpty) {
      photoUrl = const ImageCompressionService().compressToDataUri(photoBytes);
    }
    laundry = [
      LaundryOrder(
        id: 'lnd-${laundry.length + 1}',
        orderCode: 'LND-TEST${laundry.length + 1}',
        clothesCount: effectiveCount,
        stage: LaundryStage.pickedUp,
        placedAt: DateTime.now(),
        pickupWindow: pickupWindow?.trim().isNotEmpty == true
            ? pickupWindow!.trim()
            : null,
        notes: notes?.trim().isNotEmpty == true ? notes!.trim() : null,
        itemsBreakdown: Map<String, int>.unmodifiable(filteredBreakdown),
        photoUrl: photoUrl,
      ),
      ...laundry,
    ];
  }

  @override
  Future<List<FeeRecord>> fetchFeeRecords() async => fees;

  @override
  Future<List<FeeReceipt>> fetchFeeReceipts() async => receipts;

  @override
  Future<List<Notice>> fetchNotices(String hostelId) async => notices;

  @override
  Future<void> publishNotice({
    required String hostelId,
    required String title,
    required String body,
    required String category,
  }) async {}

  @override
  Future<List<NotificationItem>> fetchNotifications() async => notifications;

  @override
  Stream<NotificationItem> subscribeNotifications() => const Stream.empty();

  @override
  Future<void> markNotificationRead(String notificationId) async {}

  @override
  Future<List<CommunityPost>> fetchCommunityPosts(
    String organizationId,
  ) async => posts;

  @override
  Future<void> createCommunityPost({
    required String organizationId,
    required String kind,
    required String title,
    required String body,
    List<String> pollOptions = const [],
  }) async {}

  @override
  Future<void> votePoll({
    required String postId,
    required int optionIndex,
  }) async {}

  @override
  Future<List<MarketplaceListing>> fetchMarketplaceListings(
    String organizationId,
  ) async => listings;

  @override
  Future<void> setMarketplaceBookmark(String listingId, bool saved) async {
    listings = [
      for (final l in listings)
        if (l.id == listingId)
          MarketplaceListing(
            id: l.id,
            sellerId: l.sellerId,
            title: l.title,
            description: l.description,
            category: l.category,
            price: l.price,
            currencySymbol: l.currencySymbol,
            status: l.status,
            createdAt: l.createdAt,
            imageUrl: l.imageUrl,
            isSaved: saved,
          )
        else
          l,
    ];
  }

  @override
  Future<void> createMarketplaceListing({
    required String organizationId,
    required String title,
    required String description,
    required String category,
    required double price,
    Uint8List? photoBytes,
    String? photoMimeType,
  }) async {}

  @override
  Future<List<LostFoundItem>> fetchLostFoundItems(
    String organizationId,
  ) async => lostFound;

  @override
  Future<void> resolveLostFoundItem(String itemId) async {
    lostFound = [
      for (final item in lostFound)
        if (item.id == itemId)
          LostFoundItem(
            id: item.id,
            reporterId: item.reporterId,
            kind: item.kind,
            title: item.title,
            locationText: item.locationText,
            description: item.description,
            status: 'resolved',
            createdAt: item.createdAt,
            imageUrl: item.imageUrl,
          )
        else
          item,
    ];
  }

  @override
  Future<void> reportLostFoundItem({
    required String organizationId,
    required String kind,
    required String title,
    required String locationText,
    required String description,
    Uint8List? photoBytes,
    String? photoMimeType,
  }) async {}

  @override
  Future<List<SharedExpense>> fetchSharedExpenses(String roomId) async =>
      expenses;

  @override
  Future<List<Settlement>> fetchSettlements(String roomId) async => settlements;

  @override
  Future<void> createSharedExpense({
    required String roomId,
    required String title,
    required String category,
    required double totalAmount,
    required int memberCount,
  }) async {}

  @override
  Future<void> recordSettlement({required String expenseId}) async {
    final idx = expenses.indexWhere((e) => e.id == expenseId);
    if (idx < 0) return;
    final exp = expenses[idx];
    if (exp.isSettled) return;
    expenses = [
      for (final e in expenses)
        if (e.id == expenseId)
          SharedExpense(
            id: e.id,
            title: e.title,
            category: e.category,
            totalAmount: e.totalAmount,
            memberCount: e.memberCount,
            perPersonShare: e.perPersonShare,
            currencySymbol: e.currencySymbol,
            createdAt: e.createdAt,
            isSettled: true,
            createdBy: e.createdBy,
          )
        else
          e,
    ];
    settlements = [
      Settlement(
        id: expenseId,
        summaryText: exp.title,
        amount: exp.totalAmount,
        currencySymbol: exp.currencySymbol,
        settledAt: DateTime.now(),
      ),
      ...settlements,
    ];
  }

  @override
  Future<List<EmergencyContact>> fetchEmergencyContacts(
    String hostelId,
  ) async => contacts;

  @override
  Future<List<EmergencyAlert>> fetchEmergencyAlerts(
    String hostelId, {
    bool mineOnly = false,
  }) async {
    lastFetchAlertsMineOnly = mineOnly;
    return alerts;
  }

  @override
  Future<EmergencyAlert> triggerEmergencyAlert({
    required String hostelId,
    required String roomLabel,
    required bool includeRoomLocation,
  }) async {
    return EmergencyAlert(
      id: 'alert-1',
      hostelId: hostelId,
      senderName: 'Test Resident',
      roomLabel: roomLabel,
      includeRoomLocation: includeRoomLocation,
      status: 'submitted',
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<void> acknowledgeEmergencyAlert(String alertId) async {}
}
