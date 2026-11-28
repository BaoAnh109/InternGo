import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/config/build_environment.dart';
import '../features/auth/auth_models.dart';
import '../features/auth/auth_providers.dart';
import '../features/auth/auth_route_policy.dart';
import '../features/auth/auth_screens.dart';
import '../features/diagnostics/diagnostic_screen.dart';
import '../features/jobs/candidate_jobs_screen.dart';
import '../features/chat/conversation_list_screen.dart';
import '../features/chat/chat_thread_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/notifications/notification_push_service.dart';
import '../features/notifications/notification_providers.dart';
import '../features/reports/report_screens.dart';
import '../features/profile/candidate_profile_screen.dart';
import '../features/company/company_screens.dart';
import '../features/jobs/recruiter_job_screens.dart';
import '../features/jobs/recruiter_talent_screen.dart';
import '../features/applications/application_screens.dart';
import '../features/applications/application_pdf_viewer.dart';
import '../features/interviews/interview_screens.dart';
import '../features/admin/admin_audit_screen.dart';
import '../features/admin/admin_operations_screen.dart';
import 'theme.dart';
import 'theme_provider.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefreshNotifier();
  ref.listen(firebaseUserProvider, (previous, next) => refresh.refresh());
  ref.listen(authSessionProvider, (previous, next) => refresh.refresh());
  ref.listen(
    firebaseClientConfiguredProvider,
    (previous, next) => refresh.refresh(),
  );
  ref.listen(
    firebaseInitializationFailedProvider,
    (previous, next) => refresh.refresh(),
  );

  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final firebaseUser = ref.read(firebaseUserProvider);
      final session = ref.read(authSessionProvider);
      return authRouteRedirect(
        location: state.matchedLocation,
        firebaseConfigured: ref.read(firebaseClientConfiguredProvider),
        initializationFailed: ref.read(firebaseInitializationFailedProvider),
        firebaseLoading: firebaseUser.isLoading,
        firebaseFailed: firebaseUser.hasError,
        authenticated: firebaseUser.asData?.value != null,
        accountLoading: session.isLoading,
        accountFailed: session.hasError,
        account: session.asData?.value,
        redirectLocation: state.uri.queryParameters['redirect'],
      );
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const AppEntryScreen()),
      GoRoute(
        path: '/login',
        builder: (context, state) => SignInScreen(
          redirectLocation: state.uri.queryParameters['redirect'],
        ),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => SignUpScreen(
          redirectLocation: state.uri.queryParameters['redirect'],
        ),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) => PasswordResetScreen(
          redirectLocation: state.uri.queryParameters['redirect'],
        ),
      ),
      GoRoute(
        path: '/verify-email',
        builder: (context, state) => const EmailVerificationScreen(),
      ),
      GoRoute(
        path: '/auth-error',
        builder: (context, state) => const AuthErrorScreen(),
      ),
      GoRoute(
        path: UserRole.candidate.homePath,
        builder: (context, state) => const CandidateJobsScreen(),
      ),
      GoRoute(
        path: '/candidate/saved',
        builder: (context, state) =>
            const CandidateJobsScreen(showSavedOnly: true),
      ),
      GoRoute(
        path: '/candidate/profile',
        builder: (context, state) => const CandidateProfileScreen(),
      ),
      GoRoute(
        path: '/candidate/jobs/:jobId',
        builder: (context, state) => CandidateJobDetailScreen(
          jobId: state.pathParameters['jobId']!,
          wasSaved: state.extra == true,
        ),
      ),
      GoRoute(
        path: '/candidate/jobs/:jobId/apply',
        builder: (context, state) =>
            ApplyToJobScreen(jobId: state.pathParameters['jobId']!),
      ),
      GoRoute(
        path: '/candidate/applications',
        builder: (context, state) =>
            const ApplicationsScreen(role: UserRole.candidate),
      ),
      GoRoute(
        path: '/candidate/applications/:applicationId',
        builder: (context, state) => ApplicationDetailScreen(
          applicationId: state.pathParameters['applicationId']!,
          role: UserRole.candidate,
        ),
      ),
      GoRoute(
        path: '/candidate/applications/:applicationId/snapshot/:fileId',
        builder: (context, state) => ApplicationSnapshotPdfScreen(
          fileId: state.pathParameters['fileId']!,
        ),
      ),
      GoRoute(
        path: '/candidate/interviews',
        builder: (context, state) =>
            const InterviewsScreen(role: UserRole.candidate),
      ),
      GoRoute(
        path: '/candidate/interviews/:interviewId',
        builder: (context, state) => InterviewDetailScreen(
          interviewId: state.pathParameters['interviewId']!,
          role: UserRole.candidate,
        ),
      ),
      GoRoute(
        path: '/candidate/jobs/:jobId/chat',
        builder: (context, state) =>
            ChatThreadScreen(jobId: state.pathParameters['jobId']!),
      ),
      GoRoute(
        path: '/candidate/jobs/:jobId/report',
        builder: (context, state) =>
            SubmitReportScreen(jobId: state.pathParameters['jobId']!),
      ),
      GoRoute(
        path: '/candidate/jobs/reports',
        builder: (context, state) => const MyReportsScreen(),
      ),
      GoRoute(
        path: '/conversations',
        builder: (context, state) => const ConversationListScreen(),
      ),
      GoRoute(
        path: '/conversations/:conversationId',
        builder: (context, state) => ChatThreadScreen(
          conversationId: state.pathParameters['conversationId']!,
        ),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: UserRole.recruiter.homePath,
        builder: (context, state) =>
            const RoleHomeScreen(role: UserRole.recruiter),
      ),
      GoRoute(
        path: '/recruiter/company',
        builder: (context, state) => const CompanyManagementScreen(),
      ),
      GoRoute(
        path: '/recruiter/company/:companyId/notices',
        builder: (context, state) => CompanyModerationNoticesScreen(
          companyId: state.pathParameters['companyId']!,
        ),
      ),
      GoRoute(
        path: '/recruiter/jobs',
        builder: (context, state) => const RecruiterJobsScreen(),
      ),
      GoRoute(
        path: '/recruiter/talent',
        builder: (context, state) => const RecruiterTalentScreen(),
      ),
      GoRoute(
        path: '/recruiter/companies/:companyId/jobs/new',
        builder: (context, state) => RecruiterJobEditorScreen(
          companyId: state.pathParameters['companyId']!,
        ),
      ),
      GoRoute(
        path: '/recruiter/jobs/:jobId/edit',
        builder: (context, state) =>
            RecruiterJobEditorScreen(jobId: state.pathParameters['jobId']!),
      ),
      GoRoute(
        path: '/recruiter/applications',
        builder: (context, state) =>
            const ApplicationsScreen(role: UserRole.recruiter),
      ),
      GoRoute(
        path: '/recruiter/applications/:applicationId',
        builder: (context, state) => ApplicationDetailScreen(
          applicationId: state.pathParameters['applicationId']!,
          role: UserRole.recruiter,
        ),
      ),
      GoRoute(
        path: '/recruiter/applications/:applicationId/snapshot/:fileId',
        builder: (context, state) => ApplicationSnapshotPdfScreen(
          fileId: state.pathParameters['fileId']!,
        ),
      ),
      GoRoute(
        path: '/recruiter/applications/:applicationId/interviews/new',
        builder: (context, state) => ScheduleInterviewScreen(
          applicationId: state.pathParameters['applicationId']!,
        ),
      ),
      GoRoute(
        path: '/recruiter/interviews',
        builder: (context, state) =>
            const InterviewsScreen(role: UserRole.recruiter),
      ),
      GoRoute(
        path: '/recruiter/interviews/:interviewId',
        builder: (context, state) => InterviewDetailScreen(
          interviewId: state.pathParameters['interviewId']!,
          role: UserRole.recruiter,
        ),
      ),
      GoRoute(
        path: UserRole.admin.homePath,
        builder: (context, state) => const RoleHomeScreen(role: UserRole.admin),
      ),
      GoRoute(
        path: '/admin/reports',
        builder: (context, state) => const AdminReportsScreen(),
      ),
      GoRoute(
        path: '/admin/reports/:reportId/conversations/:conversationId',
        builder: (context, state) => AdminCaseConversationScreen(
          caseId: state.pathParameters['reportId']!,
          conversationId: state.pathParameters['conversationId']!,
          supportReason: state.extra as String? ?? '',
        ),
      ),
      GoRoute(
        path: '/admin/reports/:reportId',
        builder: (context, state) => AdminReportDetailScreen(
          reportId: state.pathParameters['reportId']!,
        ),
      ),
      GoRoute(
        path: '/admin/audit-logs',
        builder: (context, state) => const AdminAuditScreen(),
      ),
      GoRoute(
        path: '/admin/company-transfer',
        builder: (context, state) => const AdminCompanyTransferScreen(),
      ),
      GoRoute(
        path: '/admin/company-verification',
        builder: (context, state) => const AdminCompanyVerificationScreen(),
      ),
      GoRoute(
        path: '/admin/capabilities',
        builder: (context, state) => const AdminCapabilitiesScreen(),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  NotificationPushService? _pushService;
  ProviderSubscription<AsyncValue<firebase.User?>>? _authSubscription;

  @override
  void initState() {
    super.initState();
    accountRevokedNotice.addListener(_onAccountRevokedNotice);
    if (!ref.read(firebaseClientConfiguredProvider)) return;

    final service = NotificationPushService(
      messaging: FirebaseMessaging.instance,
      localNotifications: FlutterLocalNotificationsPlugin(),
      repository: ref.read(notificationsRepositoryProvider),
      router: ref.read(appRouterProvider),
      currentRole: () => ref.read(authSessionProvider).asData?.value?.role,
      onForegroundMessage: () => ref.invalidate(unreadNotificationCountProvider),
    );
    _pushService = service;
    unawaited(service.initialize());
    _authSubscription = ref.listenManual<AsyncValue<firebase.User?>>(
      firebaseUserProvider,
      (previous, next) {
        final authState = next.asData;
        if (authState != null) _schedulePushSync(authState.value);
      },
    );
    final authState = ref.read(firebaseUserProvider).asData;
    if (authState != null) _schedulePushSync(authState.value);
  }

  void _onAccountRevokedNotice() {
    final message = accountRevokedNotice.value;
    if (message == null || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.showSnackBar(SnackBar(content: Text(message)));
    });
  }

  void _schedulePushSync(firebase.User? user) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_pushService?.syncUser(user));
    });
  }

  @override
  void dispose() {
    accountRevokedNotice.removeListener(_onAccountRevokedNotice);
    _authSubscription?.close();
    _pushService?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: 'InternGo',
      theme: InternGoTheme.light,
      darkTheme: InternGoTheme.dark,
      themeMode: themeMode,
      themeAnimationDuration: const Duration(milliseconds: 280),
      themeAnimationCurve: Curves.easeInOutCubic,
      routerConfig: router,
      builder: (context, child) => _LeftEdgeSwipeBack(
        router: router,
        child: child ?? const SizedBox.shrink(),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

class _LeftEdgeSwipeBack extends StatefulWidget {
  const _LeftEdgeSwipeBack({required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  @override
  State<_LeftEdgeSwipeBack> createState() => _LeftEdgeSwipeBackState();
}

class _LeftEdgeSwipeBackState extends State<_LeftEdgeSwipeBack> {
  static const double _edgeWidth = 48.0;
  static const double _minSwipeDistance = 64.0;

  int? _activePointer;
  Offset? _startPosition;
  String? _startUri;

  void _reset() {
    _activePointer = null;
    _startPosition = null;
    _startUri = null;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        if (event.position.dx <= _edgeWidth && widget.router.canPop()) {
          _activePointer = event.pointer;
          _startPosition = event.position;
          _startUri = widget.router.routerDelegate.currentConfiguration.uri
              .toString();
        }
      },
      onPointerMove: (event) {
        if (event.pointer != _activePointer || _startPosition == null) return;
        final delta = event.position - _startPosition!;
        if (delta.dy.abs() > 24 && delta.dy.abs() > delta.dx.abs()) {
          _reset();
        }
      },
      onPointerUp: (event) {
        if (event.pointer != _activePointer || _startPosition == null) {
          _reset();
          return;
        }
        final delta = event.position - _startPosition!;
        final startUri = _startUri;
        _reset();
        if (delta.dx < _minSwipeDistance ||
            delta.dx <= delta.dy.abs() * 1.5) {
          return;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final currentUri = widget
              .router
              .routerDelegate
              .currentConfiguration
              .uri
              .toString();
          if (currentUri == startUri && widget.router.canPop()) {
            widget.router.pop();
          }
        });
      },
      onPointerCancel: (_) => _reset(),
      child: widget.child,
    );
  }
}
