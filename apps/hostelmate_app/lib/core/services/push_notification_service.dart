import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../config/app_config.dart';
import '../models/services_community_models.dart';
import 'push_web_helper_stub.dart'
    if (dart.library.js_interop) 'push_web_helper_web.dart';

const String kAndroidNotificationChannelId = 'hostelmate_alerts';
const String kAndroidNotificationChannelName = 'HostelMate Alerts';
const String kAndroidNotificationChannelDesc =
    'Hostel notices, repair updates, leave approvals, and emergency alerts.';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    try {
      await Firebase.initializeApp();
    } catch (_) {}
  }
}

class PushNotificationService {
  PushNotificationService({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _currentUid;
  String? _currentToken;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenSub;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _inboxBridgeSub;
  final Set<String> _notifiedIds = <String>{};
  bool _initialBridgeBatchHandled = false;

  void Function(String route)? _onNavigate;
  void Function(String title, String body, String route)? _onInAppBanner;

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

  Future<void> initialize({
    required AppConfig config,
    required void Function(String route) onNavigate,
    void Function(String title, String body, String route)? onInAppBanner,
  }) async {
    _onNavigate = onNavigate;
    _onInAppBanner = onInAppBanner;
    if (_initialized || !isFirebaseReady) return;
    _initialized = true;

    if (kIsWeb) {
      await registerPushServiceWorker();
      listenWebServiceWorkerMessages((route) => _onNavigate?.call(route));
    } else {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);
      await _localNotifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (details) {
          final route = details.payload;
          if (route != null && route.isNotEmpty) {
            _onNavigate?.call(route);
          }
        },
      );
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          kAndroidNotificationChannelId,
          kAndroidNotificationChannelName,
          description: kAndroidNotificationChannelDesc,
          importance: Importance.high,
        ),
      );
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    _onMessageSub = FirebaseMessaging.onMessage.listen((message) {
      final title =
          message.notification?.title ??
          message.data['title']?.toString() ??
          'HostelMate';
      final body =
          message.notification?.body ??
          message.data['body']?.toString() ??
          'You have a new hostel update.';
      final route = message.data['route_target']?.toString() ?? '/inbox';
      showForegroundNotification(title: title, body: body, routeTarget: route);
    });

    _onOpenSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
      final route = message.data['route_target']?.toString() ?? '/inbox';
      _onNavigate?.call(route);
    });

    try {
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) {
        final route = initial.data['route_target']?.toString() ?? '/inbox';
        _onNavigate?.call(route);
      }
    } catch (_) {}
  }

  Future<String> getPermissionStatus() async {
    if (kIsWeb) {
      return getWebNotificationPermission();
    }
    if (!isFirebaseReady) return 'unsupported';
    try {
      final settings = await FirebaseMessaging.instance
          .getNotificationSettings();
      return switch (settings.authorizationStatus) {
        AuthorizationStatus.authorized ||
        AuthorizationStatus.provisional => 'granted',
        AuthorizationStatus.denied ||
        AuthorizationStatus.deniedPermanently => 'denied',
        AuthorizationStatus.notDetermined => 'default',
      };
    } catch (_) {
      return 'unsupported';
    }
  }

  Future<String> requestAndRegisterToken({
    required String uid,
    required AppConfig config,
  }) async {
    _currentUid = uid;
    if (!isFirebaseReady) return 'unsupported';

    String status = 'default';
    try {
      if (kIsWeb) {
        await registerPushServiceWorker();
        status = await requestWebNotificationPermission();
      } else {
        final androidPlugin = _localNotifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        await androidPlugin?.requestNotificationsPermission();
      }

      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (!kIsWeb) {
        status = switch (settings.authorizationStatus) {
          AuthorizationStatus.authorized ||
          AuthorizationStatus.provisional => 'granted',
          AuthorizationStatus.denied ||
          AuthorizationStatus.deniedPermanently => 'denied',
          AuthorizationStatus.notDetermined => 'default',
        };
      }

      if (status == 'granted' ||
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        final vapid = config.firebaseWebVapidKey.trim();
        await _tokenRefreshSub?.cancel();
        _tokenRefreshSub = FirebaseMessaging.instance.onRegistered.listen((
          newToken,
        ) {
          final activeUid = _currentUid;
          if (activeUid != null && newToken.isNotEmpty) {
            _saveToken(activeUid, newToken);
          }
        });
        await FirebaseMessaging.instance.register(
          vapidKey: kIsWeb && vapid.isNotEmpty ? vapid : null,
          serviceWorkerScriptPath: kIsWeb ? '/firebase-messaging-sw.js' : null,
        );
      }
    } catch (e) {
      debugPrint('FCM permission/token registration skipped: $e');
    }

    startInboxRealtimeBridge(uid: uid);
    return status;
  }

  void startInboxRealtimeBridge({required String uid}) {
    if (!isFirebaseReady) return;
    _inboxBridgeSub?.cancel();
    _initialBridgeBatchHandled = false;
    _notifiedIds.clear();

    final db = _firestoreOverride ?? FirebaseFirestore.instance;
    _inboxBridgeSub = db
        .collection('notifications')
        .where('user_id', isEqualTo: uid)
        .orderBy('created_at', descending: true)
        .limit(25)
        .snapshots()
        .listen((snapshot) {
          final cutoff = DateTime.now().subtract(const Duration(minutes: 15));
          if (!_initialBridgeBatchHandled) {
            _initialBridgeBatchHandled = true;
            for (final doc in snapshot.docs) {
              _notifiedIds.add(doc.id);
            }
            return;
          }

          for (final change in snapshot.docChanges) {
            if (change.type != DocumentChangeType.added) continue;
            final doc = change.doc;
            if (_notifiedIds.contains(doc.id)) continue;
            _notifiedIds.add(doc.id);
            final data = doc.data();
            if (data == null) continue;
            final item = NotificationItem.fromJson({...data, 'id': doc.id});
            // Suppress stale alerts older than 15 minutes.
            if (item.isRead || item.createdAt.isBefore(cutoff)) continue;
            showForegroundNotification(
              title: item.title,
              body: item.body,
              routeTarget: item.routeTarget ?? '/inbox',
            );
          }
        }, onError: (_) {});
  }

  Future<void> showForegroundNotification({
    required String title,
    required String body,
    String routeTarget = '/inbox',
  }) async {
    _onInAppBanner?.call(title, body, routeTarget);
    if (kIsWeb) {
      await showWebServiceWorkerNotification(
        title: title,
        body: body,
        routeTarget: routeTarget,
      );
      return;
    }
    try {
      await _localNotifications.show(
        id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            kAndroidNotificationChannelId,
            kAndroidNotificationChannelName,
            channelDescription: kAndroidNotificationChannelDesc,
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        payload: routeTarget,
      );
    } catch (_) {}
  }

  Future<void> _saveToken(String uid, String token) async {
    _currentToken = token;
    final tokenId = sha256.convert(utf8.encode(token)).toString();
    final db = _firestoreOverride ?? FirebaseFirestore.instance;
    await db
        .collection('users')
        .doc(uid)
        .collection('fcm_tokens')
        .doc(tokenId)
        .set({
          'token': token,
          'platform': kIsWeb ? 'web' : defaultTargetPlatform.name.toLowerCase(),
          'active': true,
          'updated_at': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  Future<void> unregisterOnSignOut(String? uid) async {
    await _inboxBridgeSub?.cancel();
    _inboxBridgeSub = null;
    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
    final targetUid = uid ?? _currentUid;
    final token = _currentToken;
    _currentUid = null;
    _currentToken = null;
    _notifiedIds.clear();
    _initialBridgeBatchHandled = false;

    if (isFirebaseReady &&
        targetUid != null &&
        targetUid.isNotEmpty &&
        token != null &&
        token.isNotEmpty) {
      try {
        final tokenId = sha256.convert(utf8.encode(token)).toString();
        final db = _firestoreOverride ?? FirebaseFirestore.instance;
        await db
            .collection('users')
            .doc(targetUid)
            .collection('fcm_tokens')
            .doc(tokenId)
            .set({
              'active': false,
              'updated_at': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
      } catch (_) {}
    }
  }

  void dispose() {
    _onMessageSub?.cancel();
    _onOpenSub?.cancel();
    _tokenRefreshSub?.cancel();
    _inboxBridgeSub?.cancel();
  }
}
