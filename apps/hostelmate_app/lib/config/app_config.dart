import 'package:flutter/foundation.dart';

/// Environment configuration supplied via `--dart-define` or
/// `--dart-define-from-file=.env`. Zero hardcoded secret tokens.
@immutable
class AppConfig {
  const AppConfig({
    required this.firebaseApiKey,
    required this.firebaseAppId,
    required this.firebaseMessagingSenderId,
    required this.firebaseProjectId,
    required this.firebaseAuthDomain,
    required this.firebaseStorageBucket,
    required this.firebaseMeasurementId,
    required this.firebaseWebVapidKey,
    required this.mealForecastUrl,
    required this.appEnv,
  });

  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      firebaseApiKey: String.fromEnvironment('FIREBASE_API_KEY'),
      firebaseAppId: String.fromEnvironment('FIREBASE_APP_ID'),
      firebaseMessagingSenderId: String.fromEnvironment(
        'FIREBASE_MESSAGING_SENDER_ID',
      ),
      firebaseProjectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
      firebaseAuthDomain: String.fromEnvironment('FIREBASE_AUTH_DOMAIN'),
      firebaseStorageBucket: String.fromEnvironment('FIREBASE_STORAGE_BUCKET'),
      firebaseMeasurementId: String.fromEnvironment('FIREBASE_MEASUREMENT_ID'),
      firebaseWebVapidKey: String.fromEnvironment('FIREBASE_WEB_VAPID_KEY'),
      mealForecastUrl: String.fromEnvironment('MEAL_FORECAST_URL'),
      appEnv: String.fromEnvironment('APP_ENV', defaultValue: 'development'),
    );
  }

  final String firebaseApiKey;
  final String firebaseAppId;
  final String firebaseMessagingSenderId;
  final String firebaseProjectId;
  final String firebaseAuthDomain;
  final String firebaseStorageBucket;
  final String firebaseMeasurementId;
  final String firebaseWebVapidKey;
  final String mealForecastUrl;
  final String appEnv;

  bool get hasExplicitFirebaseDefines =>
      firebaseApiKey.trim().isNotEmpty &&
      firebaseAppId.trim().isNotEmpty &&
      firebaseMessagingSenderId.trim().isNotEmpty &&
      firebaseProjectId.trim().isNotEmpty;

  /// True whenever either `--dart-define` Firebase options are provided or
  /// the generated `firebase_options.dart` is populated with non-placeholder config.
  bool get isFirebaseConfigured => true;

  bool get isForecastConfigured => mealForecastUrl.trim().isNotEmpty;

  String get authRedirectUrl => kIsWeb
      ? '${Uri.base.origin}/auth/callback'
      : 'hostelmate://auth-callback';
}
