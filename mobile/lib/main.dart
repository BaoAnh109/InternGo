import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'app/interngo_app.dart';
import 'core/config/build_environment.dart';

export 'app/interngo_app.dart' show MyApp;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final options = BuildEnvironment.firebaseOptions;
  if (options != null) {
    try {
      await Firebase.initializeApp(options: options);
      if (BuildEnvironment.firebaseAuthEmulatorEnabled) {
        await FirebaseAuth.instance.useAuthEmulator(
          BuildEnvironment.firebaseAuthEmulatorHost,
          BuildEnvironment.firebaseAuthEmulatorPort,
        );
      }
    } catch (_) {
      runApp(
        ProviderScope(
          overrides: [
            firebaseInitializationFailedProvider.overrideWithValue(true),
          ],
          child: const MyApp(),
        ),
      );
      return;
    }
  }
  runApp(const ProviderScope(child: MyApp()));
}
