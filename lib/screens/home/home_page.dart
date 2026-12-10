import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/construction_skills.dart';
import '../../core/models/models.dart';
import '../../core/widgets/sheets/app_modal_sheet.dart';
import '../../core/widgets/skeleton/smart_skeleton.dart';
import '../../features/bloc/worker_blocs.dart';
import '../feed/feed_screen.dart';
import '../jobs/my_jobs_screen.dart';
import '../messages/messages_screen.dart';
import '../profile/complete_profile_screen.dart';
import '../profile/worker_profile_screen.dart';
import '../search/search_screen.dart';
import 'widgets/home_app_bar.dart';
import 'widgets/home_job_card.dart';
import 'widgets/home_search_bar.dart';
import 'widgets/job_details_sheet.dart';
import 'widgets/jobs_stats_bar.dart';
import 'widgets/trade_filter_bar.dart';

class HomePage extends StatefulWidget {
  final int initialNavIndex;

  const HomePage({super.key, this.initialNavIndex = 0});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late int _navIndex;
  late final Set<int> _mountedTabs;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  String? _selectedTrade;

  static final List<String> _tradeList = [
    'All',
    ...ConstructionSkills.allSkills,
    'Laborer',
  ];

  @override
  void initState() {
    super.initState();
    _navIndex = widget.initialNavIndex;
    _mountedTabs = {_navIndex};
    context.read<JobsCubit>().load();
    context.read<NotificationsCubit>().load();
    context.read<ProfileCubit>().load();
    context.read<DashboardCubit>().load();
  }

  void _selectNavTab(int index) {
    if (_navIndex == index && _mountedTabs.contains(index)) return;
    setState(() {
      _navIndex = index;
      _mountedTabs.add(index);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesTrade(Job job, String trade) {
    final lowerTrade = trade.toLowerCase();
    final cleanPhrase = lowerTrade.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();
    final tokens = cleanPhrase
        .split(RegExp(r'[\s/]+'))
        .where((t) => t.length > 2 && t != 'and' && t != 'operator' && t != 'driver')
        .toList();

    bool matchesText(String text) {
      final t = text.toLowerCase();
      if (t.contains(lowerTrade) || t.contains(cleanPhrase)) return true;
      if (tokens.isNotEmpty && tokens.every((tok) => t.contains(tok))) return true;
      return false;
    }

    return matchesText(job.title) ||
        job.skills.any(matchesText) ||
        matchesText(job.description);
  }


  void _showJobDetails(BuildContext context, Job job) {
    showSmoothModalSheet(
      context: context,
      builder: (_) => JobDetailsSheet(job: job),
    );
  }

  Widget _buildJobsHeader(BuildContext context) {
    return BlocBuilder<JobsCubit, LoadState<List<Job>>>(
      builder: (context, state) {
        final total = state is Loaded<List<Job>> ? state.data.length : 0;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Open Opportunities',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                  letterSpacing: -0.3,
                ),
              ),
              if (total > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.peachBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.peachBorder,
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    '$total active',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.peachText,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildJobsTab(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => context.read<JobsCubit>().load(),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  HomeSearchBar(
                    controller: _searchController,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SearchScreen(
                            initialQuery: _searchController.text,
                          ),
                        ),
                      ).then((_) {
                        if (context.mounted) {
                          context.read<JobsCubit>().restoreAndRefresh();
                        }
                      });
                    },
                    onChanged: (val) => setState(() => _searchQuery = val),
                    onClear: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  ),
                  TradeFilterBar(
                    tradeList: _tradeList,
                    selectedTrade: _selectedTrade,
                    onTradeSelected: (trade) =>
                        setState(() => _selectedTrade = trade),
                  ),
                  const JobsStatsBar(),
                  BlocBuilder<ProfileCubit, LoadState<WorkerProfile>>(
                    builder: (context, profileState) {
                      if (profileState is! Loaded<WorkerProfile>) return const SizedBox.shrink();
                      final profile = profileState.data;
                      final isKycVerified = profile.documents.any((d) {
                        final t = (d['type'] ?? '').toString().trim().toLowerCase();
                        return t.startsWith('skill');
                      });
                      if (isKycVerified) return const SizedBox.shrink();

                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CompleteProfileScreen(
                                  phoneNumber: profile.phone,
                                ),
                              ),
                            ).then((_) {
                              if (context.mounted) {
                                context.read<ProfileCubit>().load();
                              }
                            });
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: AppColors.peachBackground,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.peachBorder,
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.assignment_ind_outlined,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Complete Your Profile',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.dark,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Upload your skill certificate to unlock job applications.',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Complete',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(width: 2),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  _buildJobsHeader(context),
                ],
              ),
            ),
            BlocBuilder<JobsCubit, LoadState<List<Job>>>(
              builder: (context, state) {
                if (state is Idle<List<Job>> || state is Loading<List<Job>>) {
                  return const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: SmartSkeleton.list(
                        itemCount: 4,
                        hasLeading: false,
                        titleWords: 2,
                        subtitleWords: 2,
                        hasMeta: true,
                        hasTags: true,
                        tagCount: 1,
                      ),
                    ),
                  );
                }

                if (state is Failed<List<Job>>) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 32,
                      ),
                      child: Center(
                        child: Column(
                          children: [
                            const Text(
                              'Unable to load jobs',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: AppColors.dark,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () => context.read<JobsCubit>().load(),
                              child: const Text(
                                'Retry',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                final allJobs = (state as Loaded<List<Job>>).data;
                final query = _searchQuery.trim().toLowerCase();

                final jobs = allJobs.where((j) {
                  final matchesTrade =
                      _selectedTrade == null ||
                      _matchesTrade(j, _selectedTrade!);
                  final matchesSearch =
                      query.isEmpty ||
                      j.title.toLowerCase().contains(query) ||
                      j.company.toLowerCase().contains(query) ||
                      j.location.toLowerCase().contains(query) ||
                      j.skills.any((s) => s.toLowerCase().contains(query));
                  return matchesTrade && matchesSearch;
                }).toList();

                if (jobs.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 36,
                      ),
                      child: Center(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.work_off_outlined,
                              size: 48,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _selectedTrade == null && query.isEmpty
                                  ? 'No job postings yet'
                                  : 'No matching jobs found',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF344054),
                              ),
                            ),
                            if (_selectedTrade != null || query.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    _selectedTrade = null;
                                    _searchQuery = '';
                                    _searchController.clear();
                                  });
                                },
                                child: const Text(
                                  'Clear filters',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return SliverList.builder(
                  addAutomaticKeepAlives: false,
                  itemCount: jobs.length,
                  itemBuilder: (context, index) {
                    final j = jobs[index];
                    return HomeJobCard(
                      job: j,
                      onTap: () => _showJobDetails(context, j),
                      onSaveToggle: () {
                        if (j.saved) {
                          context.read<JobsCubit>().unsave(j.id);
                        } else {
                          context.read<JobsCubit>().save(j.id);
                        }
                      },
                    );
                  },
                );
              },
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: AppColors.background,
        appBar: HomeAppBar(navIndex: _navIndex),
        body: IndexedStack(
          index: _navIndex,
          children: [
            _mountedTabs.contains(0)
                ? TickerMode(
                    enabled: _navIndex == 0,
                    child: const FeedScreen(isCompany: false),
                  )
                : const SizedBox.shrink(),
            _mountedTabs.contains(1)
                ? TickerMode(
                    enabled: _navIndex == 1,
                    child: _buildJobsTab(context),
                  )
                : const SizedBox.shrink(),
            _mountedTabs.contains(2)
                ? TickerMode(
                    enabled: _navIndex == 2,
                    child: MyJobsScreen(onExploreJobs: () => _selectNavTab(1)),
                  )
                : const SizedBox.shrink(),
            _mountedTabs.contains(3)
                ? TickerMode(
                    enabled: _navIndex == 3,
                    child: MessagesScreen(onExploreJobs: () => _selectNavTab(1)),
                  )
                : const SizedBox.shrink(),
            _mountedTabs.contains(4)
                ? TickerMode(
                    enabled: _navIndex == 4,
                    child: const WorkerProfileScreen(),
                  )
                : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: AppColors.card,
            indicatorColor: AppColors.peachBackground,
            indicatorShape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            iconTheme: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return const IconThemeData(color: AppColors.primary, size: 23);
              }
              return const IconThemeData(
                color: AppColors.textSecondary,
                size: 23,
              );
            }),
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return const TextStyle(
                  color: AppColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                );
              }
              return const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              );
            }),
          ),
          child: Container(
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.border, width: 1),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _navIndex,
              onDestinationSelected: _selectNavTab,
              height: 64,
              destinations: const [
                NavigationDestination(
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedHome01,
                    color: AppColors.textSecondary,
                    size: 23.0,
                    strokeWidth: 1.8,
                  ),
                  selectedIcon: HugeIcon(
                    icon: HugeIcons.strokeRoundedHome02,
                    color: AppColors.primary,
                    size: 23.0,
                    strokeWidth: 2.5,
                  ),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedBriefcase01,
                    color: AppColors.textSecondary,
                    size: 23.0,
                    strokeWidth: 1.8,
                  ),
                  selectedIcon: HugeIcon(
                    icon: HugeIcons.strokeRoundedBriefcase02,
                    color: AppColors.primary,
                    size: 23.0,
                    strokeWidth: 2.5,
                  ),
                  label: 'Jobs',
                ),
                NavigationDestination(
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedBookmark02,
                    color: AppColors.textSecondary,
                    size: 23.0,
                    strokeWidth: 1.8,
                  ),
                  selectedIcon: HugeIcon(
                    icon: HugeIcons.strokeRoundedBookMarked,
                    color: AppColors.primary,
                    size: 23.0,
                    strokeWidth: 2.5,
                  ),
                  label: 'Saved',
                ),
                NavigationDestination(
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedBubbleChat,
                    color: AppColors.textSecondary,
                    size: 23.0,
                    strokeWidth: 1.8,
                  ),
                  selectedIcon: HugeIcon(
                    icon: HugeIcons.strokeRoundedChatting01,
                    color: AppColors.primary,
                    size: 23.0,
                    strokeWidth: 2.5,
                  ),
                  label: 'Messages',
                ),
                NavigationDestination(
                  icon: HugeIcon(
                    icon: HugeIcons.strokeRoundedUser,
                    color: AppColors.textSecondary,
                    size: 23.0,
                    strokeWidth: 1.8,
                  ),
                  selectedIcon: HugeIcon(
                    icon: HugeIcons.strokeRoundedUserAccount,
                    color: AppColors.primary,
                    size: 23.0,
                    strokeWidth: 2.5,
                  ),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      );
  }
}
