Future<void> registerPushServiceWorker() async {}

Future<String> getWebNotificationPermission() async => 'unsupported';

Future<String> requestWebNotificationPermission() async => 'unsupported';

Future<void> showWebServiceWorkerNotification({
  required String title,
  required String body,
  required String routeTarget,
}) async {}

void listenWebServiceWorkerMessages(void Function(String route) onNavigate) {}
