import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_navigation_bar.dart';
import '../../core/network/api_client.dart';
import '../../core/widgets/authenticated_image.dart';
import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import 'company_providers.dart';

class CompanyManagementScreen extends ConsumerStatefulWidget {
  const CompanyManagementScreen({super.key});

  @override
  ConsumerState<CompanyManagementScreen> createState() =>
      _CompanyManagementScreenState();
}

class _CompanyManagementScreenState
    extends ConsumerState<CompanyManagementScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _address = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _website = TextEditingController();
  final _taxCode = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  List<Map<String, dynamic>> _companies = const [];
  Map<String, dynamic> _catalogs = const {};
  String? _selectedCompanyId;
  String? _industry;
  bool _loading = true;
  bool _saving = false;
  String? _uploadingImagePurpose;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _address.dispose();
    _email.dispose();
    _phone.dispose();
    _website.dispose();
    _taxCode.dispose();
    super.dispose();
  }

  Future<String> _token() async {
    final user = await ref.read(firebaseUserProvider.future);
    final token = await user?.getIdToken();
    if (token == null || token.isEmpty) {
      throw const ApiFailure(code: 'AUTHENTICATION_REQUIRED', statusCode: 401);
    }
    return token;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final token = await _token();
      final repository = ref.read(companyRepositoryProvider);
      final results = await Future.wait([
        repository.mine(token: token),
        repository.catalogs(token: token),
      ]);
      final companies = results[0] as List<Map<String, dynamic>>;
      final catalogs = results[1] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _companies = companies;
        _catalogs = catalogs;
        _selectedCompanyId =
            _selectedCompanyId != null &&
                companies.any((company) => company['id'] == _selectedCompanyId)
            ? _selectedCompanyId
            : companies.firstOrNull?['id'] as String?;
        _error = null;
        _loading = false;
        _fillSelected();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiFailure
            ? error.message
            : 'Không tải được công ty.';
        _loading = false;
      });
    }
  }

  void _fillSelected() {
    final company = _companies
        .where((item) => item['id'] == _selectedCompanyId)
        .firstOrNull;
    _name.text = company?['name'] as String? ?? '';
    _description.text = company?['description'] as String? ?? '';
    _address.text = company?['address'] as String? ?? '';
    _email.text = company?['contactEmail'] as String? ?? '';
    _phone.text = company?['phone'] as String? ?? '';
    _website.text = company?['website'] as String? ?? '';
    _taxCode.text = company?['taxCode'] as String? ?? '';
    _industry = company?['industry'] as String?;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_industry == null) {
      setState(() => _error = 'Chọn lĩnh vực trong danh mục đã cấu hình.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final body = <String, Object?>{
        'name': _name.text.trim(),
        'industry': _industry,
        'description': _description.text.trim(),
        'address': _address.text.trim(),
        'contactEmail': _email.text.trim(),
        'phone': _phone.text.trim(),
        'website': _nullable(_website.text),
        'taxCode': _nullable(_taxCode.text),
      };
      final repository = ref.read(companyRepositoryProvider);
      final token = await _token();
      if (_selectedCompanyId == null) {
        final created = await repository.create(token: token, body: body);
        _selectedCompanyId = created['id'] as String;
      } else {
        await repository.update(
          token: token,
          companyId: _selectedCompanyId!,
          body: body,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _companies.isEmpty
                ? 'Đã tạo hồ sơ công ty.'
                : 'Đã lưu hồ sơ công ty.',
          ),
        ),
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is ApiFailure
            ? error.message
            : 'Chưa lưu được hồ sơ công ty.',
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _uploadCompanyImage(String purpose) async {
    final companyId = _selectedCompanyId;
    if (companyId == null) return;
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png'],
    );
    if (file == null) return;
    setState(() => _uploadingImagePurpose = purpose);
    try {
      final bytes = await file.readAsBytes();
      final token = await _token();
      final repository = ref.read(companyRepositoryProvider);
      final uploaded = await repository.uploadImage(
        token: token,
        companyId: companyId,
        purpose: purpose,
        filename: file.name,
        bytes: bytes,
      );
      final field = purpose == 'COMPANY_LOGO' ? 'logoFileId' : 'coverFileId';
      final updated = await repository.update(
        token: token,
        companyId: companyId,
        body: {field: uploaded['id']},
      );
      if (!mounted) return;
      setState(() {
        _companies = _companies
            .map((company) => company['id'] == companyId ? updated : company)
            .toList(growable: false);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            purpose == 'COMPANY_LOGO'
                ? 'Đã cập nhật logo công ty.'
                : 'Đã cập nhật ảnh bìa công ty.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiFailure
          ? error.message
          : 'Chưa tải được ảnh công ty.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _uploadingImagePurpose = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final industries = (_catalogs['industries'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hồ sơ công ty'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
            tooltip: 'Tải lại',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null &&
                _companies.isEmpty &&
                _selectedCompanyId == null &&
                _name.text.isEmpty
          ? _CompanyMessage(message: _error!, onRetry: _load)
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_companies.length > 1)
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCompanyId,
                      isDense: false,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Công ty đang quản lý',
                      ),
                      items: _companies
                          .map(
                            (company) => DropdownMenuItem(
                              value: company['id'] as String,
                              child: Text(
                                company['name'] as String? ?? 'Công ty',
                              ),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: _uploadingImagePurpose != null
                          ? null
                          : (value) => setState(() {
                              _selectedCompanyId = value;
                              _fillSelected();
                            }),
                    ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _selectedCompanyId == null
                                ? 'Tạo hồ sơ công ty'
                                : 'Thông tin công ty',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          if (industries.isEmpty)
                            const Text(
                              'Danh mục lĩnh vực chưa được cấu hình; chưa thể lưu công ty.',
                            ),
                          TextFormField(
                            controller: _name,
                            decoration: const InputDecoration(
                              labelText: 'Tên công ty',
                            ),
                            validator: _required,
                          ),
                          DropdownButtonFormField<String?>(
                            initialValue: _industry,
                            isDense: false,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Lĩnh vực',
                            ),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('Chọn lĩnh vực'),
                              ),
                              ...industries.map(
                                (item) => DropdownMenuItem<String?>(
                                  value: item['key'] as String,
                                  child: Text(
                                    item['label'] as String? ??
                                        item['key'] as String,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: industries.isEmpty
                                ? null
                                : (value) => setState(() => _industry = value),
                          ),
                          TextFormField(
                            controller: _description,
                            minLines: 3,
                            maxLines: 6,
                            decoration: const InputDecoration(
                              labelText: 'Giới thiệu công ty',
                            ),
                            validator: _required,
                          ),
                          TextFormField(
                            controller: _address,
                            decoration: const InputDecoration(
                              labelText: 'Địa chỉ',
                            ),
                            validator: _required,
                          ),
                          TextFormField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email liên hệ',
                            ),
                            validator: _emailValidator,
                          ),
                          TextFormField(
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Số điện thoại',
                            ),
                            validator: _required,
                          ),
                          TextFormField(
                            controller: _website,
                            keyboardType: TextInputType.url,
                            decoration: const InputDecoration(
                              labelText: 'Website (không bắt buộc)',
                            ),
                          ),
                          TextFormField(
                            controller: _taxCode,
                            decoration: const InputDecoration(
                              labelText: 'Mã số thuế (không bắt buộc)',
                            ),
                          ),
                          if (_error != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                _error!,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed:
                                _saving ||
                                    _uploadingImagePurpose != null ||
                                    industries.isEmpty
                                ? null
                                : _save,
                            icon: _saving
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.save_outlined),
                            label: Text(
                              _saving
                                  ? 'Đang lưu…'
                                  : _selectedCompanyId == null
                                  ? 'Tạo công ty'
                                  : 'Lưu thay đổi',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_selectedCompanyId != null) ...[
                    const SizedBox(height: 12),
                    Builder(
                      builder: (context) {
                        final selectedCompany = _companies
                            .where(
                              (company) => company['id'] == _selectedCompanyId,
                            )
                            .firstOrNull;
                        final logoFileId =
                            selectedCompany?['logoFileId'] as String?;
                        final coverFileId =
                            selectedCompany?['coverFileId'] as String?;
                        return CompanyImageControls(
                          hasLogo: logoFileId != null,
                          hasCover: coverFileId != null,
                          logoFileId: logoFileId,
                          coverFileId: coverFileId,
                          enabled: !_saving,
                          uploadingPurpose: _uploadingImagePurpose,
                          onUpload: _uploadCompanyImage,
                        );
                      },
                    ),
                  ],
                  if (_selectedCompanyId != null) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => context.push(
                        '/recruiter/company/${_selectedCompanyId!}/notices',
                      ),
                      icon: const Icon(Icons.gavel_outlined),
                      label: const Text('Thông báo kiểm duyệt'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/recruiter/jobs'),
                      icon: const Icon(Icons.work_outline),
                      label: const Text('Quản lý tin tuyển dụng'),
                    ),
                  ],
                ],
              ),
            ),
      bottomNavigationBar: const InternGoNavigationBar(
        role: UserRole.recruiter,
        selectedIndex: 4,
      ),
    );
  }
}

class CompanyImageControls extends StatelessWidget {
  const CompanyImageControls({
    required this.hasLogo,
    required this.hasCover,
    required this.enabled,
    required this.onUpload,
    this.logoFileId,
    this.coverFileId,
    this.uploadingPurpose,
    super.key,
  });

  final bool hasLogo;
  final bool hasCover;
  final String? logoFileId;
  final String? coverFileId;
  final bool enabled;
  final String? uploadingPurpose;
  final ValueChanged<String> onUpload;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Ảnh công ty', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _control(
            context,
            purpose: 'COMPANY_LOGO',
            label: 'logo',
            hasFile: hasLogo,
            fileId: logoFileId,
            previewWidth: 44,
          ),
          const SizedBox(height: 8),
          _control(
            context,
            purpose: 'COMPANY_COVER',
            label: 'ảnh bìa',
            hasFile: hasCover,
            fileId: coverFileId,
            previewWidth: 72,
          ),
          const SizedBox(height: 4),
          Text(
            'Tệp JPG hoặc PNG. Dung lượng được máy chủ kiểm tra theo cấu hình.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
  );

  Widget _control(
    BuildContext context, {
    required String purpose,
    required String label,
    required bool hasFile,
    required String? fileId,
    required double previewWidth,
  }) {
    final isBusy = uploadingPurpose == purpose;
    final isDisabled = !enabled || uploadingPurpose != null;
    final title = label == 'ảnh bìa' ? 'ảnh bìa' : label;
    return Row(
      children: [
        if (hasFile) ...[
          Container(
            width: previewWidth,
            height: 44,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: AuthenticatedImage(
              fileId: fileId,
              width: previewWidth,
              height: 44,
              borderRadius: BorderRadius.circular(8),
              fallbackBuilder: (_) => Icon(
                purpose == 'COMPANY_LOGO'
                    ? Icons.business_outlined
                    : Icons.panorama_outlined,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(child: Text(hasFile ? 'Đã có $title' : 'Chưa có $title')),
        OutlinedButton.icon(
          onPressed: isDisabled ? null : () => onUpload(purpose),
          icon: isBusy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.upload_outlined),
          label: Text(
            isBusy
                ? 'Đang tải ${label == 'logo' ? 'logo' : 'ảnh bìa'}…'
                : '${hasFile ? 'Thay' : 'Tải'} ${label == 'logo' ? 'logo' : 'ảnh bìa'}',
          ),
        ),
      ],
    );
  }
}

class CompanyModerationNoticesScreen extends ConsumerStatefulWidget {
  const CompanyModerationNoticesScreen({required this.companyId, super.key});
  final String companyId;

  @override
  ConsumerState<CompanyModerationNoticesScreen> createState() =>
      _CompanyModerationNoticesScreenState();
}

class _CompanyModerationNoticesScreenState
    extends ConsumerState<CompanyModerationNoticesScreen> {
  late Future<List<Map<String, dynamic>>> _notices;

  @override
  void initState() {
    super.initState();
    _notices = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final user = await ref.read(firebaseUserProvider.future);
    final token = await user?.getIdToken();
    if (token == null || token.isEmpty) {
      throw const ApiFailure(code: 'AUTHENTICATION_REQUIRED', statusCode: 401);
    }
    return ref
        .read(companyRepositoryProvider)
        .moderationNotices(token: token, companyId: widget.companyId);
  }

  void _reload() => setState(() => _notices = _load());

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Thông báo kiểm duyệt'),
      actions: [
        IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
      ],
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _notices,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _CompanyMessage(
            message: snapshot.error is ApiFailure
                ? (snapshot.error! as ApiFailure).message
                : 'Không tải được thông báo.',
            onRetry: _reload,
          );
        }
        final notices = snapshot.data ?? const <Map<String, dynamic>>[];
        if (notices.isEmpty) {
          return const _CompanyMessage(
            message: 'Chưa có quyết định kiểm duyệt được công bố.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notices.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = notices[index];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.gavel_outlined),
                  title: Text(item['jobTitle'] as String? ?? 'Tin tuyển dụng'),
                  subtitle: Text(
                    '${item['action']} · ${item['moderationReason']}\n${item['publishedReason'] ?? ''}',
                  ),
                  isThreeLine: true,
                ),
              );
            },
          ),
        );
      },
    ),
  );
}

class _CompanyMessage extends StatelessWidget {
  const _CompanyMessage({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Thử lại')),
          ],
        ],
      ),
    ),
  );
}

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Trường này là bắt buộc.' : null;
String? _emailValidator(String? value) =>
    value != null && value.contains('@') ? null : 'Nhập email hợp lệ.';
Object? _nullable(String value) => value.trim().isEmpty ? null : value.trim();
