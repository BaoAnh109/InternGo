import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_navigation_bar.dart';
import '../../app/theme.dart';
import '../../app/theme_provider.dart';
import '../../core/network/api_client.dart';
import '../../core/widgets/app_motion.dart';
import '../../core/widgets/app_skeletons.dart';
import '../admin/admin_repository.dart';
import '../jobs/jobs_providers.dart';
import '../notifications/notification_bell_button.dart';
import 'auth_models.dart';
import 'auth_providers.dart';
import 'auth_route_policy.dart';
import 'auth_repository.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({this.redirectLocation, super.key});

  final String? redirectLocation;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSubmitting = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = ref.read(authGatewayProvider);
    if (auth == null) {
      setState(() => _error = 'Ứng dụng chưa được cấu hình Firebase.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await auth.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      ref.invalidate(authSessionProvider);
      if (mounted) {
        context.go(
          safeApplicationReturnLocation(widget.redirectLocation) ?? '/',
        );
      }
    } catch (error) {
      if (mounted) setState(() => _error = _messageFor(error));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    final auth = ref.read(authGatewayProvider);
    if (auth == null) {
      setState(() => _error = 'Ứng dụng chưa được cấu hình Firebase.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      final signedIn = await auth.signInWithGoogle();
      if (!signedIn) return;
      AccountSession? account;
      try {
        account = await ref.refresh(authSessionProvider.future);
      } catch (_) {
        account = null;
      }
      if (!mounted) return;
      if (account != null) {
        context.go(
          safeApplicationReturnLocation(widget.redirectLocation) ??
              account.homePath,
        );
      } else {
        context.go(authRouteWithReturn('/register', widget.redirectLocation));
      }
    } catch (error) {
      if (mounted) setState(() => _error = _messageFor(error));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Đăng nhập',
      subtitle: 'Tìm cơ hội thực tập phù hợp với bạn.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [
                AutofillHints.username,
                AutofillHints.email,
              ],
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: _emailValidator,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _signIn(),
              decoration: InputDecoration(
                labelText: 'Mật khẩu',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
              ),
              validator: (value) =>
                  value == null || value.isEmpty ? 'Nhập mật khẩu.' : null,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.go(
                  authRouteWithReturn(
                    '/reset-password',
                    widget.redirectLocation,
                  ),
                ),
                child: const Text('Quên mật khẩu?'),
              ),
            ),
            if (_error != null) ...[
              AuthInlineError(message: _error!),
              const SizedBox(height: 12),
            ],
            FilledButton(
              onPressed: _isSubmitting ? null : _signIn,
              child: _isSubmitting
                  ? const ButtonLoadingDots()
                  : const Text('Đăng nhập'),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('HOẶC'),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: _isSubmitting ? null : _signInWithGoogle,
              icon: const Icon(Icons.login_rounded),
              label: const Text('Tiếp tục với Google'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => context.go(
                authRouteWithReturn('/register', widget.redirectLocation),
              ),
              child: const Text('Chưa có tài khoản? Đăng ký'),
            ),
            TextButton(
              onPressed: () => context.go('/candidate'),
              child: const Text('Tiếp tục xem việc làm'),
            ),
          ],
        ),
      ),
    );
  }
}

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({this.redirectLocation, super.key});

  final String? redirectLocation;

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  UserRole _role = UserRole.candidate;
  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authGatewayProvider)?.currentUser;
    _emailController.text = user?.email ?? '';
    _nameController.text = user?.displayName ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = ref.read(authGatewayProvider);
    if (auth == null) {
      setState(() => _error = 'Ứng dụng chưa được cấu hình Firebase.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await auth.register(
        email: _emailController.text,
        password: _passwordController.text,
        fullName: _nameController.text,
        phone: _phoneController.text,
        role: _role,
      );
      ref.invalidate(authSessionProvider);
      if (mounted) {
        context.go(
          safeApplicationReturnLocation(widget.redirectLocation) ?? '/',
        );
      }
    } catch (error) {
      if (mounted) setState(() => _error = _messageFor(error));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasFirebaseAccount =
        ref.watch(authGatewayProvider)?.currentUser != null;
    return AuthScaffold(
      title: hasFirebaseAccount ? 'Hoàn tất đăng ký' : 'Tạo tài khoản',
      subtitle: 'Chọn vai trò phù hợp. Vai trò không thể đổi sau khi đăng ký.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Họ và tên',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nhập họ và tên.'
                  : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<UserRole>(
              initialValue: _role,
              decoration: const InputDecoration(
                labelText: 'Bạn là',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              items: const [
                DropdownMenuItem(
                  value: UserRole.candidate,
                  child: Text('Ứng viên'),
                ),
                DropdownMenuItem(
                  value: UserRole.recruiter,
                  child: Text('Nhà tuyển dụng'),
                ),
              ],
              onChanged: (role) => setState(() => _role = role ?? _role),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              readOnly: hasFirebaseAccount,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: _emailValidator,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Số điện thoại (không bắt buộc)',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            if (!hasFirebaseAccount) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Mật khẩu',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                validator: (value) => value == null || value.length < 8
                    ? 'Mật khẩu cần ít nhất 8 ký tự.'
                    : null,
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              AuthInlineError(message: _error!),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isSubmitting ? null : _register,
              child: _isSubmitting
                  ? const ButtonLoadingDots()
                  : const Text('Đăng ký'),
            ),
            TextButton(
              onPressed: hasFirebaseAccount
                  ? () => ref.read(authGatewayProvider)?.signOut()
                  : () => context.go(
                      authRouteWithReturn('/login', widget.redirectLocation),
                    ),
              child: Text(
                hasFirebaseAccount ? 'Đăng xuất' : 'Đã có tài khoản? Đăng nhập',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PasswordResetScreen extends ConsumerStatefulWidget {
  const PasswordResetScreen({this.redirectLocation, super.key});

  final String? redirectLocation;

  @override
  ConsumerState<PasswordResetScreen> createState() =>
      _PasswordResetScreenState();
}

class _PasswordResetScreenState extends ConsumerState<PasswordResetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _codeSent = false;
  bool _isSubmitting = false;
  String? _message;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = ref.read(authGatewayProvider);
    if (auth == null) {
      setState(() => _error = 'Ứng dụng chưa được cấu hình Firebase.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = null;
      _message = null;
    });
    try {
      if (!_codeSent) {
        await auth.requestPasswordReset(_emailController.text);
        setState(() {
          _codeSent = true;
          _message =
              'Nếu email hợp lệ, mã xác minh sẽ được gửi đến hộp thư của bạn.';
        });
      } else {
        await auth.completePasswordReset(
          email: _emailController.text,
          code: _codeController.text,
          newPassword: _passwordController.text,
        );
        if (mounted) {
          context.go(authRouteWithReturn('/login', widget.redirectLocation));
        }
      }
    } catch (error) {
      if (mounted) setState(() => _error = _messageFor(error));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Đặt lại mật khẩu',
      subtitle: 'Nhận mã xác minh qua email. Mã có hiệu lực trong 5 phút.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _emailController,
              enabled: !_codeSent,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: _emailValidator,
            ),
            if (_codeSent) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'Mã xác minh',
                  prefixIcon: Icon(Icons.pin_outlined),
                ),
                validator: (value) =>
                    value == null || !RegExp(r'^\d{6}$').hasMatch(value.trim())
                    ? 'Nhập mã gồm 6 chữ số.'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Mật khẩu mới',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                validator: (value) => value == null || value.length < 8
                    ? 'Mật khẩu cần ít nhất 8 ký tự.'
                    : null,
              ),
            ],
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(_message!, style: Theme.of(context).textTheme.bodyMedium),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              AuthInlineError(message: _error!),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isSubmitting ? null : _submit,
              child: _isSubmitting
                  ? const ButtonLoadingDots()
                  : Text(_codeSent ? 'Đổi mật khẩu' : 'Gửi mã xác minh'),
            ),
            TextButton(
              onPressed: () => context.go(
                authRouteWithReturn('/login', widget.redirectLocation),
              ),
              child: const Text('Quay lại đăng nhập'),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthRouterLoadingScreen extends StatelessWidget {
  const AuthRouterLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [colors.heroGradientStart, colors.heroGradientEnd],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: colors.navShadow,
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Text(
                  'N',
                  style: TextStyle(
                    color: colors.heroText,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'InternGo',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              const SizedBox(width: 180, child: AppRefreshBar(height: 4)),
            ],
          ),
        ),
      ),
    );
  }
}

class AuthErrorScreen extends ConsumerWidget {
  const AuthErrorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final error = session.error;
    final accountStatus = session.asData?.value?.status;
    final message = error is ApiFailure
        ? error.message
        : switch (accountStatus) {
            AccountStatus.locked =>
              'Tài khoản đang bị khóa. Vui lòng liên hệ quản trị viên.',
            AccountStatus.disabled => 'Tài khoản này đã bị vô hiệu hóa.',
            _ => 'Không thể tải tài khoản. Kiểm tra kết nối rồi thử lại.',
          };
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_outlined, size: 48),
                  const SizedBox(height: 16),
                  Text(message, textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => ref.invalidate(authSessionProvider),
                    child: const Text('Thử lại'),
                  ),
                  TextButton(
                    onPressed: () async {
                      await ref.read(authGatewayProvider)?.signOut();
                      ref.invalidate(authSessionProvider);
                    },
                    child: const Text('Đăng xuất'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RoleHomeScreen extends ConsumerWidget {
  const RoleHomeScreen({required this.role, super.key});

  final UserRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(authSessionProvider).asData?.value;
    final displayName = account?.displayName.trim();
    final greetingName = displayName == null || displayName.isEmpty
        ? 'bạn'
        : displayName;
    final title = switch (role) {
      UserRole.candidate => 'Khám phá cơ hội thực tập',
      UserRole.recruiter => 'Quản lý tuyển dụng',
      UserRole.admin => 'Quản trị InternGo',
    };
    final subtitle = switch (role) {
      UserRole.candidate => 'Tìm cơ hội thực tập phù hợp với bạn.',
      UserRole.recruiter => 'Đăng tin, theo dõi hồ sơ và kết nối với ứng viên.',
      UserRole.admin => 'Các tác vụ quản trị được ghi nhận trong nhật ký.',
    };
    final actions = switch (role) {
      UserRole.candidate => const <_RoleHomeAction>[
        _RoleHomeAction(
          title: 'Khám phá việc làm',
          subtitle: 'Tìm cơ hội mới',
          icon: Icons.search,
          location: '/candidate',
        ),
        _RoleHomeAction(
          title: 'Đơn ứng tuyển',
          subtitle: 'Theo dõi hồ sơ',
          icon: Icons.description_outlined,
          location: '/candidate/applications',
        ),
        _RoleHomeAction(
          title: 'Tin nhắn',
          subtitle: 'Trao đổi với công ty',
          icon: Icons.chat_bubble_outline,
          location: '/conversations',
        ),
        _RoleHomeAction(
          title: 'Hồ sơ của tôi',
          subtitle: 'Cập nhật thông tin',
          icon: Icons.person_outline,
          location: '/candidate/profile',
        ),
      ],
      UserRole.recruiter => const <_RoleHomeAction>[
        _RoleHomeAction(
          title: 'Tin tuyển dụng',
          subtitle: 'Tạo và quản lý tin',
          icon: Icons.work_outline,
          location: '/recruiter/jobs',
        ),
        _RoleHomeAction(
          title: 'Hồ sơ ứng viên',
          subtitle: 'Xem và xử lý hồ sơ',
          icon: Icons.people_outline,
          location: '/recruiter/applications',
        ),
        _RoleHomeAction(
          title: 'Lịch phỏng vấn',
          subtitle: 'Theo dõi lịch hẹn',
          icon: Icons.event_outlined,
          location: '/recruiter/interviews',
        ),
        _RoleHomeAction(
          title: 'Hồ sơ công ty',
          subtitle: 'Cập nhật thông tin & KYC',
          icon: Icons.business_outlined,
          location: '/recruiter/company',
        ),
        _RoleHomeAction(
          title: 'Tìm ứng viên',
          subtitle: 'Tìm & mời ứng tuyển',
          icon: Icons.person_search_outlined,
          location: '/recruiter/talent',
        ),
        _RoleHomeAction(
          title: 'Tin nhắn',
          subtitle: 'Trao đổi với ứng viên',
          icon: Icons.chat_bubble_outline,
          location: '/conversations',
        ),
      ],
      UserRole.admin => <_RoleHomeAction>[
        const _RoleHomeAction(
          title: 'Xác thực doanh nghiệp',
          subtitle: 'Duyệt hồ sơ KYC công ty',
          icon: Icons.verified_user_outlined,
          location: '/admin/company-verification',
        ),
        const _RoleHomeAction(
          title: 'Hàng đợi báo cáo',
          subtitle: 'Xem báo cáo cần xử lý',
          icon: Icons.flag_outlined,
          location: '/admin/reports',
        ),
        const _RoleHomeAction(
          title: 'Nhật ký kiểm toán',
          subtitle: 'Theo dõi thao tác quản trị',
          icon: Icons.fact_check_outlined,
          location: '/admin/audit-logs',
        ),
        const _RoleHomeAction(
          title: 'Chuyển quyền công ty',
          subtitle: 'Tìm Company và Recruiter',
          icon: Icons.swap_horiz,
          location: '/admin/company-transfer',
        ),
        if (account?.permissions.contains('CAN_CREATE_ADMIN') ?? false)
          const _RoleHomeAction(
            title: 'Tài khoản Admin',
            subtitle: 'Quản lý tài khoản và quyền',
            icon: Icons.manage_accounts_outlined,
            location: '/admin/capabilities',
          ),
      ],
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('InternGo'),
        actions: [
          if (role == UserRole.recruiter)
            IconButton(
              tooltip: 'Tin nhắn',
              onPressed: () => context.push('/conversations'),
              icon: const Icon(Icons.chat_bubble_outline),
            ),
          const NotificationBellButton(),
          IconButton(
            tooltip: 'Đăng xuất',
            onPressed: () async {
              await ref.read(authGatewayProvider)?.signOut();
              ref.invalidate(authSessionProvider);
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _RoleWelcomeCard(
              greetingName: greetingName,
              title: title,
              subtitle: subtitle,
              role: role,
            ),
            const SizedBox(height: 16),
            _RoleAnalyticsSection(role: role),
            const SizedBox(height: 20),
            Text('Lối tắt', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Chọn khu vực bạn muốn mở',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth < 350 ? 1 : 2;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: columns == 1 ? 2.8 : 1.28,
                  ),
                  itemCount: actions.length,
                  itemBuilder: (context, index) => StaggeredItem(
                    index: index,
                    child: _RoleHomeActionCard(
                      action: actions[index],
                      onTap: () => context.push(actions[index].location),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            Text('Cài đặt', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            const ThemeModeSelectorCard(),
          ],
        ),
      ),
      bottomNavigationBar: role == UserRole.recruiter
          ? const InternGoNavigationBar(
              role: UserRole.recruiter,
              selectedIndex: 0,
            )
          : null,
    );
  }
}

class _RoleAnalyticsSection extends ConsumerWidget {
  const _RoleAnalyticsSection({required this.role});

  final UserRole role;

  Future<Map<String, dynamic>?> _load(WidgetRef ref) async {
    final user = await ref.read(firebaseUserProvider.future);
    final token = await user?.getIdToken();
    if (token == null || token.isEmpty) return null;
    if (role == UserRole.recruiter) {
      return ref.read(jobsRepositoryProvider).recruiterAnalytics(token: token);
    }
    if (role == UserRole.admin) {
      return ref.read(adminRepositoryProvider).analytics(token: token);
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _load(ref),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const AppShimmer(child: SkeletonBox(height: 86));
        }
        final data = snapshot.data;
        if (data == null) return const SizedBox.shrink();
        final kpis = role == UserRole.recruiter
            ? <(String, String, IconData)>[
                (
                  'Tin đang tuyển',
                  '${data['activeJobs'] ?? 0}/${data['totalJobs'] ?? 0}',
                  Icons.work_outline,
                ),
                (
                  'Lượt xem',
                  '${data['totalViews'] ?? 0}',
                  Icons.visibility_outlined,
                ),
                (
                  'Ứng viên',
                  '${data['totalApplications'] ?? 0}',
                  Icons.people_outline,
                ),
                (
                  'Phỏng vấn',
                  '${data['upcomingInterviews'] ?? 0}',
                  Icons.event_available_outlined,
                ),
              ]
            : <(String, String, IconData)>[
                (
                  'Người dùng',
                  '${data['totalUsers'] ?? 0}',
                  Icons.group_outlined,
                ),
                (
                  'Tin đang mở',
                  '${data['activeJobs'] ?? 0}',
                  Icons.work_outline,
                ),
                (
                  'Chờ xác thực',
                  '${data['pendingVerifications'] ?? 0}',
                  Icons.verified_user_outlined,
                ),
                (
                  'Báo cáo mở',
                  '${data['openReports'] ?? 0}',
                  Icons.flag_outlined,
                ),
              ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tổng quan KPI', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.05,
              children: [
                for (final (label, value, icon) in kpis)
                  _KpiStatCard(label: label, value: value, icon: icon),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _KpiStatCard extends StatelessWidget {
  const _KpiStatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colors.primarySurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: colors.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleWelcomeCard extends StatelessWidget {
  const _RoleWelcomeCard({
    required this.greetingName,
    required this.title,
    required this.subtitle,
    required this.role,
  });

  final String greetingName;
  final String title;
  final String subtitle;
  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return FadeSlideIn(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [colors.heroGradientStart, colors.heroGradientEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'XIN CHÀO, ${greetingName.toUpperCase()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.heroSubtext,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: colors.heroText,
                      fontSize: 21,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.heroSubtext,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: colors.heroChipBg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                switch (role) {
                  UserRole.candidate => Icons.work_outline,
                  UserRole.recruiter => Icons.space_dashboard_outlined,
                  UserRole.admin => Icons.admin_panel_settings_outlined,
                },
                color: colors.heroText,
                size: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleHomeAction {
  const _RoleHomeAction({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.location,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String location;
}

class _RoleHomeActionCard extends StatelessWidget {
  const _RoleHomeActionCard({required this.action, required this.onTap});

  final _RoleHomeAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return PressableScale(
      onTap: onTap,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.primarySurface,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(action.icon, color: colors.primary, size: 21),
                ),
                const Spacer(),
                Text(
                  action.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  action.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      backgroundColor: context.isDarkMode
          ? colors.background
          : colors.primarySurface,
      body: Stack(
        children: [
          Positioned(
            top: -100,
            right: -80,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.primary.withValues(alpha: 0.12),
              ),
            ),
          ),
          Positioned(
            bottom: -120,
            left: -100,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.primaryDeep.withValues(alpha: 0.08),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: FadeSlideIn(
                    offsetY: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      colors.heroGradientStart,
                                      colors.heroGradientEnd,
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(17),
                                  boxShadow: [
                                    BoxShadow(
                                      color: colors.navShadow,
                                      blurRadius: 16,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  'N',
                                  style: TextStyle(
                                    color: colors.heroText,
                                    fontSize: 29,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'InternGo',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      color: colors.textHeading,
                                      fontSize: 23,
                                    ),
                              ),
                            ],
                          ),
                        ),
                    const SizedBox(height: 28),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: child,
                      ),
                    ),
                  ],
                ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AuthInlineError extends StatelessWidget {
  const AuthInlineError({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Text(
    message,
    style: TextStyle(color: Theme.of(context).colorScheme.error),
  );
}

String? _emailValidator(String? value) {
  final email = value?.trim() ?? '';
  return email.contains('@') && email.contains('.')
      ? null
      : 'Nhập địa chỉ email hợp lệ.';
}

String _messageFor(Object error) => error is AuthFailure
    ? error.message
    : 'Không thể hoàn tất yêu cầu. Vui lòng thử lại.';
