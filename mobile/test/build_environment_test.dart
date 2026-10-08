import 'package:flutter_test/flutter_test.dart';
import 'package:interngo_mobile/core/config/build_environment.dart';

void main() {
  test(
    'Auth Emulator config supplies demo options without production app IDs',
    () {
      if (!BuildEnvironment.firebaseAuthEmulatorEnabled) {
        expect(BuildEnvironment.firebaseOptions, isNull);
        return;
      }

      expect(BuildEnvironment.current, AppEnvironment.development);
      expect(BuildEnvironment.firebaseAuthEmulatorEnabled, isTrue);

      final options = BuildEnvironment.firebaseOptions;

      expect(options, isNotNull);
      expect(options!.projectId, 'demo-interngo');
      expect(options.apiKey, 'demo-api-key');
      expect(options.appId, '1:1234567890:android:interngoemulator');
      expect(options.messagingSenderId, '1234567890');
    },
  );
}
