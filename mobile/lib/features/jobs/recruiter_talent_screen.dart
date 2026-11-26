import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/network/api_client.dart';
import '../../core/widgets/app_motion.dart';
import '../../core/widgets/app_skeletons.dart';
import '../auth/auth_providers.dart';
import '../company/company_providers.dart';
import 'jobs_providers.dart';

class RecruiterTalentScreen extends ConsumerStatefulWidget {
  const RecruiterTalentScreen({super.key});

  @override
  ConsumerState<RecruiterTalentScreen> createState() =>
      _RecruiterTalentScreenState();
}

class _RecruiterTalentScreenState extends ConsumerState<RecruiterTalentScreen> {
  final _searchController = TextEditingController();
  bool _openToWorkOnly = true;
  late Future<List<Map<String, dynamic>>> _candidates;
  List<Map<String, dynamic>> _myJobs = const [];

  @override
  void initState() {
    super.initState();
    _candidates = _load();
    _loadMyJobs();
  }

  @override
  void dispose() {
    _searchController.dispose();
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

  Future<List<Map<String, dynamic>>> _load() async {
    final token = await _token();
    return ref.read(jobsRepositoryProvider).searchCandidates(
      token: token,
      keyword: _searchController.text,
      openToWorkOnly: _openToWorkOnly,
    );
  }

  Future<void> _loadMyJobs() async {
    try {
      final token = await _token();
      final companies = await ref
          .read(companyRepositoryProvider)
          .mine(token: token);
      final activeJobs = <Map<String, dynamic>>[];
      for (final company in companies) {
        final companyId = company['id'] as String?;
        if (companyId == null) continue;
        final page = await ref
            .read(jobsRepositoryProvider)
            .companyJobs(token: token, companyId: companyId);
        activeJobs.addAll(page.items.where((j) => j['status'] == 'ACTIVE'));
      }
      if (!mounted) return;
      setState(() {
        _myJobs = activeJobs;
      });
    } catch (_) {
      // Ignore; handled when inviting if empty.
    }
  }

  void _reload() {
    setState(() {
      _candidates = _load();
    });
  }

  Future<void> _invite(Map<String, dynamic> candidate) async {
    if (_myJobs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bạn cần có ít nhất 1 tin đang tuyển để mời ứng viên.'),
        ),
      );
      return;
    }
    final candidateId = candidate['userId'] as String? ?? '';
    if (candidateId.isEmpty) return;

    String selectedJobId = _myJobs.first['id'] as String;
    final messageController = TextEditingController(
      text:
          'Chào bạn, hồ sơ của bạn rất phù hợp với vị trí tại công ty chúng tôi. Mời bạn ứng tuyển nhé!',
    );

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              20 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Mời ${candidate['fullName'] ?? 'ứng viên'} ứng tuyển',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedJobId,
                  decoration: const InputDecoration(
                    labelText: 'Chọn tin tuyển dụng',
                  ),
                  items: _myJobs
                      .map(
                        (j) => DropdownMenuItem(
                          value: j['id'] as String,
                          child: Text(
                            j['title'] as String? ?? 'Tin tuyển dụng',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setModalState(() => selectedJobId = value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: messageController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Lời nhắn mời'),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(true),
                  icon: const Icon(Icons.send_outlined),
                  label: const Text('Gửi lời mời'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) {
      messageController.dispose();
      return;
    }

    try {
      final token = await _token();
      await ref.read(jobsRepositoryProvider).inviteCandidate(
        token: token,
        candidateUserId: candidateId,
        jobId: selectedJobId,
        message: messageController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã gửi lời mời ứng tuyển tới ứng viên.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiFailure ? error.message : 'Không thể gửi lời mời.',
          ),
        ),
      );
    } finally {
      messageController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Scaffold(
      appBar: AppBar(title: const Text('Tìm kiếm ứng viên')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _reload(),
              decoration: InputDecoration(
                hintText: 'Tìm theo tên, kỹ năng, địa điểm...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: _reload,
                ),
              ),
            ),
          ),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            title: const Text('Chỉ hiện ứng viên đang mở tìm việc'),
            value: _openToWorkOnly,
            onChanged: (value) {
              setState(() {
                _openToWorkOnly = value;
                _candidates = _load();
              });
            },
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => _reload(),
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _candidates,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const JobListSkeleton();
                  }
                  if (snapshot.hasError) {
                    return ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        Center(
                          child: Text(
                            snapshot.error is ApiFailure
                                ? (snapshot.error! as ApiFailure).message
                                : 'Không thể tải danh sách ứng viên.',
                          ),
                        ),
                      ],
                    );
                  }
                  final items = snapshot.data ?? const [];
                  if (items.isEmpty) {
                    return ListView(
                      padding: const EdgeInsets.all(24),
                      children: const [
                        Center(child: Text('Không tìm thấy ứng viên phù hợp.')),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final candidate = items[index];
                      final skills = (candidate['skills'] as List? ?? const [])
                          .whereType<Map>()
                          .map((s) => s['name'] as String? ?? '')
                          .where((s) => s.isNotEmpty)
                          .toList();
                      final isOpen = candidate['isOpenToWork'] == true;
                      return StaggeredItem(
                        index: index,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        candidate['fullName'] as String? ??
                                            'Ứng viên',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleMedium,
                                      ),
                                    ),
                                    if (isOpen)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colors.successSurface,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Text(
                                          'Open to work',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: colors.success,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                if (candidate['desiredLocation']
                                    case final String loc) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Địa điểm mong muốn: $loc',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                                if (candidate['introduction']
                                    case final String intro) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    intro,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodyMedium,
                                  ),
                                ],
                                if (skills.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: skills
                                        .take(5)
                                        .map((s) => Chip(label: Text(s)))
                                        .toList(),
                                  ),
                                ],
                                const SizedBox(height: 10),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: FilledButton.tonalIcon(
                                    onPressed: () => _invite(candidate),
                                    icon: const Icon(
                                      Icons.mail_outline,
                                      size: 18,
                                    ),
                                    label: const Text('Mời ứng tuyển'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
