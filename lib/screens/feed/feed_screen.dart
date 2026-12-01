import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:share_plus/share_plus.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../core/constants/app_colors.dart';
import '../../core/models/models.dart';
import '../../core/widgets/dialogs/app_confirm_dialog.dart';
import '../../core/widgets/skeleton/smart_skeleton.dart';
import '../../features/bloc/worker_blocs.dart';
import '../../features/repositories/company_repository.dart';
import '../../features/repositories/worker_repository.dart';
import '../company/company_profile_screen.dart';
import '../company/widgets/company_app_bar.dart';
import '../company/widgets/company_home_skeleton.dart';
import '../company/widgets/work_post_card.dart';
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

  int _activeJobs = 0;
  int _newJobsToday = 0;
  late bool _isCompany;
  String? _userAvatarUrl;
  String? _companyName;

  List<Map<String, dynamic>> _workPosts = List<Map<String, dynamic>>.from(CompanyRepository.defaultWorkPosts);
  bool _loadingWorkPosts = false;
  final Set<String> _savedWorkPostIds = {};

  @override
  void initState() {
    super.initState();
    _isCompany = widget.isCompany ?? true;
    if (widget.isCompany == null) {
      _checkUserRole();
    }
    _loadJobCounts();
    _loadUserProfile();
    _loadWorkPosts();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<FeedCubit>().load();
      }
    });
  }

  Future<void> _loadWorkPosts() async {
    setState(() => _loadingWorkPosts = true);
    try {
      final posts = await CompanyRepository().getWorkPosts();
      if (mounted) {
        setState(() {
          _workPosts = posts;
          _loadingWorkPosts = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _workPosts = List<Map<String, dynamic>>.from(CompanyRepository.defaultWorkPosts);
          _loadingWorkPosts = false;
        });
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

  void _showShareModal(FeedPost post) {
    context.read<FeedCubit>().incrementShare(post.id);

    final String authorPart = post.authorName.trim().isNotEmpty
        ? 'Posted by: ${post.authorName.trim()}\n'
        : '';
    final String shareText =
        '${post.content}\n\n${authorPart}-- Shared via BuildHire App';

    try {
      Share.share(
        shareText,
        subject: 'BuildHire Feed Post',
      );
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
            ]);
            if (context.mounted) {
              await context.read<FeedCubit>().load(refresh: true);
            }
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            children: [
              Column(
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
                    'See here whats happening in the market',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Feed Highlights Stat Bar
              FeedStatsBar(
                activeJobs: _activeJobs,
                newJobsToday: _newJobsToday,
                isCompany: false,
              ),

              // Section Header
              Text(
                'Latest Updates',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(height: 14),

              // Posts List Section
              BlocBuilder<FeedCubit, LoadState<List<FeedPost>>>(
                builder: (context, state) {
                  if (state is Idle || state is Loading) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                    );
                  }

                  if (state is Failed<List<FeedPost>>) {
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

                  final loadedList = (state is Loaded<List<FeedPost>>) ? state.data : <FeedPost>[];
                  final allPosts = loadedList.isNotEmpty ? loadedList : FeedCubit.defaultFeedPosts;

                  if (allPosts.isEmpty) {
                    return _buildEmptyState(
                      textTheme,
                      'No feed posts available right now',
                      title: 'No Posts Available',
                      showCreate: false,
                    );
                  }

                  return Column(
                    children: allPosts.map(_buildFeedPost).toList(),
                  );
                },
              ),
              const SizedBox(height: 60),
            ],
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
              _loadWorkPosts(),
            ]);
            if (context.mounted) {
              await context.read<FeedCubit>().load(refresh: true);
            }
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
                  if (state is Idle || state is Loading) {
                    if (_selectedFilter == 1 && !_loadingWorkPosts && _workPosts.isNotEmpty) {
                      // Already loaded work posts, render immediately
                    } else {
                      return Skeletonizer(
                        enabled: true,
                        effect: const ShimmerEffect(
                          baseColor: Color(0xFFE2E8F0),
                          highlightColor: Color(0xFFF8FAFC),
                        ),
                        child: Column(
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

                  final loadedList = (state is Loaded<List<FeedPost>>) ? state.data : <FeedPost>[];
                  final allPosts = loadedList.isNotEmpty ? loadedList : FeedCubit.defaultFeedPosts;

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

                  // Filter 0: All Updates (Both Work Packages & Community Feed)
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

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Work Packages Section in All Updates
                      if (showWork) ...[
                        Row(
                          children: [
                            Icon(Icons.engineering_rounded, size: 18, color: _themePrimary),
                            const SizedBox(width: 6),
                            Text(
                              'Available Work Packages',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.dark,
                              ),
                            ),
                            const Spacer(),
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
                        ..._workPosts.map(_buildWorkPostCard),
                        const SizedBox(height: 10),
                      ],

                      // Community Posts Section in All Updates
                      if (showFeed) ...[
                        if (showWork) ...[
                          Row(
                            children: [
                              Icon(Icons.dynamic_feed_rounded, size: 18, color: _themePrimary),
                              const SizedBox(width: 6),
                              Text(
                                'Community Updates',
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.dark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                        ...allPosts.map(_buildFeedPost),
                      ],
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