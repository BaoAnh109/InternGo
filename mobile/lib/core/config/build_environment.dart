import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppEnvironment { development, production }

abstract final class BuildEnvironment {
  /// Set this to the backend API base, including its `/api` prefix.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:4000/api',
  );
  static const _firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _firebaseMessagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const _firebaseProjectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
  );
  static const _firebaseStorageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
  );
  static const _firebaseAuthDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
  );
  static const _environment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );
  static const _useFirebaseAuthEmulator = bool.fromEnvironment(
    'USE_FIREBASE_AUTH_EMULATOR',
    defaultValue: true,
  );
  static const firebaseAuthEmulatorHost = String.fromEnvironment(
    'FIREBASE_AUTH_EMULATOR_HOST',
    defaultValue: '10.0.2.2',
  );
  static const firebaseAuthEmulatorPort = int.fromEnvironment(
    'FIREBASE_AUTH_EMULATOR_PORT',
    defaultValue: 9099,
  );

  static AppEnvironment get current => _environment == 'development'
      ? AppEnvironment.development
      : AppEnvironment.production;

  static bool get firebaseAuthEmulatorEnabled =>
      current == AppEnvironment.development && _useFirebaseAuthEmulator;

  static FirebaseOptions? get firebaseOptions {
    if (firebaseAuthEmulatorEnabled) {
      // Firebase's client SDK still requires options when using an emulator.
      // Use safe demo identifiers for values omitted from local development.
      return FirebaseOptions(
        apiKey: _firebaseApiKey.isEmpty ? 'demo-api-key' : _firebaseApiKey,
        appId: _firebaseAppId.isEmpty
            ? '1:1234567890:android:interngoemulator'
            : _firebaseAppId,
        messagingSenderId: _firebaseMessagingSenderId.isEmpty
            ? '1234567890'
            : _firebaseMessagingSenderId,
        projectId: _firebaseProjectId.isEmpty
            ? 'demo-interngo'
            : _firebaseProjectId,
        authDomain: _firebaseAuthDomain.isEmpty ? null : _firebaseAuthDomain,
        storageBucket: _firebaseStorageBucket.isEmpty
            ? 'demo-interngo.appspot.com'
            : _firebaseStorageBucket,
      );
    }
    if (_firebaseApiKey.isEmpty ||
        _firebaseAppId.isEmpty ||
        _firebaseMessagingSenderId.isEmpty ||
        _firebaseProjectId.isEmpty) {
      return null;
    }
    return FirebaseOptions(
      apiKey: _firebaseApiKey,
      appId: _firebaseAppId,
      messagingSenderId: _firebaseMessagingSenderId,
      projectId: _firebaseProjectId,
      authDomain: _firebaseAuthDomain.isEmpty ? null : _firebaseAuthDomain,
      storageBucket: _firebaseStorageBucket.isEmpty
          ? null
          : _firebaseStorageBucket,
    );
  }
}

final appEnvironmentProvider = Provider<AppEnvironment>(
  (ref) => BuildEnvironment.current,
);
final firebaseInitializationFailedProvider = Provider<bool>((ref) => false);
final firebaseClientConfiguredProvider = Provider<bool>(
  (ref) => Firebase.apps.isNotEmpty,
);
