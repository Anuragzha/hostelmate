import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../../config/app_config.dart';
import '../../firebase_options.dart';

class HmFirebaseException implements Exception {
  const HmFirebaseException(this.message, {this.code});
  final String message;
  final String? code;

  @override
  String toString() => message;
}

class FirebaseBootstrap {
  static Future<bool> ensureInitialized(AppConfig config) async {
    if (Firebase.apps.isNotEmpty) return true;
    try {
      final options = _resolveOptions(config);
      if (options.apiKey.startsWith('PLACEHOLDER_') ||
          options.projectId == 'placeholder-project') {
        return false;
      }
      await Firebase.initializeApp(options: options);
      return true;
    } catch (e) {
      debugPrint('Firebase initialization skipped or failed: $e');
      return false;
    }
  }

  static FirebaseOptions _resolveOptions(AppConfig config) {
    if (kIsWeb && config.hasExplicitFirebaseDefines) {
      return FirebaseOptions(
        apiKey: config.firebaseApiKey.trim(),
        appId: config.firebaseAppId.trim(),
        messagingSenderId: config.firebaseMessagingSenderId.trim(),
        projectId: config.firebaseProjectId.trim(),
        authDomain: config.firebaseAuthDomain.trim().isNotEmpty
            ? config.firebaseAuthDomain.trim()
            : '${config.firebaseProjectId.trim()}.firebaseapp.com',
        storageBucket: config.firebaseStorageBucket.trim().isNotEmpty
            ? config.firebaseStorageBucket.trim()
            : '${config.firebaseProjectId.trim()}.firebasestorage.app',
        measurementId: config.firebaseMeasurementId.trim().isNotEmpty
            ? config.firebaseMeasurementId.trim()
            : null,
      );
    }
    return DefaultFirebaseOptions.currentPlatform;
  }

  static HmFirebaseException mapAuthException(FirebaseAuthException e) {
    final msg = switch (e.code) {
      'user-not-found' => 'No account found with that institutional email.',
      'wrong-password' => 'Incorrect email or password.',
      'invalid-credential' => 'Invalid email or password.',
      'user-disabled' => 'This account has been disabled by administration.',
      'email-already-in-use' =>
        'An account with this email already exists. Please sign in.',
      'weak-password' => 'Password is too weak. Use at least 8 characters.',
      'invalid-email' => 'Enter a valid institutional email address.',
      'too-many-requests' =>
        'Too many attempts. Please wait a moment and try again.',
      'network-request-failed' =>
        'Network error. Check your internet connection and retry.',
      'expired-action-code' =>
        'This verification or recovery link has expired. Request a new one.',
      'invalid-action-code' =>
        'This verification or recovery link is invalid or already used.',
      _ => e.message ?? 'Authentication failed (${e.code}).',
    };
    return HmFirebaseException(msg, code: e.code);
  }
}
