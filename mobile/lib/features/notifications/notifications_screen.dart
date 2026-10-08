import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import '../auth/auth_providers.dart';
import 'notification_models.dart';
import 'notification_providers.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  List<NotificationModel> _notifications = const [];
  List<NotificationPreferenceModel> _preferences = const [];
  bool _loading = true;
  String? _error;
  StreamSubscription<String>? _tokenRefreshSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    unawaited(_registerPushDevice());
    _foregroundSubscription = FirebaseMessaging.onMessage.listen((_) {
      if (mounted) unawaited(_load());
    });
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      _openFromPush,
    );
    unawaited(_openInitialPush());
  }

  Future<String> _accountToken() async {
    final user = await ref.read(firebaseUserProvider.future);
    final token = await user?.getIdToken();
    if (token == null || token.isEmpty) {
      throw const ApiFailure(code: 'AUTHENTICATION_REQUIRED', statusCode: 401);
    }
    return token;
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final token = await _accountToken();
      final repository = ref.read(notificationsRepositoryProvider);
      final notifications = await repository.notifications(token: token);
      final preferences = await repository.preferences(token: token);
      if (!mounted) return;
      setState(() {
        _notifications = notifications;
        _preferences = preferences;
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiFailure
            ? error.message
            : 'Không thể tải thông báo. Vui lòng thử lại.';
        _loading = false;
      });
    }
  }

  Future<void> _registerPushDevice() async {
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      final token = await _accountToken();
      final deviceToken = await messaging.getToken();
      if (deviceToken == null || deviceToken.isEmpty) return;
      await ref
          .read(notificationsRepositoryProvider)
          .registerDeviceToken(token: token, fcmToken: deviceToken);
      await _tokenRefreshSubscription?.cancel();
      _tokenRefreshSubscription = messaging.onTokenRefresh.listen((next) {
        unawaited(_registerRefreshedToken(next));
      });
    } catch (_) {
      // In-App notifications remain available when Push is not configured.
    }
  }

  Future<void> _registerRefreshedToken(String deviceToken) async {
    try {
      final token = await _accountToken();
      await ref
          .read(notificationsRepositoryProvider)
          .registerDeviceToken(token: token, fcmToken: deviceToken);
    } catch (_) {
      // A later token refresh or Notifications visit retries registration.
    }
  }

  Future<void> _openInitialPush() async {
    try {
      final message = await FirebaseMessaging.instance.getInitialMessage();
      if (message != null && mounted) _openFromPush(message);
    } catch (_) {
      // Firebase setup is optional in local development.
    }
  }

  void _openFromPush(RemoteMessage message) {
    final data = message.data;
    if (data['resourceType'] == 'CONVERSATION' &&
        data['resourceId'] is String &&
        mounted) {
      context.push('/conversations/${data['resourceId']}');
    }
  }

  Future<void> _togglePreference(
    NotificationPreferenceModel preference,
    bool enabled,
  ) async {
    final previous = _preferences;
    final updated = previous
        .map(
          (item) => item.category == preference.category
              ? NotificationPreferenceModel(
                  category: item.category,
                  pushEnabled: enabled,
                )
              : item,
        )
        .toList(growable: false);
    setState(() => _preferences = updated);
    try {
      final token = await _accountToken();
      final saved = await ref
          .read(notificationsRepositoryProvider)
          .updatePreferences(token: token, preferences: updated);
      if (mounted) setState(() => _preferences = saved);
    } catch (error) {
      if (!mounted) return;
      setState(() => _preferences = previous);
      final message = error is ApiFailure
          ? error.message
          : 'Không thể lưu tùy chọn thông báo.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _openNotification(NotificationModel item) async {
    try {
      final token = await _accountToken();
      if (!item.isRead) {
        await ref
            .read(notificationsRepositoryProvider)
            .markRead(token: token, notificationId: item.id);
      }
      await _load();
      if (!mounted) return;
      if (item.resourceType == 'CONVERSATION' && item.resourceId != null) {
        await context.push('/conversations/${item.resourceId}');
      }
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiFailure
          ? error.message
          : 'Không thể mở thông báo.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  void dispose() {
    unawaited(_tokenRefreshSubscription?.cancel());
    unawaited(_foregroundSubscription?.cancel());
    unawaited(_openedSubscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Thông báo'),
      actions: [
        IconButton(
          tooltip: 'Tải lại',
          onPressed: _load,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: Column(
      children: [
        Card(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: ExpansionTile(
            leading: const Icon(Icons.tune),
            title: const Text('Tùy chọn thông báo đẩy'),
            subtitle: const Text('Thông báo trong ứng dụng vẫn được lưu.'),
            children: _preferences
                .map(
                  (preference) => SwitchListTile(
                    title: Text(_categoryLabel(preference.category)),
                    value: preference.pushEnabled,
                    onChanged: (enabled) =>
                        _togglePreference(preference, enabled),
                  ),
                )
                .toList(growable: false),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? _NotificationError(message: _error!, onRetry: _load)
              : _notifications.isEmpty
              ? const Center(child: Text('Bạn chưa có thông báo mới.'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: _notifications.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = _notifications[index];
                      return Card(
                        child: ListTile(
                          leading: Icon(
                            _categoryIcon(item.category),
                            color: item.isRead
                                ? Theme.of(context).colorScheme.outline
                                : Theme.of(context).colorScheme.primary,
                          ),
                          title: Text(
                            item.title,
                            style: item.isRead
                                ? null
                                : const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(item.body),
                          ),
                          trailing: item.isRead
                              ? null
                              : const Icon(Icons.circle, size: 9),
                          onTap: () => _openNotification(item),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    ),
  );

  String _categoryLabel(String value) => switch (value) {
    'APPLICATION' => 'Hồ sơ ứng tuyển',
    'CHAT' => 'Tin nhắn',
    'INTERVIEW' => 'Lịch phỏng vấn',
    'REPORT' => 'Báo cáo',
    _ => value,
  };

  IconData _categoryIcon(String value) => switch (value) {
    'APPLICATION' => Icons.description_outlined,
    'CHAT' => Icons.chat_bubble_outline,
    'INTERVIEW' => Icons.event_outlined,
    'REPORT' => Icons.flag_outlined,
    _ => Icons.notifications_outlined,
  };
}

class _NotificationError extends StatelessWidget {
  const _NotificationError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    ),
  );
}
