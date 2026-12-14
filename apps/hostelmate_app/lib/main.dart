import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hostelmate_design_system/hostelmate_design_system.dart';
import 'config/url_strategy_stub.dart'
    if (dart.library.js_interop) 'config/url_strategy_web.dart';
import 'core/firebase/firebase_bootstrap.dart';
import 'core/providers/app_providers.dart';
import 'routing/app_router.dart';

final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureWebUrlStrategy();

  final container = ProviderContainer();
  final config = container.read(appConfigProvider);
  await FirebaseBootstrap.ensureInitialized(config);
  final pushService = container.read(pushNotificationServiceProvider);

  await pushService.initialize(
    config: config,
    onNavigate: (route) {
      container.read(appRouterProvider).go(route);
    },
    onInAppBanner: (title, body, route) {
      container.invalidate(notificationsProvider);
      rootScaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('$title: $body'),
          action: SnackBarAction(
            label: 'View',
            onPressed: () => container.read(appRouterProvider).go(route),
          ),
        ),
      );
    },
  );
  await container.read(authRepositoryProvider).restoreSession();

  if (kIsWeb) {
    final uri = Uri.base;
    final hasCallbackParams =
        uri.queryParameters.containsKey('oobCode') ||
        uri.queryParameters.containsKey('error') ||
        uri.fragment.contains('error=');
    if (hasCallbackParams) {
      try {
        final callbackType = await container
            .read(authRepositoryProvider)
            .handleAuthCallbackUri(uri);
        if (callbackType == 'recovery') {
          container.read(pendingPasswordRecoveryProvider.notifier).state = true;
        }
      } catch (e) {
        container.read(initialAuthCallbackErrorProvider.notifier).state = e
            .toString();
      }
    }
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const HostelMateApp(),
    ),
  );
}

class HostelMateApp extends ConsumerWidget {
  const HostelMateApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'HostelMate',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      theme: HmTheme.light(),
      routerConfig: router,
    );
  }
}
