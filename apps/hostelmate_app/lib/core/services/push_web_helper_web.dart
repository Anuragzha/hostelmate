import 'dart:js_interop';
import 'package:web/web.dart' as web;

web.ServiceWorkerRegistration? _swRegistration;

Future<void> registerPushServiceWorker() async {
  try {
    final sw = web.window.navigator.serviceWorker;
    _swRegistration = await sw
        .register('/firebase-messaging-sw.js'.toJS)
        .toDart;
  } catch (_) {}
}

Future<String> getWebNotificationPermission() async {
  try {
    return web.Notification.permission;
  } catch (_) {
    return 'unsupported';
  }
}

Future<String> requestWebNotificationPermission() async {
  try {
    final res = await web.Notification.requestPermission().toDart;
    return res.toDart;
  } catch (_) {
    return 'denied';
  }
}

Future<void> showWebServiceWorkerNotification({
  required String title,
  required String body,
  required String routeTarget,
}) async {
  try {
    if (web.Notification.permission != 'granted') return;
    if (_swRegistration == null) {
      await registerPushServiceWorker();
    }
    final reg =
        _swRegistration ??
        await web.window.navigator.serviceWorker.ready.toDart;
    final options = web.NotificationOptions(
      body: body,
      icon: '/icons/Icon-192.png',
      badge: '/icons/Icon-192.png',
      data: {'route_target': routeTarget}.jsify(),
    );
    await reg.showNotification(title, options).toDart;
  } catch (_) {}
}

void listenWebServiceWorkerMessages(void Function(String route) onNavigate) {
  try {
    web.window.navigator.serviceWorker.addEventListener(
      'message',
      ((web.MessageEvent event) {
        final data = event.data.dartify();
        if (data is Map && data['type'] == 'hm_navigate') {
          final route = data['route']?.toString();
          if (route != null && route.isNotEmpty) {
            onNavigate(route);
          }
        }
      }).toJS,
    );
  } catch (_) {}
}
