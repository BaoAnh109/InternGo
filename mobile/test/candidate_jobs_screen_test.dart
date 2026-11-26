import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interngo_mobile/core/config/build_environment.dart';
import 'package:interngo_mobile/features/auth/auth_providers.dart';
import 'package:interngo_mobile/features/jobs/candidate_jobs_screen.dart';
import 'package:interngo_mobile/features/jobs/job_models.dart';
import 'package:interngo_mobile/features/jobs/jobs_providers.dart';
import 'package:interngo_mobile/features/jobs/jobs_repository.dart';

class _FakeJobsRepository extends Fake implements JobsRepository {
  @override
  Future<Map<String, dynamic>> publicBrowseCatalogs() async => {
    'industries': <Map<String, dynamic>>[],
    'workModes': <Map<String, dynamic>>[],
    'jobTypes': <Map<String, dynamic>>[],
  };

  @override
  Future<JobPageModel> browse({
    String? token,
    String? query,
    String? industry,
    String? location,
    String? jobType,
    String? workMode,
    num? salaryMin,
    String sort = 'newest',
    int page = 1,
  }) async => const JobPageModel(
    items: [],
    page: 1,
    pageSize: 20,
    total: 0,
  );
}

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
          jobsRepositoryProvider.overrideWithValue(_FakeJobsRepository()),
          firebaseUserProvider.overrideWith(
            (ref) => Stream<firebase.User?>.value(null),
          ),
        ],
        child: const MaterialApp(home: CandidateJobsScreen()),
      ),
    );
    await tester.pump();

    final title = find.text('InternGo');
    expect(title, findsOneWidget);
    expect(find.text('Chọn lĩnh vực'), findsOneWidget);
    expect(find.text('Việc làm dành cho bạn'), findsOneWidget);
  });

  testWidgets('keeps browsing public and offers optional guest sign-in', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          jobsRepositoryProvider.overrideWithValue(_FakeJobsRepository()),
          firebaseClientConfiguredProvider.overrideWithValue(true),
          firebaseUserProvider.overrideWith(
            (ref) => Stream<firebase.User?>.value(null),
          ),
        ],
        child: const MaterialApp(home: CandidateJobsScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(find.text('Gợi ý'), findsNothing);
    expect(find.byIcon(Icons.more_vert), findsNothing);
  });
}
