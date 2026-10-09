import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_navigation_bar.dart';
import '../../core/network/api_client.dart';
import '../auth/auth_models.dart';
import '../auth/auth_providers.dart';
import 'profile_providers.dart';

const _cvLimitBytes = 5 * 1024 * 1024;
const _avatarLimitBytes = 5 * 1024 * 1024;

class CandidateProfileScreen extends ConsumerStatefulWidget {
  const CandidateProfileScreen({super.key});

  @override
  ConsumerState<CandidateProfileScreen> createState() =>
      _CandidateProfileScreenState();
}

class _CandidateProfileScreenState
    extends ConsumerState<CandidateProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _introduction = TextEditingController();
  final _location = TextEditingController();
  final List<_ProfileDraft> _educations = [];
  final List<_ProfileDraft> _experiences = [];
  final List<_ProfileDraft> _links = [];
  Set<String> _selectedSkills = {};
  List<Map<String, dynamic>> _availableSkills = const [];
  Map<String, dynamic> _catalogs = const {};
  Map<String, dynamic>? _profile;
  String? _industry;
  String? _educationLevel;
  String? _jobType;
  bool _loading = true;
  bool _saving = false;
  bool _uploadingAvatar = false;
  bool _uploadingCv = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _phone.dispose();
    _introduction.dispose();
    _location.dispose();
    for (final draft in [..._educations, ..._experiences, ..._links]) {
      draft.dispose();
    }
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
    if (mounted) setState(() => _loading = true);
    try {
      final token = await _token();
      final repository = ref.read(profileRepositoryProvider);
      final results = await Future.wait([
        repository.profile(token: token),
        repository.catalogs(token: token),
        repository.skills(token: token),
      ]);
      if (!mounted) return;
      final profile = results[0] as Map<String, dynamic>;
      final catalogs = results[1] as Map<String, dynamic>;
      final availableSkills = results[2] as List<Map<String, dynamic>>;
      setState(() {
        _profile = profile;
        _catalogs = catalogs;
        _availableSkills = availableSkills;
        _fullName.text = profile['fullName'] as String? ?? '';
        _email.text = profile['email'] as String? ?? '';
        _phone.text = profile['phone'] as String? ?? '';
        _introduction.text = profile['introduction'] as String? ?? '';
        _location.text = profile['desiredLocation'] as String? ?? '';
        _industry = profile['desiredIndustryKey'] as String?;
        _educationLevel = profile['desiredEducationKey'] as String?;
        _jobType = profile['desiredJobTypeKey'] as String?;
        _selectedSkills = (profile['skills'] as List? ?? const [])
            .whereType<Map>()
            .map((item) => item['id'])
            .whereType<String>()
            .toSet();
        _replaceDrafts(_educations, profile['educations'], _educationFields);
        _replaceDrafts(_experiences, profile['experiences'], _experienceFields);
        _replaceDrafts(_links, profile['links'], _linkFields);
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiFailure ? error.message : 'Không tải được hồ sơ.';
        _loading = false;
      });
    }
  }

  void _replaceDrafts(
    List<_ProfileDraft> target,
    Object? source,
    List<_ProfileField> fields,
  ) {
    for (final draft in target) {
      draft.dispose();
    }
    target
      ..clear()
      ..addAll(
        (source is List ? source.whereType<Map>() : const <Map>[]).map(
          (item) => _ProfileDraft.fromJson(item, fields),
        ),
      );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final token = await _token();
      final repository = ref.read(profileRepositoryProvider);
      await repository.updateProfile(
        token: token,
        fields: {
          'fullName': _fullName.text.trim(),
          'email': _email.text.trim(),
          'phone': _phone.text.trim(),
          'introduction': _nullable(_introduction.text),
          'desiredLocation': _nullable(_location.text),
          'desiredIndustryKey': _industry,
          'desiredEducationKey': _educationLevel,
          'desiredJobTypeKey': _jobType,
        },
      );
      await repository.replaceEducations(
        token: token,
        items: _educations
            .map((entry) => entry.toJson(_educationFields))
            .toList(),
      );
      await repository.replaceExperiences(
        token: token,
        items: _experiences
            .map((entry) => entry.toJson(_experienceFields))
            .toList(),
      );
      await repository.replaceSkills(
        token: token,
        skillIds: _selectedSkills.toList(growable: false),
      );
      await repository.replaceLinks(
        token: token,
        items: _links.map((entry) => entry.toJson(_linkFields)).toList(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã lưu hồ sơ ứng viên.')));
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is ApiFailure
            ? error.message
            : 'Chưa lưu được hồ sơ. Một số mục đã lưu có thể cần tải lại.',
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickAvatar() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png'],
    );
    if (file == null) return;
    setState(() => _uploadingAvatar = true);
    try {
      final bytes = await file.readAsBytes();
      if (bytes.length > _avatarLimitBytes) {
        throw const ApiFailure(code: 'FILE_TOO_LARGE', statusCode: 413);
      }
      final token = await _token();
      final uploaded = await ref
          .read(profileRepositoryProvider)
          .uploadAvatar(token: token, filename: file.name, bytes: bytes);
      await ref
          .read(profileRepositoryProvider)
          .updateProfile(
            token: token,
            fields: {'avatarFileId': uploaded['id']},
          );
      await _load();
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiFailure
          ? error.message
          : 'Chưa tải được ảnh đại diện.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _pickCv() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (file == null) return;
    setState(() => _uploadingCv = true);
    try {
      final bytes = await file.readAsBytes();
      if (bytes.length > _cvLimitBytes) {
        throw const ApiFailure(code: 'FILE_TOO_LARGE', statusCode: 413);
      }
      final token = await _token();
      await ref
          .read(profileRepositoryProvider)
          .uploadPrimaryCv(token: token, filename: file.name, bytes: bytes);
      await _load();
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiFailure
          ? error.message
          : 'Chưa tải được CV PDF.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _uploadingCv = false);
    }
  }

  Future<void> _deleteCv() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa CV chính?'),
        content: const Text(
          'Thao tác này xóa liên kết CV hiện tại khỏi hồ sơ.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa CV'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref
          .read(profileRepositoryProvider)
          .deletePrimaryCv(token: await _token());
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiFailure ? error.message : 'Chưa xóa được CV.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Hồ sơ ứng viên'),
      actions: [
        IconButton(
          tooltip: 'Làm mới',
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null && _profile == null
        ? _ProfileError(message: _error!, onRetry: _load)
        : Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Card(
                  child: ListTile(
                    leading: Icon(
                      _profile?['isComplete'] == true
                          ? Icons.check_circle
                          : Icons.person_outline,
                    ),
                    title: Text(
                      _profile?['isComplete'] == true
                          ? 'Hồ sơ đã đủ điều kiện cơ bản'
                          : 'Hồ sơ chưa đủ điều kiện cơ bản',
                    ),
                    subtitle: const Text(
                      'Điều kiện: thông tin liên hệ, ít nhất một học vấn và một kỹ năng.',
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                _section('Thông tin cá nhân', [
                  TextFormField(
                    controller: _fullName,
                    decoration: const InputDecoration(labelText: 'Họ và tên'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Nhập họ và tên.'
                        : null,
                  ),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email liên hệ',
                    ),
                    validator: (value) => value == null || !value.contains('@')
                        ? 'Nhập email hợp lệ.'
                        : null,
                  ),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Số điện thoại',
                    ),
                  ),
                  TextFormField(
                    controller: _introduction,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: 'Giới thiệu bản thân',
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _uploadingAvatar ? null : _pickAvatar,
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: Text(
                      _uploadingAvatar
                          ? 'Đang tải ảnh…'
                          : _profile?['avatarFileId'] == null
                          ? 'Thêm ảnh đại diện'
                          : 'Thay ảnh đại diện',
                    ),
                  ),
                ]),
                _section('Mong muốn công việc', [
                  TextFormField(
                    controller: _location,
                    decoration: const InputDecoration(
                      labelText: 'Khu vực mong muốn',
                    ),
                  ),
                  _catalogDropdown(
                    'industries',
                    _industry,
                    'Lĩnh vực mong muốn',
                    (value) => setState(() => _industry = value),
                  ),
                  _catalogDropdown(
                    'educationLevels',
                    _educationLevel,
                    'Trình độ học vấn',
                    (value) => setState(() => _educationLevel = value),
                  ),
                  _catalogDropdown(
                    'jobTypes',
                    _jobType,
                    'Loại công việc',
                    (value) => setState(() => _jobType = value),
                  ),
                ]),
                _section('Học vấn', [
                  for (var i = 0; i < _educations.length; i++)
                    _draftCard(
                      'Học vấn ${i + 1}',
                      _educations[i],
                      _educationFields,
                      () => setState(() => _removeDraft(_educations, i)),
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => setState(
                        () => _educations.add(_ProfileDraft(_educationFields)),
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Thêm học vấn'),
                    ),
                  ),
                ]),
                _section('Kinh nghiệm', [
                  for (var i = 0; i < _experiences.length; i++)
                    _draftCard(
                      'Kinh nghiệm ${i + 1}',
                      _experiences[i],
                      _experienceFields,
                      () => setState(() => _removeDraft(_experiences, i)),
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => setState(
                        () =>
                            _experiences.add(_ProfileDraft(_experienceFields)),
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Thêm kinh nghiệm'),
                    ),
                  ),
                ]),
                _section('Kỹ năng', [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: _availableSkills
                        .map((skill) {
                          final id = skill['id'] as String;
                          return FilterChip(
                            label: Text(skill['name'] as String? ?? id),
                            selected: _selectedSkills.contains(id),
                            onSelected: (selected) => setState(() {
                              selected
                                  ? _selectedSkills.add(id)
                                  : _selectedSkills.remove(id);
                            }),
                          );
                        })
                        .toList(growable: false),
                  ),
                  if (_availableSkills.isEmpty)
                    const Text('Danh mục kỹ năng chưa được cấu hình.'),
                ]),
                _section('Liên kết cá nhân', [
                  for (var i = 0; i < _links.length; i++)
                    _draftCard(
                      'Liên kết ${i + 1}',
                      _links[i],
                      _linkFields,
                      () => setState(() => _removeDraft(_links, i)),
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => setState(
                        () => _links.add(_ProfileDraft(_linkFields)),
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Thêm liên kết'),
                    ),
                  ),
                ]),
                _section('CV chính', [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.picture_as_pdf_outlined),
                    title: Text(
                      (_profile?['primaryCv'] as Map?)?['id'] == null
                          ? 'Chưa có CV PDF'
                          : 'Đã tải CV PDF',
                    ),
                    subtitle: const Text('Tệp PDF tối đa 5 MiB.'),
                    trailing: (_profile?['primaryCv'] as Map?)?['id'] == null
                        ? null
                        : IconButton(
                            onPressed: _deleteCv,
                            icon: const Icon(Icons.delete_outline),
                            tooltip: 'Xóa CV',
                          ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _uploadingCv ? null : _pickCv,
                    icon: const Icon(Icons.upload_file_outlined),
                    label: Text(
                      _uploadingCv ? 'Đang tải CV…' : 'Tải lên hoặc thay CV',
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Đang lưu…' : 'Lưu hồ sơ'),
                ),
              ],
            ),
          ),
    bottomNavigationBar: const InternGoNavigationBar(
      role: UserRole.candidate,
      selectedIndex: 4,
    ),
  );

  Widget _section(String title, List<Widget> children) => Card(
    margin: const EdgeInsets.only(top: 14),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    ),
  );

  Widget _catalogDropdown(
    String key,
    String? value,
    String label,
    ValueChanged<String?> onChanged,
  ) {
    final options = (_catalogs[key] as List? ?? const [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    if (value != null && !options.any((item) => item['key'] == value)) {
      options.add({'key': value, 'label': value});
    }
    if (options.isEmpty) return const SizedBox.shrink();
    return DropdownButtonFormField<String?>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        const DropdownMenuItem<String?>(value: null, child: Text('Chưa chọn')),
        ...options.map(
          (item) => DropdownMenuItem<String?>(
            value: item['key'] as String,
            child: Text(item['label'] as String? ?? item['key'] as String),
          ),
        ),
      ],
      onChanged: onChanged,
    );
  }

  Widget _draftCard(
    String title,
    _ProfileDraft draft,
    List<_ProfileField> fields,
    VoidCallback onRemove,
  ) => Card(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    margin: const EdgeInsets.only(top: 8),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              IconButton(
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Xóa mục',
              ),
            ],
          ),
          for (final field in fields)
            TextField(
              controller: draft.controllers[field.key],
              maxLines: field.multiline ? 3 : 1,
              keyboardType: field.key == 'url'
                  ? TextInputType.url
                  : TextInputType.text,
              decoration: InputDecoration(
                labelText: field.label,
                hintText: field.date ? 'YYYY-MM-DD' : null,
              ),
            ),
        ],
      ),
    ),
  );

  void _removeDraft(List<_ProfileDraft> drafts, int index) {
    drafts.removeAt(index).dispose();
  }
}

Object? _nullable(String value) => value.trim().isEmpty ? null : value.trim();

class _ProfileField {
  const _ProfileField(
    this.key,
    this.label, {
    this.multiline = false,
    this.date = false,
  });
  final String key;
  final String label;
  final bool multiline;
  final bool date;
}

const _educationFields = [
  _ProfileField('institution', 'Trường / cơ sở đào tạo'),
  _ProfileField('program', 'Chương trình'),
  _ProfileField('degree', 'Bằng cấp'),
  _ProfileField('startedAt', 'Ngày bắt đầu', date: true),
  _ProfileField('endedAt', 'Ngày kết thúc', date: true),
  _ProfileField('description', 'Mô tả', multiline: true),
];
const _experienceFields = [
  _ProfileField('organization', 'Tổ chức / công ty'),
  _ProfileField('title', 'Vị trí'),
  _ProfileField('startedAt', 'Ngày bắt đầu', date: true),
  _ProfileField('endedAt', 'Ngày kết thúc', date: true),
  _ProfileField('description', 'Mô tả', multiline: true),
];
const _linkFields = [
  _ProfileField('label', 'Tên liên kết'),
  _ProfileField('url', 'URL'),
];

class _ProfileDraft {
  _ProfileDraft(List<_ProfileField> fields)
    : controllers = {
        for (final field in fields) field.key: TextEditingController(),
      };

  _ProfileDraft.fromJson(Map source, List<_ProfileField> fields)
    : controllers = {
        for (final field in fields)
          field.key: TextEditingController(
            text: source[field.key]?.toString() ?? '',
          ),
      };

  final Map<String, TextEditingController> controllers;

  Map<String, Object?> toJson(List<_ProfileField> fields) => {
    for (final field in fields)
      field.key: _nullable(controllers[field.key]!.text),
  };

  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }
}

class _ProfileError extends StatelessWidget {
  const _ProfileError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('Thử lại')),
        ],
      ),
    ),
  );
}
