import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_config.dart';
import '../models/organization_models.dart';
import '../models/services_community_models.dart';
import '../repositories/firebase_hostelmate_repository.dart';
import '../repositories/hostelmate_repositories.dart';
import '../services/push_notification_service.dart';
import '../services/receipt_pdf_service.dart';

final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});

final pendingPasswordRecoveryProvider = StateProvider<bool>((ref) => false);

final initialAuthCallbackErrorProvider = StateProvider<String?>((ref) => null);

final pushNotificationServiceProvider = Provider<PushNotificationService>((
  ref,
) {
  final service = PushNotificationService();
  ref.onDispose(service.dispose);
  return service;
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository(
    config: ref.watch(appConfigProvider),
    pushService: ref.watch(pushNotificationServiceProvider),
  );
});

final profileMembershipRepositoryProvider =
    Provider<ProfileMembershipRepository>((ref) {
      return FirebaseProfileMembershipRepository();
    });

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return FirebaseAdminRepository();
});

final operationsRepositoryProvider = Provider<OperationsRepository>((ref) {
  return FirebaseOperationsRepository();
});

final messRepositoryProvider = Provider<MessRepository>((ref) {
  return FirebaseMessRepository(config: ref.watch(appConfigProvider));
});

final servicesCommunityRepositoryProvider =
    Provider<ServicesCommunityRepository>((ref) {
      return FirebaseServicesCommunityRepository();
    });

final receiptPdfServiceProvider = Provider<ReceiptPdfService>((ref) {
  return const ReceiptPdfService();
});

final authUserIdProvider = StreamProvider<String?>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.sessionUserIdStream;
});

final currentProfileProvider = FutureProvider<Profile?>((ref) async {
  final userId =
      ref.watch(authUserIdProvider).valueOrNull ??
      ref.watch(authRepositoryProvider).currentUserId;
  if (userId == null) return null;
  return ref.watch(profileMembershipRepositoryProvider).fetchMyProfile();
});

final currentMembershipProvider = FutureProvider<Membership?>((ref) async {
  final userId =
      ref.watch(authUserIdProvider).valueOrNull ??
      ref.watch(authRepositoryProvider).currentUserId;
  if (userId == null) return null;
  return ref.watch(profileMembershipRepositoryProvider).fetchActiveMembership();
});

final notificationsProvider = FutureProvider<List<NotificationItem>>((
  ref,
) async {
  final userId =
      ref.watch(authUserIdProvider).valueOrNull ??
      ref.watch(authRepositoryProvider).currentUserId;
  if (userId == null) return const [];
  return ref.watch(servicesCommunityRepositoryProvider).fetchNotifications();
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final items = ref.watch(notificationsProvider).valueOrNull ?? const [];
  return items.where((n) => !n.isRead).length;
});
