import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import '../core/models/mess_models.dart';
import '../core/models/user_role.dart';
import '../core/providers/app_providers.dart';
import '../features/admin/admin_dashboard_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/onboarding_screens.dart';
import '../features/auth/sign_in_screen.dart';
import '../features/auth/welcome_screen.dart';
import '../features/inbox/inbox_screen.dart';
import '../features/maintenance/maintenance_dashboard_screen.dart';
import '../features/mess/mess_dashboard_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/student/community_hub_screens.dart';
import '../features/student/desktop_student_hubs.dart';
import '../features/student/laundry_fees_visitors_screens.dart';
import '../features/student/leave_gate_id_screens.dart';
import '../features/student/mess_student_screens.dart';
import '../features/student/repair_screens.dart';
import '../features/student/student_home_screen.dart';
import '../features/student/student_services_screen.dart';
import '../features/warden/warden_dashboard_screen.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen(authUserIdProvider, (_, _) => notifyListeners());
    ref.listen(currentMembershipProvider, (_, _) => notifyListeners());
    ref.listen(pendingPasswordRecoveryProvider, (_, _) => notifyListeners());
    ref.listen(initialAuthCallbackErrorProvider, (_, _) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/welcome',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final authRepo = ref.read(authRepositoryProvider);
      final userId = authRepo.currentUserId;
      final callbackError = ref.read(initialAuthCallbackErrorProvider);
      final pendingRecovery = ref.read(pendingPasswordRecoveryProvider);
      final publicPaths = {
        '/welcome',
        '/sign-in',
        '/auth/forgot-password',
        '/auth/verify-email',
        '/auth/callback',
        '/auth/reset-password',
        '/onboarding/hostel-code',
        '/onboarding/setup-organization',
      };

      if (callbackError != null && loc != '/auth/callback') {
        return '/auth/callback';
      }

      if (pendingRecovery && loc != '/auth/reset-password') {
        return '/auth/reset-password';
      }

      if (loc == '/auth/callback' || loc == '/auth/reset-password') {
        return null;
      }

      if (userId == null) {
        if (publicPaths.contains(loc)) return null;
        return '/welcome';
      }

      final membershipAsync = ref.read(currentMembershipProvider);
      if (!authRepo.isEmailVerified) {
        if (membershipAsync.isLoading && !membershipAsync.hasValue) {
          return null;
        }
        final m = membershipAsync.valueOrNull;
        final allowProvisioned =
            m != null &&
            m.status == MembershipStatus.active &&
            m.adminProvisioned;
        if (!allowProvisioned) {
          return loc == '/auth/verify-email' ? null : '/auth/verify-email';
        }
      }

      if (membershipAsync.isLoading && !membershipAsync.hasValue) {
        return null;
      }

      final membership = membershipAsync.valueOrNull;
      if (membership == null) {
        if (loc == '/onboarding/hostel-code' ||
            loc == '/onboarding/pending' ||
            loc == '/onboarding/setup-organization') {
          return null;
        }
        return '/onboarding/hostel-code';
      }

      if (membership.status != MembershipStatus.active) {
        if (loc == '/onboarding/pending') return null;
        return '/onboarding/pending';
      }

      if (loc == '/welcome' ||
          loc == '/sign-in' ||
          loc == '/onboarding/pending' ||
          loc == '/onboarding/hostel-code') {
        return membership.role.homeRoute;
      }

      // Strict role-based route guard (no cross-role route leakage).
      if (loc.startsWith('/admin') && membership.role != UserRole.superAdmin) {
        return membership.role.homeRoute;
      }
      if (loc.startsWith('/warden') &&
          membership.role != UserRole.warden &&
          membership.role != UserRole.superAdmin) {
        return membership.role.homeRoute;
      }
      if (loc.startsWith('/maintenance') &&
          membership.role != UserRole.maintenance &&
          membership.role != UserRole.superAdmin) {
        return membership.role.homeRoute;
      }
      if (loc.startsWith('/mess') &&
          membership.role != UserRole.messManager &&
          membership.role != UserRole.superAdmin) {
        return membership.role.homeRoute;
      }
      if (loc.startsWith('/student') && membership.role != UserRole.student) {
        return membership.role.homeRoute;
      }

      return null;
    },
    routes: [
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/sign-in', builder: (_, _) => const SignInScreen()),
      GoRoute(
        path: '/auth/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/auth/verify-email',
        builder: (_, _) => const VerifyEmailScreen(),
      ),
      GoRoute(
        path: '/auth/callback',
        builder: (_, state) => AuthCallbackScreen(callbackUri: state.uri),
      ),
      GoRoute(
        path: '/auth/reset-password',
        builder: (_, _) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/onboarding/hostel-code',
        builder: (_, _) => const HostelCodeOnboardingScreen(),
      ),
      GoRoute(
        path: '/onboarding/pending',
        builder: (_, _) => const PendingApprovalScreen(),
      ),
      GoRoute(
        path: '/onboarding/setup-organization',
        builder: (_, _) => const SetupOrganizationScreen(),
      ),

      // Canonical Mobile 4-Tab Shell: Home / Services / Inbox / Profile
      ShellRoute(
        builder: (context, state, child) {
          return _StudentMobileShellWrapper(
            location: state.matchedLocation,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: '/student/home',
            builder: (_, _) => const StudentHomeScreen(),
          ),
          GoRoute(
            path: '/student/services',
            builder: (_, _) => const StudentServicesScreen(),
          ),
          GoRoute(path: '/inbox', builder: (_, _) => const InboxScreen()),
          GoRoute(
            path: '/student/profile',
            builder: (_, _) => const MobileProfileScreen(),
          ),
        ],
      ),

      // Student Sub-Routes
      GoRoute(
        path: '/student/repairs',
        builder: (_, _) => const RepairsListScreen(),
      ),
      GoRoute(
        path: '/student/repairs/new',
        builder: (_, _) => const NewRepairScreen(),
      ),
      GoRoute(
        path: '/student/repairs/:id',
        builder: (_, state) =>
            RepairDetailScreen(repairId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/student/leave/new',
        builder: (_, _) => const ApplyLeaveScreen(),
      ),
      GoRoute(
        path: '/student/gate-pass',
        builder: (_, _) => const GatePassScreen(),
      ),
      GoRoute(path: '/student/id', builder: (_, _) => const DigitalIdScreen()),
      GoRoute(
        path: '/student/room',
        builder: (_, _) => const RoomDetailsScreen(),
      ),
      GoRoute(path: '/student/mess', builder: (_, _) => const MessMenuScreen()),
      GoRoute(
        path: '/student/mess/feedback',
        builder: (_, state) => MealFeedbackScreen(
          schedule: state.extra is MealSchedule
              ? state.extra as MealSchedule
              : null,
        ),
      ),
      GoRoute(
        path: '/student/laundry',
        builder: (_, _) => const LaundryTrackingScreen(),
      ),
      GoRoute(
        path: '/student/fees',
        builder: (_, _) => const HostelFeesScreen(),
      ),
      GoRoute(
        path: '/student/visitors',
        builder: (_, _) => const VisitorRegistrationScreen(),
      ),
      GoRoute(
        path: '/student/community',
        builder: (_, _) => const StudentCommunityScreen(),
      ),
      GoRoute(
        path: '/student/marketplace',
        builder: (_, _) => const MarketplaceScreen(),
      ),
      GoRoute(
        path: '/student/lost-found',
        builder: (_, _) => const LostFoundScreen(),
      ),
      GoRoute(
        path: '/student/expenses',
        builder: (_, _) => const SharedExpensesScreen(),
      ),
      GoRoute(
        path: '/student/emergency',
        builder: (_, _) => const EmergencyHelpScreen(),
      ),
      GoRoute(
        path: '/student/services-hub',
        builder: (_, _) => const StudentServicesHubScreen(),
      ),
      GoRoute(
        path: '/student/community-hub',
        builder: (_, _) => const StudentCommunityHubScreen(),
      ),

      // Super Admin Routes
      GoRoute(
        path: '/admin/overview',
        builder: (_, _) => const AdminDashboardScreen(initialTab: 0),
      ),
      GoRoute(
        path: '/admin/hostels',
        builder: (_, _) => const AdminDashboardScreen(initialTab: 1),
      ),
      GoRoute(
        path: '/admin/people',
        builder: (_, _) => const AdminDashboardScreen(initialTab: 2),
      ),
      GoRoute(
        path: '/admin/profile',
        builder: (_, _) => const AdminDashboardScreen(initialTab: 3),
      ),

      // Warden Routes
      GoRoute(
        path: '/warden/home',
        builder: (_, _) => const WardenDashboardScreen(initialTab: 0),
      ),
      GoRoute(
        path: '/warden/students',
        builder: (_, _) => const WardenDashboardScreen(initialTab: 1),
      ),
      GoRoute(
        path: '/warden/requests',
        builder: (_, _) => const WardenDashboardScreen(initialTab: 2),
      ),
      GoRoute(
        path: '/warden/profile',
        builder: (_, _) => const WardenDashboardScreen(initialTab: 3),
      ),

      // Maintenance Routes
      GoRoute(
        path: '/maintenance/home',
        builder: (_, _) => const MaintenanceDashboardScreen(initialTab: 0),
      ),
      GoRoute(
        path: '/maintenance/jobs',
        builder: (_, _) => const MaintenanceDashboardScreen(initialTab: 1),
      ),
      GoRoute(
        path: '/maintenance/history',
        builder: (_, _) => const MaintenanceDashboardScreen(initialTab: 2),
      ),
      GoRoute(
        path: '/maintenance/profile',
        builder: (_, _) => const MaintenanceDashboardScreen(initialTab: 3),
      ),

      // Mess Manager Routes
      GoRoute(
        path: '/mess/overview',
        builder: (_, _) => const MessDashboardScreen(initialTab: 0),
      ),
      GoRoute(
        path: '/mess/menu',
        builder: (_, _) => const MessDashboardScreen(initialTab: 1),
      ),
      GoRoute(
        path: '/mess/stock',
        builder: (_, _) => const MessDashboardScreen(initialTab: 2),
      ),
      GoRoute(
        path: '/mess/profile',
        builder: (_, _) => const MessDashboardScreen(initialTab: 3),
      ),
    ],
  );
});

class _StudentMobileShellWrapper extends ConsumerWidget {
  const _StudentMobileShellWrapper({
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationsCountProvider);
    final role =
        ref.watch(currentMembershipProvider).valueOrNull?.role ??
        UserRole.student;

    final idx = switch (location) {
      '/student/home' => 0,
      '/student/services' => 1,
      '/inbox' => 2,
      '/student/profile' => 3,
      _ => 0,
    };

    return HmMobileRootShell(
      currentIndex: idx,
      items: [
        const HmNavItem(
          label: 'Home',
          icon: HmIcon.home,
          activeIcon: HmIcon.homeActive,
        ),
        const HmNavItem(
          label: 'Services',
          icon: HmIcon.services,
          activeIcon: HmIcon.servicesActive,
        ),
        HmNavItem(
          label: 'Inbox',
          icon: HmIcon.inbox,
          activeIcon: HmIcon.inboxActive,
          badgeCount: unread,
        ),
        const HmNavItem(
          label: 'Profile',
          icon: HmIcon.profile,
          activeIcon: HmIcon.profileActive,
        ),
      ],
      onTap: (i) {
        if (role.isStaff) {
          switch (i) {
            case 0:
              context.go(role.homeRoute);
            case 2:
              context.go('/inbox');
            default:
              context.go(role.homeRoute);
          }
          return;
        }
        switch (i) {
          case 0:
            context.go('/student/home');
          case 1:
            context.go('/student/services');
          case 2:
            context.go('/inbox');
          case 3:
            context.go('/student/profile');
        }
      },
      body: child,
    );
  }
}
