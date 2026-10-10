import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';
import 'auth_models.dart';
import 'auth_providers.dart';
import 'auth_repository.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSubmitting = false;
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
      if (mounted) context.go('/');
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
              obscureText: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _signIn(),
              decoration: const InputDecoration(
                labelText: 'Mật khẩu',
                prefixIcon: Icon(Icons.lock_outline),
              ),
              validator: (value) =>
                  value == null || value.isEmpty ? 'Nhập mật khẩu.' : null,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.go('/reset-password'),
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
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Đăng nhập'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => context.go('/register'),
              child: const Text('Chưa có tài khoản? Đăng ký'),
            ),
          ],
        ),
      ),
    );
  }
}

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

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
    _emailController.text =
        ref.read(authGatewayProvider)?.currentUser?.email ?? '';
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
      if (mounted) context.go('/');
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
              onChanged: hasFirebaseAccount
                  ? null
                  : (role) => setState(() => _role = role ?? _role),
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
            const SizedBox(height: 16),
            TextFormField(
              controller: _passwordController,
              readOnly: hasFirebaseAccount,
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
            if (_error != null) ...[
              const SizedBox(height: 16),
              AuthInlineError(message: _error!),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isSubmitting ? null : _register,
              child: _isSubmitting
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Đăng ký'),
            ),
            TextButton(
              onPressed: hasFirebaseAccount
                  ? () => ref.read(authGatewayProvider)?.signOut()
                  : () => context.go('/login'),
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
  const PasswordResetScreen({super.key});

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
        if (mounted) context.go('/login');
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
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_codeSent ? 'Đổi mật khẩu' : 'Gửi mã xác minh'),
            ),
            TextButton(
              onPressed: () => context.go('/login'),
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
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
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
    final title = switch (role) {
      UserRole.candidate => 'Khám phá cơ hội thực tập',
      UserRole.recruiter => 'Quản lý tuyển dụng',
      UserRole.admin => 'Quản trị InternGo',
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
          IconButton(
            tooltip: 'Thông báo',
            onPressed: () => context.push('/notifications'),
            icon: const Icon(Icons.notifications_outlined),
          ),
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
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.work_outline, size: 52),
                const SizedBox(height: 20),
                Text(
                  'Xin chào, ${account?.displayName ?? ''}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(title, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                const Text('Các chức năng tuyển dụng sẽ xuất hiện tại đây.'),
                if (role == UserRole.admin) ...[
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () => context.push('/admin/reports'),
                    icon: const Icon(Icons.flag_outlined),
                    label: const Text('Hàng đợi báo cáo'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/admin/audit-logs'),
                    icon: const Icon(Icons.fact_check_outlined),
                    label: const Text('Nhật ký kiểm toán'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/admin/company-transfer'),
                    icon: const Icon(Icons.swap_horiz),
                    label: const Text('Chuyển quyền sở hữu công ty'),
                  ),
                  if (account?.permissions.contains('CAN_CREATE_ADMIN') ??
                      false)
                    OutlinedButton.icon(
                      onPressed: () => context.push('/admin/capabilities'),
                      icon: const Icon(Icons.manage_accounts_outlined),
                      label: const Text('Quản lý tài khoản Admin'),
                    ),
                ],
                if (role == UserRole.recruiter) ...[
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () => context.push('/recruiter/jobs'),
                    icon: const Icon(Icons.work_outline),
                    label: const Text('Quản lý tin tuyển dụng'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/conversations'),
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: const Text('Tin nhắn'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/recruiter/company'),
                    icon: const Icon(Icons.business_outlined),
                    label: const Text('Hồ sơ công ty'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/recruiter/applications'),
                    icon: const Icon(Icons.assignment_ind_outlined),
                    label: const Text('Hồ sơ ứng viên'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/recruiter/interviews'),
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: const Text('Lịch phỏng vấn'),
                  ),
                ],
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
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.work_outline, size: 48),
                const SizedBox(height: 20),
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(subtitle, textAlign: TextAlign.center),
                const SizedBox(height: 28),
                child,
              ],
            ),
          ),
        ),
      ),
    ),
  );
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
