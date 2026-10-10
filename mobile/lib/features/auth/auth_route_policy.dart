import 'auth_models.dart';

String? authRouteRedirect({
  required String location,
  required bool firebaseConfigured,
  required bool initializationFailed,
  required bool firebaseLoading,
  required bool firebaseFailed,
  required bool authenticated,
  required bool accountLoading,
  required bool accountFailed,
  required AccountSession? account,
}) {
  if (!firebaseConfigured || initializationFailed) {
    return location == '/' ? null : '/';
  }

  if (firebaseLoading) return location == '/' ? null : '/';
  if (firebaseFailed) return location == '/auth-error' ? null : '/auth-error';

  const publicRoutes = {'/login', '/register', '/reset-password'};
  if (!authenticated) {
    if (location == '/') return '/login';
    return publicRoutes.contains(location) ? null : '/login';
  }

  if (accountLoading) return location == '/' ? null : '/';
  if (accountFailed) return location == '/auth-error' ? null : '/auth-error';
  if (account == null) return location == '/register' ? null : '/register';
  if (account.status != AccountStatus.active) {
    return location == '/auth-error' ? null : '/auth-error';
  }

  if (location == '/admin/capabilities' &&
      !account.permissions.contains('CAN_CREATE_ADMIN')) {
    return account.homePath;
  }

  final isRoleRoute =
      location == account.homePath ||
      location.startsWith('${account.homePath}/');
  final isConversationRoute =
      account.role != UserRole.admin &&
      (location == '/conversations' || location.startsWith('/conversations/'));
  final isNotificationRoute =
      location == '/notifications' || location.startsWith('/notifications/');
  return isRoleRoute || isConversationRoute || isNotificationRoute
      ? null
      : account.homePath;
}
