import 'dart:typed_data';
import '../models/mess_models.dart';
import '../models/operations_models.dart';
import '../models/organization_models.dart';
import '../models/services_community_models.dart';
import '../models/user_role.dart';

abstract interface class AuthRepository {
  Stream<String?> get sessionUserIdStream;
  String? get currentUserId;
  bool get isEmailVerified;
  String? get currentEmail;
  Future<void> restoreSession();
  Future<void> signIn(String email, String password);
  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
  });
  Future<void> sendPasswordReset(String email);
  Future<void> resendEmailVerification(String email);
  Future<String?> handleAuthCallbackUri(Uri uri);
  Future<void> updatePassword(String newPassword);
  Future<void> refreshSession();
  Future<void> signOut();
}

abstract interface class ProfileMembershipRepository {
  Future<Profile?> fetchMyProfile();
  Future<Membership?> fetchActiveMembership();
  Future<void> updateMyProfile({
    required String fullName,
    String? phone,
    String? program,
    String? batch,
    String? studentRollNo,
  });
  Future<String> uploadAvatar(Uint8List bytes, String mimeType);
  Future<void> joinWithHostelCode(String code);
  Future<void> claimBootstrapToken(String rawToken);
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
  });
}

abstract interface class AdminRepository {
  Future<List<Hostel>> fetchHostels(String organizationId);
  Future<List<Room>> fetchRooms(String hostelId);
  Future<List<Membership>> fetchMemberships(String organizationId);
  Future<List<StaffInvite>> fetchStaffInvites(String organizationId);
  Future<List<AuditEvent>> fetchAuditEvents(String organizationId);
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
  });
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
  });
  Future<void> sendMemberPasswordReset({
    required String organizationId,
    required String email,
    String? memberName,
  });
  Future<void> approveMembership(String membershipId);
  Future<void> reviewPendingMembership({
    required String membershipId,
    required bool approve,
  });
  Future<void> assignResidentToRoom({
    required String membershipId,
    required String roomId,
  });
  Future<void> inviteStaff({
    required String organizationId,
    required String email,
    required UserRole role,
    String? hostelId,
  });
  Future<void> updateMemberRole({
    required String membershipId,
    required UserRole role,
    required MembershipStatus status,
    String? hostelId,
  });
  Future<String> generateHostelInviteCode({
    required String organizationId,
    required String hostelId,
    required Duration validFor,
  });
  Future<List<FeeRecord>> fetchOrgFeeRecords(String organizationId);
  Future<void> createFeeRecord({
    required String organizationId,
    required String studentId,
    required String semesterLabel,
    required double amountDue,
    required String currencySymbol,
    required DateTime dueDate,
  });
  Future<void> issueFeeReceipt({
    required String feeRecordId,
    required double amount,
    required String details,
  });
}

abstract interface class OperationsRepository {
  Future<List<RepairRequest>> fetchRepairs({
    String? hostelId,
    bool mineOnly = false,
    bool assignedToMeOnly = false,
  });
  Future<RepairRequest> fetchRepairDetail(String repairId);
  Future<void> createRepairRequest({
    required String hostelId,
    required String roomId,
    required RepairCategory category,
    required RepairPriority priority,
    required String title,
    required String description,
    Uint8List? photoBytes,
    String? photoMimeType,
  });
  Future<void> assignRepair({
    required String repairId,
    required String staffUserId,
    required DateTime dueAt,
    String? remarks,
  });
  Future<void> startRepairWork(String repairId);
  Future<void> resolveRepair({
    required String repairId,
    required String resolutionNotes,
    String? materialsUsed,
    Uint8List? afterPhotoBytes,
    String? afterPhotoMimeType,
  });
  Future<void> submitRepairFeedback({
    required String repairId,
    required int rating,
    required bool reopen,
    String? comment,
  });

  Future<List<LeaveRequest>> fetchLeaveRequests({
    String? hostelId,
    bool mineOnly = false,
  });
  Future<void> applyLeave({
    required String hostelId,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
    required String destination,
    required String contactPhone,
    String? studentNote,
  });
  Future<void> decideLeave({
    required String leaveId,
    required bool approve,
    String? decisionReason,
  });
  Future<void> cancelLeave(String leaveId);
  Future<GatePass?> fetchActiveGatePass();
  Future<List<GatePass>> fetchHostelGatePasses(String hostelId);
  Future<void> revokeGatePass(String gatePassId);
  Future<Map<String, dynamic>> verifyGatePassQr(String qrToken);

  Future<List<VisitorRecord>> fetchVisitors({
    String? hostelId,
    bool mineOnly = false,
  });
  Future<void> createVisitorRequest({
    required String hostelId,
    required String visitorName,
    required String relationship,
    required DateTime visitDate,
    required String visitTime,
    required String purpose,
  });
  Future<void> reviewVisitor({
    required String visitorId,
    required String status,
  });
  Future<AttendanceSummary?> fetchTodayAttendance(String hostelId);
  Future<void> markAttendance({
    required String hostelId,
    required String studentId,
    required String status,
  });
}

abstract interface class MessRepository {
  Future<List<MealSchedule>> fetchMealSchedules({
    required String hostelId,
    required DateTime date,
  });
  Future<void> toggleMealBooking({required MealSchedule schedule});
  Future<void> submitMealFeedback({
    required String scheduleId,
    required int rating,
    required List<String> tags,
    String? comment,
  });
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
  });
  Future<List<StockItem>> fetchStockItems(String hostelId);
  Future<void> addOrAdjustStock({
    required String hostelId,
    String? itemId,
    required String name,
    required StockCategory category,
    required double deltaQuantity,
    required String unit,
    required double lowStockThreshold,
  });
  Future<List<WasteLog>> fetchWasteLogs(String hostelId);
  Future<void> recordWaste({
    required String hostelId,
    required DateTime serviceDate,
    required MealType mealType,
    required int platesWasted,
    required double weightKg,
    String? notes,
  });
  Future<MealForecastResult> fetchForecast({
    required String hostelId,
    required MealType mealType,
  });
  Future<void> recordMealCheckIn({
    required String scheduleId,
    required String studentUserId,
  });
}

abstract interface class ServicesCommunityRepository {
  Future<List<LaundryOrder>> fetchLaundryOrders();
  Future<List<LaundryOrder>> fetchHostelLaundry(String hostelId);
  Future<void> advanceLaundryOrder(String orderId, LaundryStage current);
  Future<void> createLaundryOrder({
    required String hostelId,
    required int clothesCount,
    Map<String, int> itemsBreakdown = const {},
    Uint8List? photoBytes,
    String? photoMimeType,
    String? pickupWindow,
    String? notes,
  });
  Future<List<FeeRecord>> fetchFeeRecords();
  Future<List<FeeReceipt>> fetchFeeReceipts();
  Future<List<Notice>> fetchNotices(String hostelId);
  Future<void> publishNotice({
    required String hostelId,
    required String title,
    required String body,
    required String category,
  });
  Future<List<NotificationItem>> fetchNotifications();
  Stream<NotificationItem> subscribeNotifications();
  Future<void> markNotificationRead(String notificationId);

  Future<List<CommunityPost>> fetchCommunityPosts(String organizationId);
  Future<void> createCommunityPost({
    required String organizationId,
    required String kind,
    required String title,
    required String body,
    List<String> pollOptions = const [],
  });
  Future<void> votePoll({required String postId, required int optionIndex});

  Future<List<MarketplaceListing>> fetchMarketplaceListings(
    String organizationId,
  );
  Future<void> setMarketplaceBookmark(String listingId, bool saved);
  Future<void> createMarketplaceListing({
    required String organizationId,
    required String title,
    required String description,
    required String category,
    required double price,
    Uint8List? photoBytes,
    String? photoMimeType,
  });

  Future<List<LostFoundItem>> fetchLostFoundItems(String organizationId);
  Future<void> resolveLostFoundItem(String itemId);
  Future<void> reportLostFoundItem({
    required String organizationId,
    required String kind,
    required String title,
    required String locationText,
    required String description,
    Uint8List? photoBytes,
    String? photoMimeType,
  });

  Future<List<SharedExpense>> fetchSharedExpenses(String roomId);
  Future<List<Settlement>> fetchSettlements(String roomId);
  Future<void> createSharedExpense({
    required String roomId,
    required String title,
    required String category,
    required double totalAmount,
    required int memberCount,
  });
  Future<void> recordSettlement({required String expenseId});

  Future<List<EmergencyContact>> fetchEmergencyContacts(String hostelId);
  Future<List<EmergencyAlert>> fetchEmergencyAlerts(
    String hostelId, {
    bool mineOnly = false,
  });
  Future<EmergencyAlert> triggerEmergencyAlert({
    required String hostelId,
    required String roomLabel,
    required bool includeRoomLocation,
  });
  Future<void> acknowledgeEmergencyAlert(String alertId);
}
