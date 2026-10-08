import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interngo_mobile/core/config/build_environment.dart';
import 'package:interngo_mobile/main.dart';

void main() {
  testWidgets('shows the InternGo development health screen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appEnvironmentProvider.overrideWithValue(AppEnvironment.development),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('InternGo'), findsOneWidget);
    expect(find.text('Kiểm tra kết nối API'), findsOneWidget);
  });

  testWidgets('does not expose diagnostics in production', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appEnvironmentProvider.overrideWithValue(AppEnvironment.production),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ứng dụng chưa được cấu hình'), findsOneWidget);
    expect(find.text('Kiểm tra kết nối API'), findsNothing);
  });
}
