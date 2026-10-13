import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_navigation_bar.dart';
import '../../app/theme.dart';
import '../../core/network/api_client.dart';
import '../auth/auth_providers.dart';
import '../auth/auth_models.dart';
import 'job_models.dart';
import 'jobs_providers.dart';

enum _JobTab { discover, recommended, saved }

enum _CandidateJobsAction {
  profile,
  applications,
  interviews,
  conversations,
  notifications,
  reports,
  refresh,
  signOut,
}

class CandidateJobsScreen extends ConsumerStatefulWidget {
  const CandidateJobsScreen({this.showSavedOnly = false, super.key});

  final bool showSavedOnly;

  @override
  ConsumerState<CandidateJobsScreen> createState() =>
      _CandidateJobsScreenState();
}

class _CandidateJobsScreenState extends ConsumerState<CandidateJobsScreen> {
  final _searchController = TextEditingController();
  late _JobTab _tab;
  late Future<JobPageModel> _page;

  @override
  void initState() {
    super.initState();
    _tab = widget.showSavedOnly ? _JobTab.saved : _JobTab.discover;
    _page = _load();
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

  Future<JobPageModel> _load() async {
    final token = await _token();
    final repository = ref.read(jobsRepositoryProvider);
    return switch (_tab) {
      _JobTab.discover => repository.browse(
        token: token,
        query: _searchController.text,
      ),
      _JobTab.recommended => repository.recommendations(token: token),
      _JobTab.saved => repository.saved(token: token),
    };
  }

  void _reload() => setState(() => _page = _load());

  void _changeTab(_JobTab tab) {
    setState(() {
      _tab = tab;
      _page = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(authSessionProvider).asData?.value;

    final displayName = account?.displayName.trim() ?? '';

    // Ví dụ "Nguyễn Văn Minh" -> lấy "Minh"
    final firstName = displayName.isEmpty
        ? 'bạn'
        : displayName.split(RegExp(r'\s+')).last;

    final hour = DateTime.now().hour;

    final greeting = hour < 11
        ? 'Chào buổi sáng'
        : hour < 18
        ? 'Chào buổi chiều'
        : 'Chào buổi tối';
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _tab == _JobTab.saved ? 'Việc làm đã lưu' : 'Khám phá việc làm',
        ),
        actions: [
          PopupMenuButton<_CandidateJobsAction>(
            tooltip: 'Các mục khác',
            icon: const Icon(Icons.more_vert),
            onSelected: (action) async {
              final route = switch (action) {
                _CandidateJobsAction.profile => '/candidate/profile',
                _CandidateJobsAction.applications => '/candidate/applications',
                _CandidateJobsAction.interviews => '/candidate/interviews',
                _CandidateJobsAction.conversations => '/conversations',
                _CandidateJobsAction.notifications => '/notifications',
                _CandidateJobsAction.reports => '/candidate/jobs/reports',
                _CandidateJobsAction.refresh => null,
                _CandidateJobsAction.signOut => null,
              };
              if (action == _CandidateJobsAction.refresh) {
                _reload();
              } else if (action == _CandidateJobsAction.signOut) {
                await ref.read(authGatewayProvider)?.signOut();
                ref.invalidate(authSessionProvider);
              } else {
                context.push(route!);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _CandidateJobsAction.profile,
                child: Text('Hồ sơ ứng viên'),
              ),
              PopupMenuItem(
                value: _CandidateJobsAction.applications,
                child: Text('Đơn ứng tuyển của tôi'),
              ),
              PopupMenuItem(
                value: _CandidateJobsAction.interviews,
                child: Text('Phỏng vấn của tôi'),
              ),
              PopupMenuItem(
                value: _CandidateJobsAction.conversations,
                child: Text('Tin nhắn'),
              ),
              PopupMenuItem(
                value: _CandidateJobsAction.notifications,
                child: Text('Thông báo'),
              ),
              PopupMenuItem(
                value: _CandidateJobsAction.reports,
                child: Text('Báo cáo của tôi'),
              ),
              PopupMenuItem(
                value: _CandidateJobsAction.refresh,
                child: Text('Tải lại danh sách'),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: _CandidateJobsAction.signOut,
                child: Text('Đăng xuất'),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_tab != _JobTab.saved)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: _CandidateGreeting(
                  greeting: greeting,
                  name: firstName,
                  location: 'TP. Hồ Chí Minh',
                ),
              ),

            if (_tab != _JobTab.saved)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: _DiscoveryHero(),
              ),
            if (_tab != _JobTab.saved)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: SegmentedButton<_JobTab>(
                  segments: const [
                    ButtonSegment(
                      value: _JobTab.discover,
                      label: Text('Khám phá'),
                      icon: Icon(Icons.search),
                    ),
                    ButtonSegment(
                      value: _JobTab.recommended,
                      label: Text('Gợi ý'),
                      icon: Icon(Icons.auto_awesome_outlined),
                    ),
                  ],
                  selected: {_tab},
                  onSelectionChanged: (selection) =>
                      _changeTab(selection.first),
                  showSelectedIcon: false,
                ),
              ),
            if (_tab == _JobTab.discover)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _reload(),
                  decoration: InputDecoration(
                    hintText: 'Tìm vị trí, công ty…',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      tooltip: 'Tìm kiếm',
                      onPressed: _reload,
                      icon: const Icon(Icons.arrow_forward),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
            Expanded(
              child: FutureBuilder<JobPageModel>(
                future: _page,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return _LoadError(
                      message: _errorMessage(snapshot.error),
                      onRetry: _reload,
                    );
                  }
                  final jobs = snapshot.data?.items ?? const <JobCardModel>[];
                  if (jobs.isEmpty) {
                    return _EmptyJobs(tab: _tab, onRefresh: _reload);
                  }
                  return RefreshIndicator(
                    onRefresh: () async => _reload(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: jobs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) => _JobCard(
                        job: jobs[index],
                        onTap: () => context.push(
                          '/candidate/jobs/${jobs[index].id}',
                          extra: _tab == _JobTab.saved,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: InternGoNavigationBar(
        role: UserRole.candidate,
        selectedIndex: _tab == _JobTab.saved ? 1 : 0,
      ),
    );
  }
}

class _CandidateGreeting extends StatelessWidget {
  const _CandidateGreeting({
    required this.greeting,
    required this.name,
    required this.location,
  });

  final String greeting;
  final String name;
  final String location;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$greeting, $name 👋',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: InternGoTheme.navy,
              fontWeight: FontWeight.w800,
              fontSize: 21,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            location,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: InternGoTheme.secondaryText, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _DiscoveryHero extends StatelessWidget {
  const _DiscoveryHero();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [InternGoTheme.primary, InternGoTheme.primaryDeep],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ĐÚNG VIỆC. ĐÚNG NGƯỜI.',
                style: TextStyle(
                  color: Color(0xFFD6E4FF),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Mở lối cho kỳ thực tập tiếp theo',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: Colors.white, fontSize: 17, height: 1.35),
              ),
              const SizedBox(height: 5),
              Text(
                'Khám phá cơ hội phù hợp với bạn.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: const Color(0xFFEAF1FF)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(17),
          ),
          child: const Icon(
            Icons.auto_awesome_outlined,
            color: Colors.white,
            size: 24,
          ),
        ),
      ],
    ),
  );
}

class CandidateJobDetailScreen extends ConsumerStatefulWidget {
  const CandidateJobDetailScreen({
    required this.jobId,
    this.wasSaved = false,
    super.key,
  });

  final String jobId;
  final bool wasSaved;

  @override
  ConsumerState<CandidateJobDetailScreen> createState() =>
      _CandidateJobDetailScreenState();
}

class _CandidateJobDetailScreenState
    extends ConsumerState<CandidateJobDetailScreen> {
  late Future<JobCardModel> _job;
  late bool _saved;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _saved = widget.wasSaved;
    _job = _load();
  }

  Future<JobCardModel> _load() async {
    final user = await ref.read(firebaseUserProvider.future);
    final token = await user?.getIdToken();
    if (token == null || token.isEmpty) {
      throw const ApiFailure(code: 'AUTHENTICATION_REQUIRED', statusCode: 401);
    }
    return ref
        .read(jobsRepositoryProvider)
        .detail(token: token, jobId: widget.jobId);
  }

  Future<void> _toggleSave() async {
    setState(() => _saving = true);
    try {
      final user = await ref.read(firebaseUserProvider.future);
      final token = await user?.getIdToken();
      if (token == null || token.isEmpty) {
        throw const ApiFailure(
          code: 'AUTHENTICATION_REQUIRED',
          statusCode: 401,
        );
      }
      final repository = ref.read(jobsRepositoryProvider);
      if (_saved) {
        await repository.unsave(token: token, jobId: widget.jobId);
      } else {
        await repository.save(token: token, jobId: widget.jobId);
      }
      if (!mounted) return;
      setState(() => _saved = !_saved);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_saved ? 'Đã lưu công việc.' : 'Đã bỏ lưu công việc.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_errorMessage(error))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F8FF),
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Chi tiết công việc',
          style: TextStyle(
            color: InternGoTheme.navy,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: FutureBuilder<JobCardModel>(
        future: _job,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || snapshot.data == null) {
            return _LoadError(
              message: _errorMessage(snapshot.error),
              onRetry: () => setState(() => _job = _load()),
            );
          }

          final job = snapshot.data!;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // HEADER CÔNG VIỆC
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE5EAF2)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0C0F172A),
                      blurRadius: 18,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: InternGoTheme.primarySurface,
                            borderRadius: BorderRadius.circular(17),
                          ),
                          child: const Icon(
                            Icons.business_outlined,
                            color: InternGoTheme.primary,
                            size: 27,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                job.companyName,
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(
                                      color: InternGoTheme.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                job.title,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(
                                      color: InternGoTheme.navy,
                                      fontWeight: FontWeight.w800,
                                      height: 1.3,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 18,
                          color: InternGoTheme.secondaryText,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            job.location ?? 'Địa điểm linh hoạt',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: InternGoTheme.secondaryText),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // LƯƠNG + HẠN ỨNG TUYỂN
              Row(
                children: [
                  Expanded(
                    child: _JobInfoBox(
                      icon: Icons.payments_outlined,
                      title: 'Mức lương',
                      value: job.salaryLabel,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _JobInfoBox(
                      icon: Icons.calendar_month_outlined,
                      title: 'Hạn ứng tuyển',
                      value: _date(job.applicationDeadline),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              _DetailSection(title: 'Mô tả công việc', body: job.description),

              _DetailSection(title: 'Yêu cầu ứng viên', body: job.requirements),

              if (job.skills.isNotEmpty)
                _DetailSection(
                  title: 'Kỹ năng',
                  body: job.skills.join('  •  '),
                ),

              if (job.matchReasons.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF3),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFD1FAE5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_outlined,
                            color: InternGoTheme.success,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Vì sao công việc này phù hợp',
                            style: TextStyle(
                              color: InternGoTheme.success,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        job.matchReasons.join('\n'),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // NÚT ỨNG TUYỂN
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: () =>
                      context.push('/candidate/jobs/${widget.jobId}/apply'),
                  icon: const Icon(Icons.send_outlined),
                  label: const Text(
                    'Ứng tuyển ngay',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: InternGoTheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () =>
                      context.push('/candidate/jobs/${widget.jobId}/chat'),
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Liên hệ nhà tuyển dụng'),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _toggleSave,
                  icon: Icon(
                    _saved ? Icons.bookmark : Icons.bookmark_border_outlined,
                  ),
                  label: Text(
                    _saving
                        ? 'Đang lưu...'
                        : _saved
                        ? 'Đã lưu công việc'
                        : 'Lưu công việc',
                  ),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 6),

              TextButton.icon(
                onPressed: () =>
                    context.push('/candidate/jobs/${widget.jobId}/report'),
                icon: const Icon(Icons.flag_outlined, size: 18),
                label: const Text('Báo cáo tin tuyển dụng'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _JobInfoBox extends StatelessWidget {
  const _JobInfoBox({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5EAF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: InternGoTheme.primarySurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: InternGoTheme.primary),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: InternGoTheme.secondaryText),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: InternGoTheme.navy,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({required this.job, required this.onTap});

  final JobCardModel job;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: InternGoTheme.primarySurface,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.business_outlined,
                    color: InternGoTheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    job.companyName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: InternGoTheme.primary),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: InternGoTheme.secondaryText,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(job.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _JobMetadata(
                  icon: Icons.location_on_outlined,
                  label: job.location ?? 'Địa điểm linh hoạt',
                ),
                _JobMetadata(
                  icon: Icons.payments_outlined,
                  label: job.salaryLabel,
                ),
              ],
            ),
            if (job.skills.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: job.skills
                    .take(4)
                    .map((skill) => Chip(label: Text(skill)))
                    .toList(growable: false),
              ),
            ],
            if (job.matchReasons.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 17,
                      color: InternGoTheme.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        job.matchReasons.first,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: InternGoTheme.success),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _JobMetadata extends StatelessWidget {
  const _JobMetadata({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: InternGoTheme.secondaryText),
      const SizedBox(width: 5),
      Flexible(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ],
  );
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFE5EAF2)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: InternGoTheme.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          body,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.6),
        ),
      ],
    ),
  );
}

class _EmptyJobs extends StatelessWidget {
  const _EmptyJobs({required this.tab, required this.onRefresh});

  final _JobTab tab;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final message = switch (tab) {
      _JobTab.discover => 'Chưa có công việc phù hợp với tìm kiếm này.',
      _JobTab.recommended =>
        'Hoàn thiện kỹ năng và thông tin mong muốn để nhận gợi ý phù hợp.',
      _JobTab.saved => 'Các công việc bạn lưu sẽ xuất hiện ở đây.',
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.work_outline,
              size: 44,
              color: InternGoTheme.secondaryText,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Tải lại'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 44,
            color: InternGoTheme.warning,
          ),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    ),
  );
}

String _errorMessage(Object? error) => error is ApiFailure
    ? error.message
    : 'Không thể tải dữ liệu. Vui lòng thử lại.';

String _date(DateTime value) {
  final date = value.toLocal();
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
