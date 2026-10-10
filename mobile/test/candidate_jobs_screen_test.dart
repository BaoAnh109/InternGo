import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interngo_mobile/features/auth/auth_providers.dart';
import 'package:interngo_mobile/features/jobs/candidate_jobs_screen.dart';

void main() {
  testWidgets('keeps the Candidate discovery title readable at 390dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseUserProvider.overrideWith(
            (ref) => Stream<firebase.User?>.value(null),
          ),
        ],
        child: const MaterialApp(home: CandidateJobsScreen()),
      ),
    );
    await tester.pump();

    final title = find.text('Khám phá việc làm');
    expect(title, findsOneWidget);
    expect(tester.getSize(title).width, greaterThanOrEqualTo(160));
  });

  testWidgets('keeps every Candidate action in the app-bar menu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firebaseUserProvider.overrideWith(
            (ref) => Stream<firebase.User?>.value(null),
          ),
        ],
        child: const MaterialApp(home: CandidateJobsScreen()),
      ),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pump(const Duration(milliseconds: 350));

    for (final destination in [
      'Hồ sơ ứng viên',
      'Đơn ứng tuyển của tôi',
      'Phỏng vấn của tôi',
      'Tin nhắn',
      'Thông báo',
      'Báo cáo của tôi',
      'Tải lại danh sách',
      'Đăng xuất',
    ]) {
      final menuItemText = find.ancestor(
        of: find.text(destination),
        matching: find.byWidgetPredicate((widget) => widget is PopupMenuItem),
      );
      expect(menuItemText, findsOneWidget, reason: destination);
    }
  });
}
