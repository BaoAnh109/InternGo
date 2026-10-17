import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart' as google;

import '../../core/config/build_environment.dart';
import '../../core/network/api_client.dart';
import 'auth_models.dart';
import 'auth_repository.dart';

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(baseUrl: BuildEnvironment.apiBaseUrl),
);

final googleIdentityGatewayProvider = Provider<GoogleIdentityGateway>(
  (ref) => FirebaseGoogleIdentityGateway(
    google.GoogleSignIn.instance,
    serverClientId: BuildEnvironment.googleServerClientId,
  ),
);

final authGatewayProvider = Provider<AuthGateway?>((ref) {
  if (!ref.watch(firebaseClientConfiguredProvider)) return null;
  return FirebaseAuthRepository(
    firebase.FirebaseAuth.instance,
    ref.watch(apiClientProvider),
    ref.watch(googleIdentityGatewayProvider),
  );
});

final firebaseUserProvider = StreamProvider<firebase.User?>((ref) {
  final auth = ref.watch(authGatewayProvider);
  return auth?.authStateChanges ?? Stream<firebase.User?>.value(null);
});

final firebaseIdTokenProvider = FutureProvider<String?>((ref) async {
  final user = await ref.watch(firebaseUserProvider.future);
  return user?.getIdToken();
});

final authSessionProvider = FutureProvider<AccountSession?>((ref) async {
  final user = await ref.watch(firebaseUserProvider.future);
  if (user == null) return null;
  final auth = ref.watch(authGatewayProvider);
  if (auth == null) return null;

  try {
    return await auth.loadCurrentAccount(user);
  } on ApiFailure catch (failure) {
    if (failure.statusCode == 401 &&
        failure.code == 'AUTHENTICATION_REQUIRED') {
      return null;
    }
    rethrow;
  }
});
