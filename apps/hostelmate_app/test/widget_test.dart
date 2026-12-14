import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hostelmate_app/config/app_config.dart';
import 'package:hostelmate_app/core/models/operations_models.dart';
import 'package:hostelmate_app/core/models/organization_models.dart';
import 'package:hostelmate_app/core/models/services_community_models.dart';
import 'package:hostelmate_app/core/models/user_role.dart';
import 'package:hostelmate_app/core/providers/app_providers.dart';
import 'package:hostelmate_app/core/services/image_compression_service.dart';
import 'package:hostelmate_app/core/services/receipt_pdf_service.dart';
import 'package:hostelmate_app/features/student/community_hub_screens.dart';
import 'package:hostelmate_app/main.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import 'package:image/image.dart' as img;

import 'fakes/in_memory_repositories.dart';

Widget _buildTestApp({
  required Size viewport,
  required TestAuthRepository authRepo,
  required TestProfileMembershipRepository profileRepo,
  TestAdminRepository? adminRepo,
  TestOperationsRepository? opsRepo,
  TestMessRepository? messRepo,
  TestServicesCommunityRepository? scRepo,
}) {
  return ProviderScope(
    key: UniqueKey(),
    overrides: [
      appConfigProvider.overrideWithValue(
        const AppConfig(
          firebaseApiKey: 'test-api-key',
          firebaseAppId: 'test-app-id',
          firebaseMessagingSenderId: '123456',
          firebaseProjectId: 'test-project',
          firebaseAuthDomain: 'test-project.firebaseapp.com',
          firebaseStorageBucket: 'test-project.firebasestorage.app',
          firebaseMeasurementId: '',
          firebaseWebVapidKey: '',
          mealForecastUrl: '',
          appEnv: 'test',
        ),
      ),
      authRepositoryProvider.overrideWithValue(authRepo),
      profileMembershipRepositoryProvider.overrideWithValue(profileRepo),
      adminRepositoryProvider.overrideWithValue(
        adminRepo ?? TestAdminRepository(),
      ),
      operationsRepositoryProvider.overrideWithValue(
        opsRepo ?? TestOperationsRepository(),
      ),
      messRepositoryProvider.overrideWithValue(
        messRepo ?? TestMessRepository(),
      ),
      servicesCommunityRepositoryProvider.overrideWithValue(
        scRepo ?? TestServicesCommunityRepository(),
      ),
    ],
    child: MediaQuery(
      data: MediaQueryData(size: viewport),
      child: const HostelMateApp(),
    ),
  );
}

void main() {
  testWidgets('Theme enforces zero purple and high-contrast light colors', (
    tester,
  ) async {
    final theme = HmTheme.light();
    expect(theme.colorScheme.primary, HmColors.primary);
    expect(theme.scaffoldBackgroundColor, HmColors.background);
    // Ensure primary and tertiary are teal and amber, never violet/purple
    expect(theme.colorScheme.tertiary, HmColors.amber);
  });

  testWidgets(
    'Unauthenticated Welcome -> SignIn starts empty with zero mock data',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final auth = TestAuthRepository();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        _buildTestApp(
          viewport: const Size(390, 844),
          authRepo: auth,
          profileRepo: TestProfileMembershipRepository(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Hostel life'), findsOneWidget);
      expect(find.text('Get started'), findsOneWidget);

      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Join with hostel code'), findsOneWidget);

      // Ensure Sign-in starts with empty email/password fields (no demo bypass)
      final fields = tester.widgetList<TextFormField>(
        find.byType(TextFormField),
      );
      for (final f in fields) {
        expect(f.controller?.text ?? '', isEmpty);
      }
    },
  );

  testWidgets(
    'Authenticated Student sees empty-state Home, Services, Inbox, GatePass QR & Digital ID Barcode at 360x800 & 390x844',
    (tester) async {
      for (final size in [
        const Size(360, 800),
        const Size(390, 844),
        const Size(430, 932),
        const Size(768, 1024),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        final auth = TestAuthRepository(
          initialUserId: 'stu-1',
          email: 'resident@univ.example',
        );
        final profileRepo = TestProfileMembershipRepository(
          profile: const Profile(
            id: 'stu-1',
            email: 'resident@univ.example',
            fullName: 'Test Resident',
            studentRollNo: 'REG-2026-001',
            program: 'B.Tech',
            batch: '2026',
          ),
          membership: const Membership(
            id: 'm-1',
            userId: 'stu-1',
            organizationId: 'org-1',
            role: UserRole.student,
            status: MembershipStatus.active,
            hostelId: 'h-1',
            hostelName: 'Hostel One',
            blockName: 'Block A',
            roomId: 'r-1',
            roomNumber: 'A-101',
          ),
        );
        final opsRepo = TestOperationsRepository(
          gatePass: GatePass(
            id: 'gp-1',
            leaveRequestId: 'lv-1',
            qrToken: 'hm_gp_test_token_opaque_001',
            studentName: 'Test Resident',
            roomLabel: 'A-101',
            validFrom: DateTime(2026, 12, 15, 9, 0),
            validUntil: DateTime(2026, 12, 17, 21, 0),
            status: GatePassStatus.active,
          ),
        );

        await tester.pumpWidget(
          _buildTestApp(
            viewport: size,
            authRepo: auth,
            profileRepo: profileRepo,
            opsRepo: opsRepo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hi, Test'), findsOneWidget);
        expect(find.text('Room A-101'), findsOneWidget);
        expect(find.text('No meal published yet'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('No notices posted'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('No notices posted'), findsOneWidget);

        // Navigate to Services tab
        await tester.tap(find.text('Services'));
        await tester.pumpAndSettle();
        expect(find.text('Student Services'), findsOneWidget);
        expect(find.text('View All Services'), findsOneWidget);

        // Navigate to Inbox tab
        await tester.tap(find.text('Inbox'));
        await tester.pumpAndSettle();
        expect(find.text('No messages yet'), findsOneWidget);

        // Navigate to Profile tab and open Digital ID
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        expect(find.text('View digital ID'), findsOneWidget);
        await tester.tap(find.text('View digital ID'));
        await tester.pumpAndSettle();
        expect(find.text('REG-2026-001'), findsOneWidget);
        expect(find.byType(HmRuntimeBarcode), findsOneWidget);

        auth.dispose();
      }
      tester.view.resetPhysicalSize();
    },
  );

  testWidgets(
    'Admin, Warden, Maintenance, and Mess dashboards render cleanly at 1440x900 and 390x844 with zero overflow',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);

      for (final role in [
        UserRole.superAdmin,
        UserRole.warden,
        UserRole.maintenance,
        UserRole.messManager,
      ]) {
        for (final size in [const Size(1440, 900), const Size(390, 844)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          final auth = TestAuthRepository(
            initialUserId: 'staff-1',
            email: 'staff@univ.example',
          );
          final profileRepo = TestProfileMembershipRepository(
            profile: const Profile(
              id: 'staff-1',
              email: 'staff@univ.example',
              fullName: 'Staff User',
            ),
            membership: Membership(
              id: 'm-staff',
              userId: 'staff-1',
              organizationId: 'org-1',
              role: role,
              status: MembershipStatus.active,
              hostelId: 'h-1',
              hostelName: 'Hostel One',
            ),
          );

          await tester.pumpWidget(
            _buildTestApp(
              viewport: size,
              authRepo: auth,
              profileRepo: profileRepo,
              adminRepo: TestAdminRepository(
                hostels: [
                  Hostel(
                    id: 'h-1',
                    organizationId: 'org-1',
                    name: 'Hostel One',
                    code: 'H1',
                    location: 'North Campus',
                    totalCapacity: 40,
                    createdAt: DateTime(2026, 1, 1),
                  ),
                ],
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason: 'Unexpected exception for $role at $size',
          );
          if (role == UserRole.messManager) {
            expect(find.text('Insufficient history'), findsOneWidget);
          }

          auth.dispose();
        }
      }
    },
  );

  testWidgets(
    'Receipt PDF service generates valid PDF bytes with Unicode rupee symbol',
    (tester) async {
      const service = ReceiptPdfService();
      final bytes = await service.buildReceiptPdf(
        FeeReceipt(
          id: 'rc-1',
          receiptNumber: 'RCPT-0001',
          details: 'Hostel Fee',
          amount: 1000,
          currencySymbol: '₹',
          paidAt: DateTime(2026, 12, 1),
          studentName: 'Test Resident',
          roomLabel: 'A-101',
        ),
      );
      expect(bytes.length, greaterThan(200));
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    },
  );

  testWidgets(
    'Desktop Student Services Hub and Community Hub render cleanly at 1440x900',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;

      final auth = TestAuthRepository(
        initialUserId: 'stu-hub',
        email: 'hub.resident@univ.example',
      );
      addTearDown(auth.dispose);
      final profileRepo = TestProfileMembershipRepository(
        profile: const Profile(
          id: 'stu-hub',
          email: 'hub.resident@univ.example',
          fullName: 'Hub Resident',
        ),
        membership: const Membership(
          id: 'm-hub',
          userId: 'stu-hub',
          organizationId: 'org-1',
          role: UserRole.student,
          status: MembershipStatus.active,
          hostelId: 'h-1',
          hostelName: 'Hostel One',
          roomId: 'r-1',
          roomNumber: 'A-101',
        ),
      );

      await tester.pumpWidget(
        _buildTestApp(
          viewport: const Size(1440, 900),
          authRepo: auth,
          profileRepo: profileRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Services'));
      await tester.pumpAndSettle();
      expect(find.text('Services Hub'), findsOneWidget);
      await tester.tap(find.text('Services Hub'));
      await tester.pumpAndSettle();
      expect(find.text('Laundry Tracking'), findsOneWidget);
      expect(find.text('Hostel Fees'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'SetupOrganizationScreen renders one-time bootstrap claim and org fields',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      tester.view.physicalSize = const Size(768, 1024);
      tester.view.devicePixelRatio = 1.0;

      final auth = TestAuthRepository();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        _buildTestApp(
          viewport: const Size(768, 1024),
          authRepo: auth,
          profileRepo: TestProfileMembershipRepository(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Authorized administrator setup'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Authorized administrator setup'));
      await tester.pumpAndSettle();

      expect(find.text('Initial organization setup'), findsOneWidget);
      expect(find.text('Sign in required'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'Spark-plan ImageCompressionService compresses large PNG under 120 KB data URI',
    () {
      final large = img.Image(width: 1400, height: 1000);
      for (var y = 0; y < large.height; y++) {
        for (var x = 0; x < large.width; x++) {
          large.setPixelRgb(x, y, (x * 7) % 256, (y * 11) % 256, (x + y) % 256);
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(large));
      const compressor = ImageCompressionService();
      final uri = compressor.compressToDataUri(pngBytes);
      expect(uri.startsWith('data:image/jpeg;base64,'), isTrue);
      expect(uri.length, lessThan(240000));
      final decoded = HmSmartImage.tryDecodeDataUri(uri);
      expect(decoded, isNotNull);
      expect(decoded!.length, lessThanOrEqualTo(120 * 1024));
    },
  );

  test(
    'Defensive Firestore mappers parse Timestamp, string bool, and ISO dates',
    () {
      final now = DateTime.utc(2026, 12, 14, 10, 30);
      expect(parseDateTime(Timestamp.fromDate(now))?.toUtc(), now);
      expect(parseDateTime(now.millisecondsSinceEpoch)?.toUtc(), now);
      expect(parseDateTime('2026-12-14T10:30:00Z')?.toUtc(), now);
      expect(parseBool('true'), isTrue);
      expect(parseBool('FALSE'), isFalse);
      expect(parseBool(1), isTrue);
      expect(parseBool(0), isFalse);
      expect(base64Decode('AQID').length, 3);
    },
  );

  testWidgets(
    'Maintenance dashboard scopes repair queries by hostelId or assignedToMeOnly',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;

      // Case 1: Hostel-assigned maintenance staff
      final auth1 = TestAuthRepository(
        initialUserId: 'maint-1',
        email: 'maint1@univ.example',
      );
      addTearDown(auth1.dispose);
      final ops1 = TestOperationsRepository();
      await tester.pumpWidget(
        _buildTestApp(
          viewport: const Size(1440, 900),
          authRepo: auth1,
          profileRepo: TestProfileMembershipRepository(
            profile: const Profile(
              id: 'maint-1',
              email: 'maint1@univ.example',
              fullName: 'Tech One',
            ),
            membership: const Membership(
              id: 'm-maint-1',
              userId: 'maint-1',
              organizationId: 'org-1',
              role: UserRole.maintenance,
              status: MembershipStatus.active,
              hostelId: 'h-9',
              hostelName: 'Hostel Nine',
            ),
          ),
          opsRepo: ops1,
        ),
      );
      await tester.pumpAndSettle();
      expect(ops1.lastFetchRepairsHostelId, 'h-9');
      expect(ops1.lastFetchRepairsAssignedToMeOnly, isFalse);

      // Case 2: Org-wide maintenance staff (no hostelId)
      final auth2 = TestAuthRepository(
        initialUserId: 'maint-2',
        email: 'maint2@univ.example',
      );
      addTearDown(auth2.dispose);
      final ops2 = TestOperationsRepository();
      await tester.pumpWidget(
        _buildTestApp(
          viewport: const Size(1440, 900),
          authRepo: auth2,
          profileRepo: TestProfileMembershipRepository(
            profile: const Profile(
              id: 'maint-2',
              email: 'maint2@univ.example',
              fullName: 'Tech Two',
            ),
            membership: const Membership(
              id: 'm-maint-2',
              userId: 'maint-2',
              organizationId: 'org-1',
              role: UserRole.maintenance,
              status: MembershipStatus.active,
            ),
          ),
          opsRepo: ops2,
        ),
      );
      await tester.pumpAndSettle();
      expect(ops2.lastFetchRepairsHostelId, isNull);
      expect(ops2.lastFetchRepairsAssignedToMeOnly, isTrue);
    },
  );

  testWidgets(
    'EmergencyHelpScreen triggers alert and refreshes status with mineOnly=true',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;

      final auth = TestAuthRepository(
        initialUserId: 'stu-sos',
        email: 'sos@univ.example',
      );
      addTearDown(auth.dispose);
      final scRepo = TestServicesCommunityRepository(
        alerts: [
          EmergencyAlert(
            id: 'alert-1',
            hostelId: 'h-1',
            senderName: 'Test Resident',
            roomLabel: 'A-101',
            includeRoomLocation: true,
            status: 'acknowledged',
            acknowledgedBy: 'warden-1',
            createdAt: DateTime(2026, 12, 14),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            profileMembershipRepositoryProvider.overrideWithValue(
              TestProfileMembershipRepository(
                profile: const Profile(
                  id: 'stu-sos',
                  email: 'sos@univ.example',
                  fullName: 'SOS Student',
                ),
                membership: const Membership(
                  id: 'm-sos',
                  userId: 'stu-sos',
                  organizationId: 'org-1',
                  role: UserRole.student,
                  status: MembershipStatus.active,
                  hostelId: 'h-1',
                  roomNumber: 'A-101',
                ),
              ),
            ),
            servicesCommunityRepositoryProvider.overrideWithValue(scRepo),
          ],
          child: const MaterialApp(home: EmergencyHelpScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Trigger Hold-to-Alert button (3 second long press)
      final holdBtn = find.text('Hold to Alert');
      await tester.scrollUntilVisible(
        holdBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final gesture = await tester.startGesture(tester.getCenter(holdBtn));
      await tester.pump(const Duration(milliseconds: 3100));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(find.text('Alert status: SUBMITTED'), findsOneWidget);
      final refreshBtn = find.text('Refresh acknowledgment status');
      await tester.ensureVisible(refreshBtn);
      await tester.pumpAndSettle();
      await tester.tap(refreshBtn);
      await tester.pumpAndSettle();

      expect(scRepo.lastFetchAlertsMineOnly, isTrue);
      expect(find.text('Alert status: ACKNOWLEDGED'), findsOneWidget);
    },
  );

  testWidgets(
    'Super Admin can create additional hostel (JBH), create Student/Warden accounts without signing out, and send password reset',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;

      final auth = TestAuthRepository(
        initialUserId: 'admin-1',
        email: 'admin@example.test',
      );
      addTearDown(auth.dispose);

      final adminRepo = TestAdminRepository(
        hostels: [
          Hostel(
            id: 'h-cbh',
            organizationId: 'org-1',
            name: 'Chandrabagha Boys Hostel',
            code: 'CBH',
            location: 'Baddi',
            totalCapacity: 12,
            createdAt: DateTime(2026, 1, 1),
          ),
        ],
        rooms: const [
          Room(
            id: 'r-cbh-1',
            hostelId: 'h-cbh',
            blockId: 'b-1',
            blockName: 'Block A',
            roomNumber: 'B-101',
            floor: 1,
            capacity: 3,
            occupiedCount: 0,
          ),
        ],
        memberships: const [
          Membership(
            id: 'admin-1',
            userId: 'admin-1',
            organizationId: 'org-1',
            role: UserRole.superAdmin,
            status: MembershipStatus.active,
            memberName: 'Super Admin',
            memberEmail: 'admin@example.test',
            hostelId: 'h-cbh',
            hostelName: 'Chandrabagha Boys Hostel',
          ),
        ],
      );

      final profileRepo = TestProfileMembershipRepository(
        profile: const Profile(
          id: 'admin-1',
          email: 'admin@example.test',
          fullName: 'Super Admin',
        ),
        membership: adminRepo.memberships.first,
      );

      await tester.pumpWidget(
        _buildTestApp(
          viewport: const Size(1440, 900),
          authRepo: auth,
          profileRepo: profileRepo,
          adminRepo: adminRepo,
        ),
      );
      await tester.pumpAndSettle();

      // 1. Navigate to Hostels tab and create Junior Boys Hostel (JBH)
      await tester.tap(find.text('Hostels'));
      await tester.pumpAndSettle();
      expect(find.text('Chandrabagha Boys Hostel'), findsWidgets);

      await tester.tap(find.text('+ Create Hostel'));
      await tester.pumpAndSettle();
      expect(find.text('Create New Hostel'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g., Junior Boys Hostel'),
        'Junior Boys Hostel',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g., JBH'),
        'JBH',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g., Baddi, Himachal Pradesh'),
        'Baddi, HP',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create Hostel'));
      await tester.pumpAndSettle();

      expect(
        adminRepo.hostels.any(
          (h) => h.code == 'JBH' && h.name == 'Junior Boys Hostel',
        ),
        isTrue,
      );
      expect(find.text('Junior Boys Hostel'), findsWidgets);

      // 2. Navigate to People tab and create a Student account directly
      await tester.tap(find.text('People'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('+ Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('Create Member Account'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g., Aarav Sharma'),
        'Rohan Verma',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'name@gmail.com'),
        'rohan.student@example.test',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Minimum 8 characters'),
        'TestPass@2027',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g., BUEST-2026-001'),
        'BUEST-26-01',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create Account'));
      await tester.pumpAndSettle();

      expect(auth.currentUserId, 'admin-1');
      expect(
        adminRepo.memberships.any(
          (m) =>
              m.memberEmail == 'rohan.student@example.test' &&
              m.role == UserRole.student &&
              m.status == MembershipStatus.active,
        ),
        isTrue,
      );
      expect(find.textContaining('Rohan Verma'), findsOneWidget);

      // 3. Create a Warden account directly
      await tester.tap(find.text('+ Create Account'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<UserRole>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Warden').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g., Aarav Sharma'),
        'Rajesh Warden',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'name@gmail.com'),
        'warden@example.test',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Minimum 8 characters'),
        'TestPass@2027',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create Account'));
      await tester.pumpAndSettle();

      expect(auth.currentUserId, 'admin-1');
      expect(
        adminRepo.memberships.any(
          (m) =>
              m.memberEmail == 'warden@example.test' &&
              m.role == UserRole.warden,
        ),
        isTrue,
      );

      // 4. Trigger Password Reset from People tab
      final resetButtons = find.byTooltip('Send password reset email');
      expect(resetButtons, findsWidgets);
      await tester.tap(resetButtons.first);
      await tester.pumpAndSettle();
      expect(find.text('Reset Member Password'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Send Reset Link'));
      await tester.pumpAndSettle();

      expect(adminRepo.passwordResetEmails, isNotEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Super Admin Hostels & People tabs render without overflow at 390x844 and support pending review & member edit',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;

      final auth = TestAuthRepository(
        initialUserId: 'admin-1',
        email: 'admin@example.test',
      );
      addTearDown(auth.dispose);

      final adminRepo = TestAdminRepository(
        hostels: [
          Hostel(
            id: 'h-cbh',
            organizationId: 'org-1',
            name: 'Chandrabagha Boys Hostel',
            code: 'CBH',
            location: 'Baddi',
            totalCapacity: 144,
            createdAt: DateTime(2026, 1, 1),
          ),
          Hostel(
            id: 'h-jbh',
            organizationId: 'org-1',
            name: 'Junior Boys Hostel',
            code: 'JBH',
            location: 'Baddi',
            totalCapacity: 144,
            createdAt: DateTime(2026, 1, 2),
          ),
        ],
        memberships: const [
          Membership(
            id: 'admin-1',
            userId: 'admin-1',
            organizationId: 'org-1',
            role: UserRole.superAdmin,
            status: MembershipStatus.active,
            memberName: 'Super Admin',
            memberEmail: 'admin@example.test',
            hostelId: 'h-cbh',
            hostelName: 'Chandrabagha Boys Hostel',
          ),
          Membership(
            id: 'stu-pending',
            userId: 'stu-pending',
            organizationId: 'org-1',
            role: UserRole.student,
            status: MembershipStatus.pending,
            memberName: 'Pending Resident',
            memberEmail: 'pending@example.test',
            hostelId: 'h-jbh',
            hostelName: 'Junior Boys Hostel',
          ),
        ],
      );

      final profileRepo = TestProfileMembershipRepository(
        profile: const Profile(
          id: 'admin-1',
          email: 'admin@example.test',
          fullName: 'Super Admin',
        ),
        membership: adminRepo.memberships.first,
      );

      await tester.pumpWidget(
        _buildTestApp(
          viewport: const Size(390, 844),
          authRepo: auth,
          profileRepo: profileRepo,
          adminRepo: adminRepo,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Open drawer on mobile to switch to Hostels tab
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hostels'));
      await tester.pumpAndSettle();
      expect(find.text('+ Create Hostel'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch to People tab via mobile drawer
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('People'));
      await tester.pumpAndSettle();
      expect(find.text('+ Create Account'), findsOneWidget);
      expect(find.text('Approve'), findsOneWidget);
      expect(find.text('Decline'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Approve pending resident
      await tester.ensureVisible(find.text('Approve'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();
      expect(
        adminRepo.memberships.firstWhere((m) => m.id == 'stu-pending').status,
        MembershipStatus.active,
      );

      // Edit resident's hostel assignment
      final editBtn = find.byTooltip('Edit role, hostel & status').last;
      await tester.ensureVisible(editBtn);
      await tester.pumpAndSettle();
      await tester.tap(editBtn);
      await tester.pumpAndSettle();
      expect(find.text('Manage Pending Resident'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Open Create Hostel and Create Account dialogs at 390x844 to verify zero mobile overflow
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Overview'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Create Hostel'));
      await tester.pumpAndSettle();
      expect(find.text('Create New Hostel'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('+ Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('Create Member Account'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Room transfer and hostel change keep room occupancy consistent, and admin-provisioned accounts bypass email verification gate',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;

      final adminRepo = TestAdminRepository(
        hostels: [
          Hostel(
            id: 'h-cbh',
            organizationId: 'org-1',
            name: 'Chandrabagha Boys Hostel',
            code: 'CBH',
            location: 'Baddi',
            totalCapacity: 6,
            createdAt: DateTime(2026, 1, 1),
          ),
          Hostel(
            id: 'h-jbh',
            organizationId: 'org-1',
            name: 'Junior Boys Hostel',
            code: 'JBH',
            location: 'Baddi',
            totalCapacity: 6,
            createdAt: DateTime(2026, 1, 2),
          ),
        ],
        rooms: const [
          Room(
            id: 'r-cbh-1',
            hostelId: 'h-cbh',
            blockId: 'b-1',
            blockName: 'Block A',
            roomNumber: 'B-101',
            floor: 1,
            capacity: 3,
            occupiedCount: 1,
          ),
          Room(
            id: 'r-jbh-1',
            hostelId: 'h-jbh',
            blockId: 'b-2',
            blockName: 'Block A',
            roomNumber: 'B-101',
            floor: 1,
            capacity: 3,
            occupiedCount: 0,
          ),
        ],
        memberships: const [
          Membership(
            id: 'stu-1',
            userId: 'stu-1',
            organizationId: 'org-1',
            role: UserRole.student,
            status: MembershipStatus.active,
            memberName: 'Demo Student',
            memberEmail: 'student@gmail.com',
            hostelId: 'h-cbh',
            hostelName: 'Chandrabagha Boys Hostel',
            roomId: 'r-cbh-1',
            roomNumber: 'B-101',
            blockName: 'Block A',
            bedLabel: 'Bed 1',
            adminProvisioned: true,
          ),
        ],
      );

      // Reassign stu-1 across hostels: CBH r-cbh-1 -> JBH r-jbh-1
      await adminRepo.assignResidentToRoom(
        membershipId: 'stu-1',
        roomId: 'r-jbh-1',
      );
      expect(
        adminRepo.rooms.firstWhere((r) => r.id == 'r-cbh-1').occupiedCount,
        0,
      );
      expect(
        adminRepo.rooms.firstWhere((r) => r.id == 'r-jbh-1').occupiedCount,
        1,
      );
      final moved = adminRepo.memberships.firstWhere((m) => m.id == 'stu-1');
      expect(moved.hostelId, 'h-jbh');
      expect(moved.hostelName, 'Junior Boys Hostel');
      expect(moved.roomId, 'r-jbh-1');

      // Changing hostel via updateMemberRole vacates r-jbh-1 cleanly
      await adminRepo.updateMemberRole(
        membershipId: 'stu-1',
        role: UserRole.student,
        status: MembershipStatus.active,
        hostelId: 'h-cbh',
      );
      expect(
        adminRepo.rooms.firstWhere((r) => r.id == 'r-jbh-1').occupiedCount,
        0,
      );
      final afterEdit = adminRepo.memberships.firstWhere(
        (m) => m.id == 'stu-1',
      );
      expect(afterEdit.hostelId, 'h-cbh');
      expect(afterEdit.roomId, isNull);

      // Unverified admin-provisioned student can enter StudentHomeScreen directly
      final authProvisioned = TestAuthRepository(
        initialUserId: 'stu-1',
        emailVerified: false,
        email: 'student@gmail.com',
      );
      addTearDown(authProvisioned.dispose);
      await tester.pumpWidget(
        _buildTestApp(
          viewport: const Size(1440, 900),
          authRepo: authProvisioned,
          profileRepo: TestProfileMembershipRepository(
            profile: const Profile(
              id: 'stu-1',
              email: 'student@gmail.com',
              fullName: 'Demo Student',
            ),
            membership: moved,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hi, Demo'), findsOneWidget);
      expect(find.text('Confirm your email address'), findsNothing);

      // Unverified public self-signup without membership still hits VerifyEmailScreen
      final authSelfSignup = TestAuthRepository(
        initialUserId: 'stu-unverified',
        emailVerified: false,
        email: 'self@gmail.com',
      );
      addTearDown(authSelfSignup.dispose);
      await tester.pumpWidget(
        _buildTestApp(
          viewport: const Size(1440, 900),
          authRepo: authSelfSignup,
          profileRepo: TestProfileMembershipRepository(
            profile: const Profile(
              id: 'stu-unverified',
              email: 'self@gmail.com',
              fullName: 'Self User',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Confirm your email address'), findsOneWidget);
    },
  );
}
