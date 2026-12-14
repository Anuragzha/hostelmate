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
import 'package:hostelmate_app/core/models/user_role.dart';
import 'package:hostelmate_app/core/providers/app_providers.dart';
import 'package:hostelmate_app/main.dart';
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

Future<void> _saveScreenshot(WidgetTester tester, String filename) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byType(RepaintBoundary).first,
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData != null) {
      final file = File('../../qa_screenshots/$filename');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(byteData.buffer.asUint8List());
    }
  });
}

void main() {
  testWidgets(
    'Visual QA captures at 360x800, 390x844, 430x932, 768x1024, 1440x900',
    (tester) async {
      await tester.runAsync(_loadBundledInterFonts);
      addTearDown(tester.view.resetPhysicalSize);

      // 1. Welcome & Sign-In at 390x844
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      final unauth = TestAuthRepository();
      addTearDown(unauth.dispose);
      await tester.pumpWidget(
        ProviderScope(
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
            authRepositoryProvider.overrideWithValue(unauth),
            profileMembershipRepositoryProvider.overrideWithValue(
              TestProfileMembershipRepository(),
            ),
          ],
          child: const RepaintBoundary(child: HostelMateApp()),
        ),
      );
      await tester.pumpAndSettle();
      final ctx = tester.element(find.byType(HostelMateApp));
      await tester.runAsync(
        () => precacheImage(const AssetImage(HmAssets.campusWelcome), ctx),
      );
      await tester.pumpAndSettle();
      await _saveScreenshot(tester, '01_welcome_390x844.png');

      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      await _saveScreenshot(tester, '01_signin_390x844.png');

      // 2. Student Home (with isolated test records) at 360x800 & 430x932
      for (final size in [const Size(360, 800), const Size(430, 932)]) {
        tester.view.physicalSize = size;
        final auth = TestAuthRepository(
          initialUserId: 'stu-qa',
          email: 'qa.resident@univ.example',
        );
        await tester.pumpWidget(
          ProviderScope(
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
              authRepositoryProvider.overrideWithValue(auth),
              profileMembershipRepositoryProvider.overrideWithValue(
                TestProfileMembershipRepository(
                  profile: const Profile(
                    id: 'stu-qa',
                    email: 'qa.resident@univ.example',
                    fullName: 'Resident QA',
                    studentRollNo: 'HM-QA-104',
                    program: 'B.Tech',
                    batch: '2026',
                  ),
                  membership: const Membership(
                    id: 'm-qa',
                    userId: 'stu-qa',
                    organizationId: 'org-qa',
                    role: UserRole.student,
                    status: MembershipStatus.active,
                    hostelId: 'h-qa',
                    hostelName: 'Campus Hostel',
                    blockName: 'Block A',
                    roomId: 'r-qa',
                    roomNumber: 'A-204',
                  ),
                ),
              ),
              messRepositoryProvider.overrideWithValue(
                TestMessRepository(
                  schedules: [
                    MealSchedule(
                      id: 'meal-1',
                      hostelId: 'h-qa',
                      serviceDate: DateTime(2026, 12, 14),
                      mealType: MealType.dinner,
                      items: const ['Dal', 'Rice', 'Roti'],
                      startTime: '7:30 PM',
                      endTime: '9:30 PM',
                      bookingCutoffAt: DateTime(2026, 12, 14, 17, 30),
                    ),
                  ],
                ),
              ),
              operationsRepositoryProvider.overrideWithValue(
                TestOperationsRepository(
                  gatePass: GatePass(
                    id: 'gp-qa',
                    leaveRequestId: 'lv-qa',
                    qrToken: 'hm_gp_qa_isolated_token_001',
                    studentName: 'Resident QA',
                    roomLabel: 'A-204',
                    validFrom: DateTime(2026, 12, 14, 9, 0),
                    validUntil: DateTime(2026, 12, 16, 21, 0),
                    status: GatePassStatus.active,
                  ),
                ),
              ),
              servicesCommunityRepositoryProvider.overrideWithValue(
                TestServicesCommunityRepository(),
              ),
            ],
            child: const RepaintBoundary(child: HostelMateApp()),
          ),
        );
        await tester.pumpAndSettle();
        await _saveScreenshot(
          tester,
          '01_student_home_${size.width.toInt()}x${size.height.toInt()}.png',
        );
        if (size.width == 360) {
          await tester.tap(find.text('Services'));
          await tester.pumpAndSettle();
          await _saveScreenshot(tester, '04_student_services_360x800.png');

          await tester.tap(find.text('Repairs'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('New Repair Request'));
          await tester.pumpAndSettle();
          await _saveScreenshot(tester, '02_new_repair_360x800.png');
          await tester.pageBack();
          await tester.pumpAndSettle();
          await tester.pageBack();
          await tester.pumpAndSettle();

          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('Gate Pass'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(find.text('Gate Pass'));
          await tester.pumpAndSettle();
          await _saveScreenshot(tester, '03_gate_pass_360x800.png');
          await tester.pageBack();
          await tester.pumpAndSettle();

          await tester.tap(find.text('Profile'));
          await tester.pumpAndSettle();
          await _saveScreenshot(tester, '01_profile_360x800.png');
          await tester.tap(find.text('View digital ID'));
          await tester.pumpAndSettle();
          await _saveScreenshot(tester, '03_digital_id_360x800.png');
        }
        auth.dispose();
      }

      // 2b. Desktop Student Services Hub & Community Hub (Boards 12 & 13) at 1440x900
      tester.view.physicalSize = const Size(1440, 900);
      final stuHubAuth = TestAuthRepository(
        initialUserId: 'stu-hub-qa',
        email: 'hub.qa@univ.example',
      );
      await tester.pumpWidget(
        ProviderScope(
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
            authRepositoryProvider.overrideWithValue(stuHubAuth),
            profileMembershipRepositoryProvider.overrideWithValue(
              TestProfileMembershipRepository(
                profile: const Profile(
                  id: 'stu-hub-qa',
                  email: 'hub.qa@univ.example',
                  fullName: 'Resident QA',
                ),
                membership: const Membership(
                  id: 'm-hub-qa',
                  userId: 'stu-hub-qa',
                  organizationId: 'org-qa',
                  role: UserRole.student,
                  status: MembershipStatus.active,
                  hostelId: 'h-qa',
                  hostelName: 'Campus Hostel',
                  roomId: 'r-qa',
                  roomNumber: 'A-204',
                ),
              ),
            ),
            servicesCommunityRepositoryProvider.overrideWithValue(
              TestServicesCommunityRepository(),
            ),
            operationsRepositoryProvider.overrideWithValue(
              TestOperationsRepository(),
            ),
            messRepositoryProvider.overrideWithValue(TestMessRepository()),
          ],
          child: const RepaintBoundary(child: HostelMateApp()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Services'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Services Hub'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _saveScreenshot(tester, '12_services_hub_1440x900.png');
      await tester.tap(find.text('Services'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Community Hub'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _saveScreenshot(tester, '13_community_hub_1440x900.png');
      stuHubAuth.dispose();

      // 3. Admin & Warden & Maintenance & Mess Dashboards at 768x1024 and 1440x900
      for (final spec in [
        (UserRole.superAdmin, const Size(1440, 900), '08_admin_1440x900.png'),
        (UserRole.superAdmin, const Size(768, 1024), '08_admin_768x1024.png'),
        (UserRole.warden, const Size(1440, 900), '09_warden_1440x900.png'),
        (
          UserRole.maintenance,
          const Size(1440, 900),
          '10_maintenance_1440x900.png',
        ),
        (UserRole.messManager, const Size(1440, 900), '11_mess_1440x900.png'),
      ]) {
        tester.view.physicalSize = spec.$2;
        final auth = TestAuthRepository(
          initialUserId: 'staff-qa',
          email: 'staff.qa@univ.example',
        );
        await tester.pumpWidget(
          ProviderScope(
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
              authRepositoryProvider.overrideWithValue(auth),
              profileMembershipRepositoryProvider.overrideWithValue(
                TestProfileMembershipRepository(
                  profile: const Profile(
                    id: 'staff-qa',
                    email: 'staff.qa@univ.example',
                    fullName: 'Staff QA',
                  ),
                  membership: Membership(
                    id: 'm-staff-qa',
                    userId: 'staff-qa',
                    organizationId: 'org-qa',
                    role: spec.$1,
                    status: MembershipStatus.active,
                    hostelId: 'h-qa',
                    hostelName: 'Campus Hostel',
                  ),
                ),
              ),
              adminRepositoryProvider.overrideWithValue(
                TestAdminRepository(
                  hostels: [
                    Hostel(
                      id: 'h-qa',
                      organizationId: 'org-qa',
                      name: 'Campus Hostel',
                      code: 'CH1',
                      location: 'North Zone',
                      totalCapacity: 40,
                      createdAt: DateTime(2026, 1, 1),
                    ),
                  ],
                ),
              ),
              operationsRepositoryProvider.overrideWithValue(
                TestOperationsRepository(),
              ),
              messRepositoryProvider.overrideWithValue(TestMessRepository()),
              servicesCommunityRepositoryProvider.overrideWithValue(
                TestServicesCommunityRepository(),
              ),
            ],
            child: const RepaintBoundary(child: HostelMateApp()),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await _saveScreenshot(tester, spec.$3);
        auth.dispose();
      }
    },
  );
}
