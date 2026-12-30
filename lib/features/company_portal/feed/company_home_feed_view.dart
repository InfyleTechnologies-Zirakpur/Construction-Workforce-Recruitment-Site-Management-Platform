import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/skeleton/company_portal_skeletons.dart';
import '../tenders/tender_controller.dart';
import 'company_feed_controller.dart';
import 'create_feed_post_sheet.dart';

class CompanyHomeFeedView extends StatelessWidget {
  final VoidCallback onSwitchToWork;
  final VoidCallback onOpenProfile;
  final VoidCallback? onSwitchToProjects;
  final VoidCallback? onSwitchToAccounts;

  const CompanyHomeFeedView({
    super.key,
    required this.onSwitchToWork,
    required this.onOpenProfile,
    this.onSwitchToProjects,
    this.onSwitchToAccounts,
  });

  String _formatTime(dynamic rawDate) {
    final time = DateTime.tryParse((rawDate ?? '').toString());
    if (time == null) return 'Just now';
    final diff = DateTime.now().difference(time.toLocal());
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${time.day}/${time.month}/${time.year}';
  }

  void _openPostMenu() {
    Get.bottomSheet(
      Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD0D5DD),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'What would you like to post?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  tileColor: Colors.white,
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.companyPrimary,
                    child: Icon(
                      Icons.dynamic_feed_rounded,
                      color: Colors.white,
                    ),
                  ),
                  title: const Text(
                    'Create Feed Post',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                  ),
                  subtitle: const Text(
                    'Share company progress updates & project milestones',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  onTap: () {
                    Get.back();
                    CreateFeedPostSheet.show();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  void _openCommentsSheet(
    BuildContext context,
    CompanyFeedController feedCtrl,
    String postId,
  ) {
    feedCtrl.loadComments(postId);
    final commentCtrl = TextEditingController();
    Get.bottomSheet(
      LayoutBuilder(
        builder: (context, constraints) {
          final maxSheetHeight = constraints.maxHeight * 0.95;

          return Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 640,
                maxHeight: maxSheetHeight,
              ),
              child: Material(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                clipBehavior: Clip.antiAlias,
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD0D5DD),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Comments',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      Flexible(
                        child: Obx(() {
                          if (feedCtrl.commentsLoading.value) {
                            return const SingleChildScrollView(
                              child: CompanyCommentsSkeleton(),
                            );
                          }
                          if (feedCtrl.comments.isEmpty) {
                            return const SingleChildScrollView(
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              padding: EdgeInsets.symmetric(
                                vertical: 48,
                                horizontal: 18,
                              ),
                              child: Center(
                                child: Text(
                                  'No comments yet. Be the first to comment!',
                                  style: TextStyle(color: AppColors.textMuted),
                                ),
                              ),
                            );
                          }
                          return ListView.separated(
                            shrinkWrap: true,
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.all(16),
                            itemCount: feedCtrl.comments.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (_, i) {
                              final c = feedCtrl.comments[i];
                              final author = c['author'] is Map
                                  ? c['author'] as Map
                                  : {};
                              final name = (author['fullName'] ??
                                      author['name'] ??
                                      'User')
                                  .toString();
                              final body =
                                  (c['text'] ?? c['comment'] ?? '').toString();
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor:
                                        AppColors.companyTagBackground,
                                    child: Text(
                                      name.isNotEmpty
                                          ? name[0].toUpperCase()
                                          : 'U',
                                      style: const TextStyle(
                                        color: AppColors.companyPrimaryDark,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppColors.background,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            body,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        }),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: commentCtrl,
                                decoration: const InputDecoration(
                                  hintText: 'Write a comment...',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              style: IconButton.styleFrom(
                                backgroundColor: AppColors.companyPrimary,
                              ),
                              icon: const Icon(
                                Icons.send_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                              onPressed: () {
                                final text = commentCtrl.text.trim();
                                if (text.isEmpty) return;
                                commentCtrl.clear();
                                feedCtrl.addComment(postId, text);
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
      isScrollControlled: true,
      ignoreSafeArea: false,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final feedCtrl = Get.find<CompanyFeedController>();
    final tenderCtrl = Get.find<TenderController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'home_post_fab',
        backgroundColor: AppColors.companyPrimary,
        foregroundColor: Colors.white,
        onPressed: _openPostMenu,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Post',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      body: Obx(() {
        final filter = feedCtrl.selectedFilter.value;
        final allFeedPosts = feedCtrl.posts;
        final myPosts = allFeedPosts.where(feedCtrl.isMyPost).toList();
        final isLoading = feedCtrl.loading.value && allFeedPosts.isEmpty;

        return RefreshIndicator(
          color: AppColors.companyPrimary,
          onRefresh: () =>
              Future.wait([feedCtrl.loadPosts(), tenderCtrl.loadAll()]),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Row(
                    children: [
                      _filterChip(
                        feedCtrl,
                        'All Posts (${allFeedPosts.length})',
                        0,
                      ),
                      const SizedBox(width: 8),
                      _filterChip(
                        feedCtrl,
                        'My Posts (${myPosts.length})',
                        1,
                      ),
                    ],
                  ),
                ),
              ),
              if (isLoading)
                const SliverFillRemaining(
                  child: CompanyPortalFeedSkeleton(),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate(
                      _buildFeedBody(
                        context,
                        feedCtrl,
                        filter,
                        allFeedPosts,
                        myPosts,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  List<Widget> _buildFeedBody(
    BuildContext context,
    CompanyFeedController feedCtrl,
    int filter,
    List<Map<String, dynamic>> allFeedPosts,
    List<Map<String, dynamic>> myPosts,
  ) {
    final visible = filter == 1 ? myPosts : allFeedPosts;
    if (visible.isEmpty) {
      return [
        _emptyCard(
          filter == 1 ? 'No Posts Yet' : 'Feed is Empty',
          filter == 1
              ? 'Posts you publish will appear here with edit & delete options.'
              : 'Tap + Post below to share a company update or post a work package.',
        ),
      ];
    }

    return [
      for (final p in visible) _buildCommunityPostCard(context, feedCtrl, p),
    ];
  }

  Widget _buildCommunityPostCard(
    BuildContext context,
    CompanyFeedController feedCtrl,
    Map<String, dynamic> post,
  ) {
    final postId = (post['id'] ?? '').toString();
    final author = post['author'] is Map ? post['author'] as Map : {};
    final authorName = (author['fullName'] ??
            author['name'] ??
            post['authorName'] ??
            'Member')
        .toString();
    final role = (author['role'] ?? post['authorRole'] ?? 'member').toString();
    final title = (post['title'] ?? '').toString();
    final content = (post['description'] ?? post['content'] ?? '').toString();
    final location = (post['location'] ?? '').toString();
    final tags = post['tags'] is List ? (post['tags'] as List) : const [];
    final likesCount = (post['likesCount'] as num?)?.toInt() ?? 0;
    final commentsCount = (post['commentsCount'] as num?)?.toInt() ?? 0;
    final isLiked = post['isLiked'] == true;
    final mine = feedCtrl.isMyPost(post);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 19,
                backgroundColor: AppColors.companyTagBackground,
                child: Text(
                  authorName.isNotEmpty ? authorName[0].toUpperCase() : 'C',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.companyPrimaryDark,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      authorName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: AppColors.dark,
                      ),
                    ),
                    Text(
                      '${role.toUpperCase()} • ${_formatTime(post['createdAt'])}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (mine) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.companyTagBackground,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: AppColors.companyTagBorder),
                  ),
                  child: const Text(
                    'Your Post',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.companyTagText,
                    ),
                  ),
                ),
                _postMenu(context, feedCtrl, post, postId),
              ],
            ],
          ),
          if (title.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: AppColors.dark,
              ),
            ),
          ],
          if (content.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              content,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          if (location.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: tags
                  .map(
                    (t) => Chip(
                      label: Text('#$t', style: const TextStyle(fontSize: 11)),
                      backgroundColor: AppColors.background,
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
          ],
          const Divider(height: 20, color: AppColors.border),
          Row(
            children: [
              InkWell(
                onTap: () => feedCtrl.toggleLike(postId),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 18,
                        color: isLiked
                            ? AppColors.error
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$likesCount',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              InkWell(
                onTap: () => _openCommentsSheet(context, feedCtrl, postId),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$commentsCount Comments',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _postMenu(
    BuildContext context,
    CompanyFeedController feedCtrl,
    Map<String, dynamic> post,
    String postId,
  ) {
    final scale = (MediaQuery.sizeOf(context).width / 390).clamp(0.85, 1.15);
    double sp(double v) => v * scale;

    PopupMenuItem<String> item(
      String value,
      IconData icon,
      String label, [
      Color? color,
    ]) {
      return PopupMenuItem<String>(
        value: value,
        height: sp(36),
        padding: EdgeInsets.symmetric(horizontal: sp(12)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: sp(16), color: color),
            SizedBox(width: sp(8)),
            Text(label, style: TextStyle(fontSize: sp(12.5), color: color)),
          ],
        ),
      );
    }

    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      iconSize: sp(18),
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onSelected: (v) {
        if (v == 'edit') {
          CreateFeedPostSheet.show(initialPost: post);
        }
        if (v == 'delete') {
          Get.dialog(
            AlertDialog(
              insetPadding: const EdgeInsets.symmetric(horizontal: 40),
              titlePadding: EdgeInsets.fromLTRB(sp(18), sp(16), sp(18), 0),
              contentPadding:
                  EdgeInsets.fromLTRB(sp(18), sp(8), sp(18), sp(4)),
              actionsPadding: EdgeInsets.fromLTRB(sp(10), 0, sp(10), sp(8)),
              title: Text(
                'Delete Post?',
                style: TextStyle(
                  fontSize: sp(15),
                  fontWeight: FontWeight.w800,
                  color: Colors.black
                ),
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Text(
                  'This will permanently remove your feed post.',
                  style: TextStyle(fontSize: sp(12.5)),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Get.back(),
                  child: Text('Cancel', style: TextStyle(fontSize: sp(12.5))),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.error,
                  ),
                  onPressed: () {
                    Get.back();
                    feedCtrl.deletePost(postId);
                  },
                  child: Text('Delete', style: TextStyle(fontSize: sp(12.5))),
                ),
              ],
            ),
          );
        }
      },
      itemBuilder: (_) => [
        item('edit', Icons.edit_outlined, 'Edit Post'),
        item('delete', Icons.delete_outline, 'Delete Post', AppColors.error),
      ],
    );
  }

  Widget _filterChip(CompanyFeedController feedCtrl, String label, int idx) {
    final selected = feedCtrl.selectedFilter.value == idx;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => feedCtrl.selectedFilter.value = idx,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.companyTagBackground : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.companyPrimary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? AppColors.companyPrimaryDark
                  : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyCard(String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.feed_outlined,
            size: 42,
            color: AppColors.companyPrimary,
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}