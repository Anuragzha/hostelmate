import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hostelmate_app/config/app_config.dart';
import 'package:hostelmate_app/core/models/mess_models.dart';
import 'package:hostelmate_app/core/models/operations_models.dart';
import 'package:hostelmate_app/core/models/organization_models.dart';
import 'package:hostelmate_app/core/models/services_community_models.dart';
import 'package:hostelmate_app/core/models/user_role.dart';
import 'package:hostelmate_app/core/providers/app_providers.dart';
import 'package:hostelmate_app/main.dart';
import 'package:hostelmate_app/routing/app_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';

import 'fakes/in_memory_repositories.dart';

Future<void> _loadBundledInterFonts() async {
  final fontLoader = FontLoader('packages/hostelmate_design_system/Inter');
  for (final name in [
    'Inter-Regular.ttf',
    'Inter-Medium.ttf',
    'Inter-SemiBold.ttf',
    'Inter-Bold.ttf',
  ]) {
    final file = File(
      '../../packages/hostelmate_design_system/assets/fonts/$name',
    );
    if (await file.exists()) {
      final bytes = await file.readAsBytes();
      fontLoader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
  }
  await fontLoader.load();
}

Future<void> _precacheAllCatalogAndWelcome(
  WidgetTester tester,
  BuildContext ctx, [
  List<String?> extraDataUrls = const [],
]) async {
  await tester.runAsync(() async {
    await precacheImage(const AssetImage(HmAssets.campusWelcome), ctx);
    for (final item in HmCatalogAssets.all) {
      await precacheImage(AssetImage(item.assetPath), ctx);
    }
    for (final raw in extraDataUrls) {
      if (raw != null && raw.startsWith('data:image/')) {
        final comma = raw.indexOf(',');
        if (comma > 0) {
          final bytes = base64Decode(raw.substring(comma + 1));
          await precacheImage(MemoryImage(bytes), ctx);
        }
      }
    }
  });
}

Future<void> _saveMobileScreenshot(WidgetTester tester, String filename) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 60)),
  );
  await tester.pumpAndSettle();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byType(RepaintBoundary).first,
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData != null) {
      final file = File('../../screenshots/$filename');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(byteData.buffer.asUint8List());
    }
  });
}

AppConfig _testConfig() => const AppConfig(
  firebaseApiKey: 'test-api-key',
  firebaseAppId: 'test-app-id',
  firebaseMessagingSenderId: '123456789',
  firebaseProjectId: 'test-project-id',
  firebaseAuthDomain: 'test-project-id.firebaseapp.com',
  firebaseStorageBucket: 'test-project-id.firebasestorage.app',
  firebaseMeasurementId: '',
  firebaseWebVapidKey: '',
  mealForecastUrl: '',
  appEnv: 'test',
);

void main() {
  testWidgets(
    'Capture mobile 390x844 report screenshots from live Firestore snapshot',
    (tester) async {
      final snapPath = Platform.environment['HM_SNAPSHOT_PATH'] ?? '';
      if (snapPath.isEmpty || !File(snapPath).existsSync()) {
        // Skipped during standard CI/unit runs when no live snapshot file is passed.
        return;
      }

      final snap =
          jsonDecode(File(snapPath).readAsStringSync()) as Map<String, dynamic>;
      final stu = snap['student'] as Map<String, dynamic>;

      await tester.runAsync(_loadBundledInterFonts);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;

      // Build shared repositories from live Firestore snapshot
      final meals = (snap['meals'] as List<dynamic>)
          .map(
            (e) => MealSchedule.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
      final stock = (snap['stock'] as List<dynamic>)
          .map((e) => StockItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final waste = (snap['waste'] as List<dynamic>)
          .map((e) => WasteLog.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final notices = (snap['notices'] as List<dynamic>)
          .map((e) => Notice.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final notifs = (snap['notifications'] as List<dynamic>)
          .map(
            (e) =>
                NotificationItem.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();

      final leave = LeaveRequest.fromJson(
        Map<String, dynamic>.from(snap['leave'] as Map),
      );
      final gatePass = GatePass.fromJson(
        Map<String, dynamic>.from(snap['gate_pass'] as Map),
      );
      final laundry = LaundryOrder.fromJson(
        Map<String, dynamic>.from(snap['laundry'] as Map),
      );
      final repair = RepairRequest.fromJson(
        Map<String, dynamic>.from(snap['repair'] as Map),
      );
      final visitor = VisitorRecord.fromJson(
        Map<String, dynamic>.from(snap['visitor'] as Map),
      );
      final listing = MarketplaceListing.fromJson(
        Map<String, dynamic>.from(snap['marketplace'] as Map),
      );
      final lostItem = LostFoundItem.fromJson(
        Map<String, dynamic>.from(snap['lost_found'] as Map),
      );
      final expense = SharedExpense.fromJson(
        Map<String, dynamic>.from(snap['expense'] as Map),
      );
      final fee = FeeRecord.fromJson(
        Map<String, dynamic>.from(snap['fee'] as Map),
      );
      final receipt = FeeReceipt.fromJson(
        Map<String, dynamic>.from(snap['receipt'] as Map),
      );

      final stuProfile = Profile(
        id: stu['uid'].toString(),
        email: stu['email'].toString(),
        fullName: stu['full_name'].toString(),
        phone: stu['phone']?.toString(),
        studentRollNo: stu['roll_no']?.toString(),
        program: stu['program']?.toString(),
        batch: stu['batch']?.toString(),
        avatarUrl: stu['avatar_url']?.toString(),
      );
      final stuMembership = Membership(
        id: stu['uid'].toString(),
        userId: stu['uid'].toString(),
        organizationId: stu['org_id'].toString(),
        organizationName: stu['org_name'].toString(),
        role: UserRole.student,
        status: MembershipStatus.active,
        hostelId: stu['hostel_id'].toString(),
        hostelName: stu['hostel_name'].toString(),
        blockName: stu['block_name'].toString(),
        roomId: stu['room_id'].toString(),
        roomNumber: stu['room_number'].toString(),
        bedLabel: stu['bed_label']?.toString(),
        memberName: stu['full_name'].toString(),
        memberEmail: stu['email'].toString(),
      );

      // 1. Unauthenticated Welcome & Sign-In
      final unauth = TestAuthRepository();
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            appConfigProvider.overrideWithValue(_testConfig()),
            authRepositoryProvider.overrideWithValue(unauth),
            profileMembershipRepositoryProvider.overrideWithValue(
              TestProfileMembershipRepository(),
            ),
          ],
          child: const RepaintBoundary(child: HostelMateApp()),
        ),
      );
      await tester.pumpAndSettle();
      await _precacheAllCatalogAndWelcome(
        tester,
        tester.element(find.byType(HostelMateApp)),
        [
          stuProfile.avatarUrl,
          laundry.photoUrl,
          repair.beforePhotoUrl,
          listing.imageUrl,
          lostItem.imageUrl,
        ],
      );
      await _saveMobileScreenshot(tester, '01_welcome.png');

      await tester.tap(find.text('Get started'));
      await _saveMobileScreenshot(tester, '02_sign_in.png');
      unauth.dispose();

      // 2. All Student Screens (logged in as anurag@buest.com)
      final stuAuth = TestAuthRepository(
        initialUserId: stuProfile.id,
        email: stuProfile.email,
      );
      final messRepo = TestMessRepository(
        schedules: meals
            .where((m) => m.serviceDate.day == 14 && m.serviceDate.month == 12)
            .toList(),
        stock: stock,
        waste: waste,
        forecast: const MealForecastResult(
          status: 'ready',
          predictedDiners: 164,
          modelMae: 4.2,
          baselineMae: 9.8,
          message: 'Forecast active from 21 historical days.',
          weeklySeries: [
            ForecastPoint(label: 'Mon', plates: 142),
            ForecastPoint(label: 'Tue', plates: 150),
            ForecastPoint(label: 'Wed', plates: 156),
            ForecastPoint(label: 'Thu', plates: 149),
            ForecastPoint(label: 'Fri', plates: 162),
            ForecastPoint(label: 'Sat', plates: 170),
            ForecastPoint(label: 'Sun', plates: 164),
          ],
        ),
      );
      final opsRepo = TestOperationsRepository(
        repairs: [repair],
        leaves: [leave],
        gatePass: gatePass,
        visitors: [visitor],
      );
      final scRepo = TestServicesCommunityRepository(
        laundry: [laundry],
        fees: [fee],
        receipts: [receipt],
        notices: notices,
        notifications: notifs,
        posts: [
          CommunityPost(
            id: 'post-1',
            authorName: stuProfile.fullName,
            kind: 'post',
            title: 'Table Tennis Evening Match at CBH Common Room',
            body: 'Anyone up for doubles at 6:30 PM near Block A ground floor?',
            replyCount: 3,
            createdAt: DateTime(2026, 12, 14, 15, 0),
          ),
        ],
        listings: [listing],
        lostFound: [lostItem],
        expenses: [expense],
        contacts: [
          EmergencyContact(
            id: 'ec-1',
            hostelId: stuMembership.hostelId!,
            label: 'Hostel Warden',
            roleTitle: 'On-Duty Warden',
            phoneNumber: '+919816000001',
            availability: '24/7 Emergency',
          ),
          EmergencyContact(
            id: 'ec-2',
            hostelId: stuMembership.hostelId!,
            label: 'Campus Security',
            roleTitle: 'Main Gate Security',
            phoneNumber: '+919816000002',
            availability: '24/7',
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            appConfigProvider.overrideWithValue(_testConfig()),
            authRepositoryProvider.overrideWithValue(stuAuth),
            profileMembershipRepositoryProvider.overrideWithValue(
              TestProfileMembershipRepository(
                profile: stuProfile,
                membership: stuMembership,
              ),
            ),
            messRepositoryProvider.overrideWithValue(messRepo),
            operationsRepositoryProvider.overrideWithValue(opsRepo),
            servicesCommunityRepositoryProvider.overrideWithValue(scRepo),
            adminRepositoryProvider.overrideWithValue(
              TestAdminRepository(
                hostels: [
                  Hostel(
                    id: stuMembership.hostelId!,
                    organizationId: stuMembership.organizationId,
                    name: stuMembership.hostelName!,
                    code: 'CBH',
                    location: 'Baddi Campus',
                    totalCapacity: 144,
                    createdAt: DateTime(2026, 12, 1),
                  ),
                  Hostel(
                    id: 'WwRrgsGM8sKUWDkAsqvv',
                    organizationId: stuMembership.organizationId,
                    name: 'Junior Boys Hostel',
                    code: 'JBH',
                    location: 'Baddi Campus',
                    totalCapacity: 144,
                    createdAt: DateTime(2026, 12, 1),
                  ),
                ],
                memberships: [stuMembership],
              ),
            ),
          ],
          child: const RepaintBoundary(child: HostelMateApp()),
        ),
      );
      await tester.pumpAndSettle();
      await _precacheAllCatalogAndWelcome(
        tester,
        tester.element(find.byType(HostelMateApp)),
        [
          stuProfile.avatarUrl,
          laundry.photoUrl,
          repair.beforePhotoUrl,
          listing.imageUrl,
          lostItem.imageUrl,
        ],
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      final router = container.read(appRouterProvider);

      Future<void> captureRoute(String route, String filename) async {
        router.go(route);
        await _saveMobileScreenshot(tester, filename);
      }

      await captureRoute('/student/home', '03_student_home.png');
      await captureRoute('/student/services', '04_student_services.png');
      await captureRoute('/student/mess', '05_mess_menu.png');
      await captureRoute('/student/mess/feedback', '06_meal_feedback.png');
      await captureRoute('/student/gate-pass', '07_gate_pass.png');
      await captureRoute('/student/id', '08_digital_id.png');
      await captureRoute('/student/laundry', '09_laundry_tracking.png');

      // Open New Laundry Pickup sheet with clothing photos
      final newPickupBtn = find.text('New Laundry Pickup');
      if (newPickupBtn.evaluate().isNotEmpty) {
        await tester.ensureVisible(newPickupBtn.first);
        await tester.pumpAndSettle();
        await tester.tap(newPickupBtn.first);
        await _saveMobileScreenshot(tester, '10_laundry_clothing_options.png');
        final closeBtn = find.byIcon(Icons.close);
        final cancelBtn = find.text('Cancel');
        if (closeBtn.evaluate().isNotEmpty) {
          await tester.tap(closeBtn.first);
        } else if (cancelBtn.evaluate().isNotEmpty) {
          await tester.tap(cancelBtn.first);
        } else {
          await tester.tapAt(const Offset(10, 40));
        }
        await tester.pumpAndSettle();
      }

      await captureRoute('/inbox', '11_inbox.png');
      await captureRoute('/student/visitors', '12_visitor_registration.png');
      await captureRoute('/student/repairs', '13_repairs_list.png');
      await captureRoute('/student/repairs/new', '14_new_repair.png');
      await captureRoute('/student/leave/new', '15_apply_leave.png');
      await captureRoute('/student/profile', '16_student_profile.png');
      await captureRoute('/student/community', '17_community.png');
      await captureRoute('/student/marketplace', '18_marketplace.png');
      router.go('/student/lost-found');
      await tester.pumpAndSettle();
      final foundTab = find.text('Found');
      if (foundTab.evaluate().isNotEmpty) {
        await tester.tap(foundTab.first);
      }
      await _saveMobileScreenshot(tester, '19_lost_and_found.png');
      await captureRoute('/student/expenses', '20_shared_expenses.png');
      await captureRoute('/student/emergency', '21_emergency_help.png');
      await captureRoute('/student/fees', '22_hostel_fees.png');
      stuAuth.dispose();

      // 3. Staff Role Mobile Views (Mess Manager, Warden, Maintenance, Super Admin)
      final cbh = Hostel(
        id: stuMembership.hostelId!,
        organizationId: stuMembership.organizationId,
        name: stuMembership.hostelName!,
        code: 'CBH',
        location: 'Baddi Campus',
        totalCapacity: 144,
        createdAt: DateTime(2026, 12, 1),
      );
      final jbh = Hostel(
        id: 'WwRrgsGM8sKUWDkAsqvv',
        organizationId: stuMembership.organizationId,
        name: 'Junior Boys Hostel',
        code: 'JBH',
        location: 'Baddi Campus',
        totalCapacity: 144,
        createdAt: DateTime(2026, 12, 1),
      );
      final sampleRooms = List.generate(
        8,
        (i) => Room(
          id: 'r-${i + 1}',
          hostelId: cbh.id,
          blockId: 'b-1',
          blockName: 'Block A',
          roomNumber: 'B-${101 + i}',
          floor: 1,
          capacity: 3,
          occupiedCount: i == 0 ? 1 : 0,
        ),
      );

      final roleSpecs = <(UserRole, String, List<(String, String)>)>[
        (
          UserRole.messManager,
          'Mess Manager',
          [
            ('/mess/overview', '23_mess_overview.png'),
            ('/mess/menu', '24_mess_edit_menu.png'),
            ('/mess/stock', '25_mess_stock.png'),
            ('/mess/profile', '26_mess_profile.png'),
          ],
        ),
        (
          UserRole.warden,
          'Hostel Warden',
          [
            ('/warden/home', '27_warden_overview.png'),
            ('/warden/requests', '28_warden_requests.png'),
          ],
        ),
        (
          UserRole.maintenance,
          'Maintenance Staff',
          [
            ('/maintenance/home', '29_maintenance_home.png'),
            ('/maintenance/jobs', '30_maintenance_jobs.png'),
          ],
        ),
        (
          UserRole.superAdmin,
          'Super Admin',
          [
            ('/admin/overview', '31_super_admin_overview.png'),
            ('/admin/hostels', '32_super_admin_hostels.png'),
            ('/admin/people', '33_super_admin_people.png'),
          ],
        ),
      ];

      for (final spec in roleSpecs) {
        final role = spec.$1;
        final staffAuth = TestAuthRepository(
          initialUserId: 'staff-${role.dbValue}',
          email: '${role.dbValue}@buest.com',
        );
        final staffMembership = Membership(
          id: 'm-${role.dbValue}',
          userId: 'staff-${role.dbValue}',
          organizationId: stuMembership.organizationId,
          organizationName: stuMembership.organizationName,
          role: role,
          status: MembershipStatus.active,
          hostelId: cbh.id,
          hostelName: cbh.name,
          memberName: spec.$2,
          memberEmail: '${role.dbValue}@buest.com',
        );
        await tester.pumpWidget(
          ProviderScope(
            key: UniqueKey(),
            overrides: [
              appConfigProvider.overrideWithValue(_testConfig()),
              authRepositoryProvider.overrideWithValue(staffAuth),
              profileMembershipRepositoryProvider.overrideWithValue(
                TestProfileMembershipRepository(
                  profile: Profile(
                    id: staffMembership.userId,
                    email: staffMembership.memberEmail!,
                    fullName: spec.$2,
                  ),
                  membership: staffMembership,
                ),
              ),
              messRepositoryProvider.overrideWithValue(messRepo),
              operationsRepositoryProvider.overrideWithValue(opsRepo),
              servicesCommunityRepositoryProvider.overrideWithValue(scRepo),
              adminRepositoryProvider.overrideWithValue(
                TestAdminRepository(
                  hostels: [cbh, jbh],
                  rooms: sampleRooms,
                  memberships: [stuMembership, staffMembership],
                ),
              ),
            ],
            child: const RepaintBoundary(child: HostelMateApp()),
          ),
        );
        await tester.pumpAndSettle();
        await _precacheAllCatalogAndWelcome(
          tester,
          tester.element(find.byType(HostelMateApp)),
        );
        final rtr = ProviderScope.containerOf(
          tester.element(find.byType(MaterialApp)),
        ).read(appRouterProvider);
        for (final target in spec.$3) {
          rtr.go(target.$1);
          await _saveMobileScreenshot(tester, target.$2);
        }
        staffAuth.dispose();
      }
    },
  );
}
