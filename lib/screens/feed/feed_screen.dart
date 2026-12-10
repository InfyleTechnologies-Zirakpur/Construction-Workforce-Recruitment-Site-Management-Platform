import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/models.dart';
import '../../core/widgets/dialogs/app_confirm_dialog.dart';
import '../../core/widgets/sheets/app_modal_sheet.dart';
import '../../core/widgets/skeleton/smart_skeleton.dart';
import '../../features/bloc/worker_blocs.dart';
import '../../features/repositories/company_repository.dart';
import '../../features/repositories/worker_repository.dart';
import '../company/company_profile_screen.dart';
import '../company/widgets/company_app_bar.dart';
import '../company/widgets/company_home_skeleton.dart';
import '../company/widgets/work_post_card.dart';
import '../home/widgets/home_job_card.dart';
import '../home/widgets/job_details_sheet.dart';
import '../profile/worker_profile_screen.dart';
import 'create_feed_screen.dart';
import 'widgets/feed_comments_sheet.dart';
import 'widgets/feed_post_card.dart';
import 'widgets/feed_share_sheet.dart';
import 'widgets/feed_stats_bar.dart';
import 'widgets/gradient_header_layout.dart';

class FeedScreen extends StatefulWidget {
  final bool? isCompany;
  const FeedScreen({super.key, this.isCompany});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  // 0 = All Updates, 1 = Work Packages, 2 = Community, 3 = My Posts
  int _selectedFilter = 0;
  // 0 = All Updates, 1 = Jobs, 2 = Posts (for Job Seeker Home Feed)
  int _workerFilter = 0;

  int _activeJobs = 0;
  int _newJobsToday = 0;
  late bool _isCompany;
  String? _userAvatarUrl;
  String? _companyName;

  List<Map<String, dynamic>> _workPosts = [];
  List<Map<String, dynamic>> _unifiedFeedItems = [];
  bool _loadingWorkPosts = true;
  final Set<String> _savedWorkPostIds = {};

  List<Job> _workerJobs = [];
  List<Map<String, dynamic>> _workerUnifiedFeedItems = [];
  bool _loadingWorkerFeed = true;

  @override
  void initState() {
    super.initState();
    _isCompany = widget.isCompany ?? true;
    if (widget.isCompany == null) {
      _checkUserRole();
    }
    _loadJobCounts();
    _loadUserProfile();
    if (_isCompany) {
      _loadingWorkerFeed = false;
      _loadCompanyHomeFeed();
    } else {
      _loadingWorkPosts = false;
      _loadWorkerHomeFeed();
    }
  }

  Future<void> _loadWorkerHomeFeed({bool refresh = false}) async {
    if (!refresh || (_workerJobs.isEmpty && _workerUnifiedFeedItems.isEmpty)) {
      setState(() => _loadingWorkerFeed = true);
    }
    try {
      final homeData = await WorkerRepository().fetchWorkerHomeFeed();
      final jobs = (homeData['jobs'] as List<Job>?) ?? [];
      final posts = (homeData['posts'] as List<FeedPost>?) ?? [];
      final feedItems =
          (homeData['feedItems'] as List<Map<String, dynamic>>?) ?? [];

      if (mounted) {
        await context.read<FeedCubit>().hydrateFromHomeFeed(posts);
      }
      if (mounted) {
        setState(() {
          _workerJobs = jobs;
          _workerUnifiedFeedItems = feedItems;
          _loadingWorkerFeed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingWorkerFeed = false);
        context.read<FeedCubit>().load(refresh: refresh);
      }
    }
  }

  Future<void> _loadCompanyHomeFeed({bool refresh = false}) async {
    if (!refresh || (_workPosts.isEmpty && _unifiedFeedItems.isEmpty)) {
      setState(() => _loadingWorkPosts = true);
    }
    try {
      final homeData = await CompanyRepository().getHomeFeed();
      final workPosts = (homeData['workPosts'] as List<Map<String, dynamic>>?) ?? [];
      final posts = (homeData['posts'] as List<FeedPost>?) ?? [];
      final feedItems = (homeData['feedItems'] as List<Map<String, dynamic>>?) ?? [];

      if (mounted) {
        await context.read<FeedCubit>().hydrateFromHomeFeed(posts);
      }
      if (mounted) {
        setState(() {
          _workPosts = workPosts;
          _unifiedFeedItems = feedItems;
          _loadingWorkPosts = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingWorkPosts = false);
        context.read<FeedCubit>().load(refresh: refresh);
      }
    }
  }

  void _toggleSaveWorkPost(String id) {
    setState(() {
      if (_savedWorkPostIds.contains(id)) {
        _savedWorkPostIds.remove(id);
      } else {
        _savedWorkPostIds.add(id);
      }
    });
  }

  Future<void> _checkUserRole() async {
    try {
      const storage = FlutterSecureStorage(
        aOptions: AndroidOptions(encryptedSharedPreferences: true),
      );
      final role = await storage.read(key: 'role');
      if (mounted && role != null) {
        setState(() {
          _isCompany = role == 'company' || role == 'subcontractor';
        });
      }
    } catch (_) {}
  }

  Future<void> _loadJobCounts() async {
    try {
      final counts = await WorkerRepository().getJobCounts();
      if (mounted) {
        setState(() {
          _activeJobs = counts['activeJobs'] ?? 0;
          _newJobsToday = counts['newJobsToday'] ?? 0;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadUserProfile() async {
    try {
      const storage = FlutterSecureStorage(
        aOptions: AndroidOptions(encryptedSharedPreferences: true),
      );
      final avatar = await storage.read(key: 'avatarUrl');
      if (mounted && avatar != null && avatar.isNotEmpty) {
        setState(() => _userAvatarUrl = avatar);
      }
      final savedName = await storage.read(key: 'companyName');
      if (mounted && savedName != null && savedName.isNotEmpty) {
        setState(() => _companyName = savedName);
      }
      if (_isCompany) {
        final profile = await CompanyRepository().getMyCompanyProfile();
        if (mounted && profile != null) {
          final logo = (profile['logoUrl'] ?? profile['avatarUrl'])?.toString();
          if (logo != null && logo.isNotEmpty) {
            setState(() => _userAvatarUrl = logo);
          }
          final compName = (profile['name'] ?? profile['companyName'] ?? profile['businessName'])?.toString();
          if (compName != null && compName.trim().isNotEmpty) {
            setState(() => _companyName = compName.trim());
            await storage.write(key: 'companyName', value: compName.trim());
          }
        }
      }
    } catch (_) {}
  }

  void _openMyProfile() {
    if (_isCompany) {
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (_) => const CompanyProfileScreen(isReadOnly: false),
            ),
          )
          .then((_) => _loadUserProfile());
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const WorkerProfileScreen(),
        ),
      );
    }
  }

  void _openAuthorProfile(FeedPost post) {
    if (post.isMyPost) {
      _openMyProfile();
      return;
    }

    final isWorker = post.authorRole.toLowerCase().contains('seeker') ||
        post.authorRole.toLowerCase().contains('worker') ||
        post.authorRole.toLowerCase().contains('labor');

    if (isWorker) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const WorkerProfileScreen(),
        ),
      );
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CompanyProfileScreen(
            userId: post.authorId,
            companyId: post.companyId,
            isReadOnly: true,
          ),
        ),
      );
    }
  }

  Color get _themePrimary => _isCompany ? AppColors.companyPrimary : AppColors.primary;

  void _openCreatePost() {
    Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => CreateFeedScreen(isCompany: _isCompany)))
        .then((created) {
      if (created == true && mounted) {
        setState(() => _selectedFilter = 3);
      }
    });
  }

  String _formatTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return diff.inHours == 1 ? '1 hour ago' : '${diff.inHours} hours ago';
    if (diff.inDays < 7) return diff.inDays == 1 ? '1 day ago' : '${diff.inDays} days ago';
    return '${time.day}/${time.month}/${time.year}';
  }

  void _showCommentsModal(FeedPost post) {
    FeedCommentsSheet.show(context, post, isCompany: _isCompany);
  }

  Future<void> _showShareModal(FeedPost post) async {
    final String authorPart = post.authorName.trim().isNotEmpty
        ? 'Posted by: ${post.authorName.trim()}\n'
        : '';
    final String shareText =
        '${post.content}\n\n${authorPart}-- Shared via Flowhire App';

    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          text: shareText,
          subject: 'Flowhire Feed Post',
        ),
      );
      if (mounted && result.status != ShareResultStatus.dismissed) {
        await context.read<FeedCubit>().incrementShare(post.id);
      }
    } catch (_) {
      if (mounted) {
        FeedShareSheet.show(context, post);
      }
    }
  }

  void _openEditPost(FeedPost post) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CreateFeedScreen(postToEdit: post, isCompany: _isCompany)),
    );
  }

  Future<void> _confirmDeletePost(FeedPost post) async {
    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Delete Post?',
      message: 'Are you sure you want to delete this post? This action cannot be undone.',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      icon: Icons.delete_outline_rounded,
      isDestructive: false,
      isCompany: _isCompany,
    );

    if (confirmed && mounted) {
      context.read<FeedCubit>().deletePost(post.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Post deleted successfully.'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Widget _buildHeader(BuildContext context, double progress) {
    return CompanyAppBar(
      logoUrl: _userAvatarUrl,
      companyName: _companyName,
      onProfileTap: _openMyProfile,
      gradientProgress: progress,
    );
  }

  Widget _buildFilterChip(String label, int index) {
    final isSelected = _selectedFilter == index;
    final activeBg = _isCompany ? AppColors.companyTagBackground : AppColors.peachBackground;
    final activeBorder = _isCompany ? AppColors.companyTagBorder : AppColors.peachBorder;
    final activeText = _isCompany ? AppColors.companyPrimary : AppColors.primary;

    return InkWell(
      onTap: () => setState(() => _selectedFilter = index),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? activeBorder : const Color(0xFFEAECF0),
            width: 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? activeText : const Color(0xFF6B7280),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    TextTheme textTheme,
    String subtitle, {
    String title = 'No post here',
    bool showCreate = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _themePrimary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.feed_outlined,
                size: 44,
                color: _themePrimary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 20,
                color: AppColors.dark,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                fontSize: 15,
              ),
              textAlign: TextAlign.center,
            ),
            if (_isCompany && showCreate) ...[
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _openCreatePost,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Create Post'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _themePrimary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWorkPostCard(Map<String, dynamic> wp) {
    final wpId = wp['id']?.toString() ?? '';
    return WorkPostCard(
      post: wp,
      isSaved: _savedWorkPostIds.contains(wpId),
      onSaveToggle: () => _toggleSaveWorkPost(wpId),
      onApplied: (updated) {
        setState(() {
          final idx = _workPosts.indexWhere((p) => p['id'] == wpId);
          if (idx != -1) _workPosts[idx] = updated;
        });
      },
    );
  }

  Widget _buildFeedPost(FeedPost post) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: FeedPostCard(
        post: post,
        formattedTime: _formatTime(post.createdAt),
        onLikeToggle: () => context.read<FeedCubit>().toggleLike(post.id),
        onCommentTap: () => _showCommentsModal(post),
        onShareTap: () => _showShareModal(post),
        onEditTap: post.isMyPost ? () => _openEditPost(post) : null,
        onDeleteTap: post.isMyPost ? () => _confirmDeletePost(post) : null,
        onProfileTap: () => _openAuthorProfile(post),
        isCompany: _isCompany,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (!_isCompany) {
      return _buildWorkerFeed(context, textTheme);
    }

    return _buildCompanyFeed(context, textTheme);
  }

  Widget _buildWorkerFeed(BuildContext context, TextTheme textTheme) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: _themePrimary,
          onRefresh: () async {
            await Future.wait([
              _loadJobCounts(),
              _loadUserProfile(),
              _loadWorkerHomeFeed(refresh: true),
            ]);
            if (context.mounted) {
              await context.read<JobsCubit>().load(null, true);
            }
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Industry Feed',
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.dark,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Latest jobs from companies & subcontractors and community posts',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Feed Highlights Stat Bar
                      FeedStatsBar(
                        activeJobs: _activeJobs,
                        newJobsToday: _newJobsToday,
                        isCompany: false,
                      ),

                      // Filter Chips (All Updates / Latest Jobs / Posts)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildWorkerFilterChip('All Updates', 0),
                            const SizedBox(width: 8),
                            _buildWorkerFilterChip('Jobs (${_workerJobs.length})', 1),
                            const SizedBox(width: 8),
                            _buildWorkerFilterChip('Posts', 2),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Section Header
                      Text(
                        _workerFilter == 1
                            ? 'Latest Job Postings'
                            : (_workerFilter == 2 ? 'Community Posts' : 'Latest Feed'),
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 20,
                          color: AppColors.dark,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),

              // Unified Jobs + Posts List Section
              BlocBuilder<JobsCubit, LoadState<List<Job>>>(
                builder: (context, jobsState) {
                  return BlocBuilder<FeedCubit, LoadState<List<FeedPost>>>(
                    builder: (context, feedState) {
                      final waitingFeed =
                          _loadingWorkerFeed ||
                          ((feedState is Idle || feedState is Loading) &&
                              _workerFilter != 1);

                      if (waitingFeed &&
                          _workerJobs.isEmpty &&
                          _workerUnifiedFeedItems.isEmpty) {
                        return const SliverPadding(
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          sliver: SliverToBoxAdapter(
                            child: SmartSkeleton.list(
                              itemCount: 4,
                              hasLeading: true,
                              leadingIsCircle: true,
                              titleWords: 3,
                              subtitleWords: 4,
                              hasMeta: true,
                              hasTags: true,
                              tagCount: 2,
                            ),
                          ),
                        );
                      }

                      final cubitJobs = (jobsState is Loaded<List<Job>>)
                          ? jobsState.data
                          : const <Job>[];
                      final jobById = <String, Job>{
                        for (final j in _workerJobs) j.id: j,
                        for (final j in cubitJobs) j.id: j,
                      };
                      final displayJobs = _workerJobs.isNotEmpty
                          ? _workerJobs.map((j) => jobById[j.id] ?? j).toList()
                          : cubitJobs;

                      final allPosts = (feedState is Loaded<List<FeedPost>>)
                          ? feedState.data
                          : <FeedPost>[];
                      final postById = <String, FeedPost>{
                        for (final p in allPosts) p.id: p,
                      };

                      Widget buildJobItem(Job rawJob) {
                        final liveJob = jobById[rawJob.id] ?? rawJob;
                        return HomeJobCard(
                          job: liveJob,
                          margin: const EdgeInsets.only(bottom: 14),
                          onTap: () {
                            showSmoothModalSheet(
                              context: context,
                              builder: (_) => JobDetailsSheet(job: liveJob),
                            );
                          },
                          onSaveToggle: () {
                            if (liveJob.saved) {
                              context.read<JobsCubit>().unsave(liveJob.id);
                            } else {
                              context.read<JobsCubit>().save(liveJob.id);
                            }
                            setState(() {
                              _workerJobs = _workerJobs
                                  .map((j) => j.id == liveJob.id
                                      ? j.copyWith(saved: !liveJob.saved)
                                      : j)
                                  .toList();
                            });
                          },
                        );
                      }

                      if (_workerFilter == 1) {
                        if (displayJobs.isEmpty) {
                          return SliverToBoxAdapter(
                            child: _buildEmptyState(
                              textTheme,
                              'No job postings available right now',
                              title: 'No Jobs Available',
                              showCreate: false,
                            ),
                          );
                        }
                        return SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          sliver: SliverList.builder(
                            addAutomaticKeepAlives: false,
                            itemCount: displayJobs.length,
                            itemBuilder: (_, index) => buildJobItem(displayJobs[index]),
                          ),
                        );
                      }

                      if (_workerFilter == 2) {
                        if (feedState is Failed<List<FeedPost>> && allPosts.isEmpty) {
                          return SliverToBoxAdapter(
                            child: Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('Failed to load posts', style: textTheme.titleMedium),
                                  const SizedBox(height: 8),
                                  ElevatedButton(
                                    onPressed: () => _loadWorkerHomeFeed(refresh: true),
                                    style: ElevatedButton.styleFrom(backgroundColor: _themePrimary),
                                    child: const Text('Retry', style: TextStyle(color: Colors.white)),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        if (allPosts.isEmpty) {
                          return SliverToBoxAdapter(
                            child: _buildEmptyState(
                              textTheme,
                              'No community posts available right now',
                              title: 'No Posts Available',
                              showCreate: false,
                            ),
                          );
                        }
                        return SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          sliver: SliverList.builder(
                            addAutomaticKeepAlives: false,
                            itemCount: allPosts.length,
                            itemBuilder: (_, index) => _buildFeedPost(allPosts[index]),
                          ),
                        );
                      }

                      // _workerFilter == 0: Unified newest-first feed (Jobs + Posts)
                      final widgets = <Widget>[];
                      final seenPostIds = <String>{};
                      final seenJobIds = <String>{};

                      final unifiedPostIds = _workerUnifiedFeedItems
                          .where((e) => e['type'] == 'post' && e['data'] is FeedPost)
                          .map((e) => (e['data'] as FeedPost).id)
                          .toSet();
                      for (final p in allPosts) {
                        if (!unifiedPostIds.contains(p.id) && seenPostIds.add(p.id)) {
                          widgets.add(_buildFeedPost(p));
                        }
                      }

                      for (final entry in _workerUnifiedFeedItems) {
                        final type = (entry['type'] ?? '').toString();
                        final data = entry['data'];
                        if (type == 'job' && data is Job) {
                          if (seenJobIds.add(data.id)) {
                            widgets.add(buildJobItem(data));
                          }
                        } else if (type == 'post' && data is FeedPost) {
                          final livePost = postById[data.id] ?? data;
                          if (seenPostIds.add(livePost.id)) {
                            widgets.add(_buildFeedPost(livePost));
                          }
                        }
                      }

                      if (widgets.isEmpty) {
                        for (final j in displayJobs) {
                          if (seenJobIds.add(j.id)) widgets.add(buildJobItem(j));
                        }
                        for (final p in allPosts) {
                          if (seenPostIds.add(p.id)) widgets.add(_buildFeedPost(p));
                        }
                      }

                      if (widgets.isEmpty) {
                        return SliverToBoxAdapter(
                          child: _buildEmptyState(
                            textTheme,
                            'No jobs or posts available right now',
                            title: 'No Updates Yet',
                            showCreate: false,
                          ),
                        );
                      }

                      return SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverList.builder(
                          addAutomaticKeepAlives: false,
                          itemCount: widgets.length,
                          itemBuilder: (_, index) => widgets[index],
                        ),
                      );
                    },
                  );
                },
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 60)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWorkerFilterChip(String label, int index) {
    final isSelected = _workerFilter == index;
    return InkWell(
      onTap: () => setState(() => _workerFilter = index),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.peachBackground : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.peachBorder : const Color(0xFFEAECF0),
            width: 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? AppColors.primary : const Color(0xFF6B7280),
          ),
        ),
      ),
    );
  }

  Widget _buildCompanyFeed(BuildContext context, TextTheme textTheme) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: GradientHeaderLayout(
        color: _themePrimary, // top gradient color
        headerBuilder: _buildHeader,
        child: RefreshIndicator(
          color: _themePrimary,
          onRefresh: () async {
            await Future.wait([
              _loadJobCounts(),
              _loadUserProfile(),
              _loadCompanyHomeFeed(refresh: true),
            ]);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: [
              // Filter Tabs (All Updates, Work Packages, Community, My Posts)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip('All Updates', 0),
                    const SizedBox(width: 8),
                    _buildFilterChip('Work Packages (${_workPosts.length})', 1),
                    const SizedBox(width: 8),
                    _buildFilterChip('Community', 2),
                    if (_isCompany) ...[
                      const SizedBox(width: 8),
                      _buildFilterChip('My Posts', 3),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Posts List Section
              BlocBuilder<FeedCubit, LoadState<List<FeedPost>>>(
                builder: (context, state) {
                  final waitingWork = _loadingWorkPosts && _selectedFilter != 2 && _selectedFilter != 3;
                  final waitingFeed = (state is Idle || state is Loading) && _selectedFilter != 1;
                  if (waitingWork || waitingFeed) {
                    if (_selectedFilter == 1 && !_loadingWorkPosts) {
                      // Work packages finished loading
                    } else {
                      return SmartSkeleton.custom(
                        enabled: true,
                        itemCount: 1,
                        spacing: 0,
                        itemBuilder: (_, __) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_selectedFilter != 2 && _selectedFilter != 3) ...[
                              const WorkPostCardSkeleton(),
                              const WorkPostCardSkeleton(),
                            ],
                            if (_selectedFilter != 1) ...[
                              const FeedPostCardSkeleton(showMedia: true),
                              const FeedPostCardSkeleton(showMedia: false),
                            ],
                          ],
                        ),
                      );
                    }
                  }

                  if (state is Failed<List<FeedPost>>) {
                    if (_selectedFilter == 1 && _workPosts.isNotEmpty) {
                      // Allow browsing work posts even if feed fails
                    } else if (_selectedFilter == 0 && _workPosts.isNotEmpty) {
                      // Show work posts and then error/retry for feed
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ..._workPosts.map(_buildWorkPostCard),
                          const SizedBox(height: 16),
                          Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Failed to load feed posts', style: textTheme.titleSmall),
                                const SizedBox(height: 8),
                                ElevatedButton(
                                  onPressed: () => context.read<FeedCubit>().load(),
                                  style: ElevatedButton.styleFrom(backgroundColor: _themePrimary),
                                  child: const Text('Retry Feed', style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    } else {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Failed to load feed', style: textTheme.titleMedium),
                            const SizedBox(height: 8),
                            ElevatedButton(
                              onPressed: () => context.read<FeedCubit>().load(),
                              style: ElevatedButton.styleFrom(backgroundColor: _themePrimary),
                              child: const Text('Retry', style: TextStyle(color: Colors.white)),
                            ),
                          ],
                        ),
                      );
                    }
                  }

                  final allPosts = (state is Loaded<List<FeedPost>>) ? state.data : <FeedPost>[];

                  // Filter 1: Work Packages Only
                  if (_selectedFilter == 1) {
                    if (_workPosts.isEmpty) {
                      return _buildEmptyState(
                        textTheme,
                        'No work packages available at the moment',
                        title: 'No Work Packages',
                        showCreate: false,
                      );
                    }
                    return Column(
                      children: _workPosts.map(_buildWorkPostCard).toList(),
                    );
                  }

                  // Filter 2: Community Feed Only
                  if (_selectedFilter == 2) {
                    if (allPosts.isEmpty) {
                      return _buildEmptyState(
                        textTheme,
                        'No community posts available right now',
                        title: 'No Community Posts',
                        showCreate: _isCompany,
                      );
                    }
                    return Column(
                      children: allPosts.map(_buildFeedPost).toList(),
                    );
                  }

                  // Filter 3: My Posts Only
                  if (_selectedFilter == 3) {
                    final myPosts = allPosts.where((p) => p.isMyPost).toList();
                    if (myPosts.isEmpty) {
                      return _buildEmptyState(
                        textTheme,
                        'You haven\'t posted anything yet',
                        title: 'No Posts Yet',
                        showCreate: _isCompany,
                      );
                    }
                    return Column(
                      children: myPosts.map(_buildFeedPost).toList(),
                    );
                  }

                  // Filter 0: All Updates — unified newest-first feed (latest job/work cards & latest posts first)
                  final showWork = _workPosts.isNotEmpty;
                  final showFeed = allPosts.isNotEmpty;

                  if (!showWork && !showFeed) {
                    return _buildEmptyState(
                      textTheme,
                      'No updates or posts available right now',
                      title: 'Feed is Empty',
                      showCreate: _isCompany,
                    );
                  }

                  final postById = <String, FeedPost>{
                    for (final p in allPosts) p.id: p,
                  };
                  final seenPostIds = <String>{};
                  final timelineWidgets = <Widget>[];

                  // Include any newly created local/optimistic posts not yet in _unifiedFeedItems first
                  final itemPostIds = _unifiedFeedItems
                      .where((e) => e['type'] == 'post' && e['data'] is FeedPost)
                      .map((e) => (e['data'] as FeedPost).id)
                      .toSet();
                  for (final p in allPosts) {
                    if (!itemPostIds.contains(p.id) && seenPostIds.add(p.id)) {
                      timelineWidgets.add(_buildFeedPost(p));
                    }
                  }

                  for (final entry in _unifiedFeedItems) {
                    final type = (entry['type'] ?? '').toString();
                    final data = entry['data'];
                    if (type == 'work_post' && data is Map<String, dynamic>) {
                      final id = (data['id'] ?? '').toString();
                      final freshWp = _workPosts.firstWhere(
                        (w) => (w['id'] ?? '').toString() == id,
                        orElse: () => data,
                      );
                      timelineWidgets.add(_buildWorkPostCard(freshWp));
                    } else if (type == 'post' && data is FeedPost) {
                      final livePost = postById[data.id];
                      if (livePost != null && seenPostIds.add(livePost.id)) {
                        timelineWidgets.add(_buildFeedPost(livePost));
                      }
                    }
                  }

                  if (timelineWidgets.isEmpty) {
                    timelineWidgets.addAll([
                      ..._workPosts.map(_buildWorkPostCard),
                      ...allPosts.map(_buildFeedPost),
                    ]);
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.flash_on_rounded, size: 18, color: _themePrimary),
                          const SizedBox(width: 6),
                          Text(
                            'Latest Feed',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.dark,
                            ),
                          ),
                          const Spacer(),
                          if (showWork)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${_workPosts.length} open',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: _themePrimary,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...timelineWidgets,
                    ],
                  );
                },
              ),
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
      // floatingActionButton: _isCompany
      //     ? FloatingActionButton.extended(
      //         onPressed: _openCreatePost,
      //         backgroundColor: _themePrimary,
      //         elevation: 2,
      //         highlightElevation: 4,
      //         shape: RoundedRectangleBorder(
      //           borderRadius: BorderRadius.circular(16),
      //         ),
      //         icon: const Icon(Icons.edit, color: Colors.white, size: 20),
      //         label: const Text(
      //           'Create Post',
      //           style: TextStyle(
      //             color: Colors.white,
      //             fontWeight: FontWeight.w700,
      //             fontSize: 16,
      //           ),
      //         ),
      //       )
      //     : null,
    );
  }
}