import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/models/models.dart';
import 'feed_post_options_sheet.dart';

class FeedPostCard extends StatefulWidget {
  final FeedPost post;
  final String formattedTime;
  final Future<void> Function() onLikeToggle;
  final VoidCallback onCommentTap;
  final VoidCallback onShareTap;
  final VoidCallback? onEditTap;
  final VoidCallback? onDeleteTap;
  final VoidCallback? onProfileTap;
  final bool? isCompany;

  const FeedPostCard({
    super.key,
    required this.post,
    required this.formattedTime,
    required this.onLikeToggle,
    required this.onCommentTap,
    required this.onShareTap,
    this.onEditTap,
    this.onDeleteTap,
    this.onProfileTap,
    this.isCompany,
  });

  @override
  State<FeedPostCard> createState() => _FeedPostCardState();
}

class _FeedPostCardState extends State<FeedPostCard> {
  bool _isExpanded = false;
  bool _isLiking = false;
  late final TapGestureRecognizer _toggleRecognizer;

  Future<void> _handleLikeTap() async {
    if (_isLiking) return;
    setState(() => _isLiking = true);
    try {
      await widget.onLikeToggle();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update like: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLiking = false);
      }
    }
  }

  String _getInitials(String authorName, bool isCompanyFlow) {
    if (authorName.length >= 3 && authorName.contains(' ')) {
      return authorName
          .split(' ')
          .take(2)
          .map((e) => e.isNotEmpty ? e[0] : '')
          .join('')
          .toUpperCase();
    } else if (authorName.isNotEmpty) {
      return authorName
          .substring(0, authorName.length.clamp(1, 3))
          .toUpperCase();
    }
    return isCompanyFlow ? 'C' : 'U';
  }

  @override
  void initState() {
    super.initState();
    _toggleRecognizer = TapGestureRecognizer()
      ..onTap = () {
        setState(() {
          _isExpanded = !_isExpanded;
        });
      };
  }

  @override
  void dispose() {
    _toggleRecognizer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final isCompanyFlow =
        widget.isCompany == true ||
        Theme.of(context).primaryColor.toARGB32() ==
            AppColors.companyPrimary.toARGB32();
    final themePrimary = isCompanyFlow
        ? AppColors.companyPrimary
        : AppColors.primary;
    final avatarBg = isCompanyFlow
        ? AppColors.companyPrimary
        : AppColors.primary;
    final avatarTextColor = isCompanyFlow ? AppColors.dark : Colors.white;

    final hasRole =
        post.taggedTitle != null &&
        post.taggedTitle!.trim().isNotEmpty &&
        post.taggedTitle!.trim().toLowerCase() != 'site report';
    final hasLocation =
        post.location != null && post.location!.trim().isNotEmpty;

    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x06000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: widget.onProfileTap,
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    children: [
                      ClipOval(
                        child: Container(
                          width: 40,
                          height: 40,
                          color: avatarBg,
                          child:
                              (post.authorAvatarUrl != null &&
                                  post.authorAvatarUrl!.trim().isNotEmpty &&
                                  post.authorAvatarUrl != 'null' &&
                                  post.authorAvatarUrl != 'undefined')
                              ? Image.network(
                                  post.authorAvatarUrl!.trim(),
                                  width: 40,
                                  height: 40,
                                  cacheWidth: 120,
                                  cacheHeight: 120,
                                  fit: BoxFit.cover,
                                  headers: const {
                                    'User-Agent':
                                        'Mozilla/5.0 (Windows NT 10.0; Win64; x64)',
                                  },
                                  errorBuilder: (context, error, stackTrace) =>
                                      Center(
                                        child: Text(
                                          _getInitials(
                                            post.authorName,
                                            isCompanyFlow,
                                          ),
                                          style: TextStyle(
                                            color: avatarTextColor,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ),
                                )
                              : Center(
                                  child: Text(
                                    _getInitials(
                                      post.authorName,
                                      isCompanyFlow,
                                    ),
                                    style: TextStyle(
                                      color: avatarTextColor,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              post.authorName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 17,
                                color: AppColors.dark,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.formattedTime,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              InkWell(
                onTap: () => FeedPostOptionsSheet.show(
                  context,
                  post: post,
                  onEdit: widget.onEditTap,
                  onDelete: widget.onDeleteTap,
                  onShare: widget.onShareTap,
                ),
                borderRadius: BorderRadius.circular(20),
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(
                    Icons.more_vert,
                    color: Color(0xFF6B7280),
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              const textStyle = TextStyle(
                fontSize: 16.5,
                height: 1.45,
                color: AppColors.dark,
              );

              final textSpan = TextSpan(text: post.content, style: textStyle);

              final textPainter = TextPainter(
                text: textSpan,
                textDirection: Directionality.of(context),
                maxLines: 5,
              )..layout(maxWidth: constraints.maxWidth);

              final bool isLong =
                  textPainter.didExceedMaxLines ||
                  post.content.split('\n').length > 5;

              if (!isLong) {
                return Text(post.content, style: textStyle);
              }

              if (_isExpanded) {
                return Text.rich(
                  TextSpan(
                    style: textStyle,
                    children: [
                      TextSpan(text: post.content),
                      const TextSpan(text: '  '),
                      TextSpan(
                        text: 'View less',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).primaryColor,
                        ),
                        recognizer: _toggleRecognizer,
                      ),
                    ],
                  ),
                );
              }

              final endPos = textPainter
                  .getPositionForOffset(
                    Offset(constraints.maxWidth, textPainter.height),
                  )
                  .offset
                  .clamp(0, post.content.length);

              const reserveChars = 18;
              final cutIndex = (endPos - reserveChars).clamp(0, post.content.length);

              String finalSub = post.content
                  .substring(0, cutIndex)
                  .replaceAll(RegExp(r'\n+$'), '');
              if (cutIndex < post.content.length) {
                final lastSpace = finalSub.lastIndexOf(' ');
                final lastNewline = finalSub.lastIndexOf('\n');
                final boundary = lastSpace > lastNewline ? lastSpace : lastNewline;
                if (boundary != -1 && boundary > finalSub.length - 25) {
                  finalSub = finalSub.substring(0, boundary);
                }
              }
              finalSub = finalSub.trimRight();

              return Text.rich(
                TextSpan(
                  style: textStyle,
                  children: [
                    TextSpan(text: finalSub),
                    TextSpan(
                      text: ' ... View more',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).primaryColor,
                      ),
                      recognizer: _toggleRecognizer,
                    ),
                  ],
                ),
                maxLines: 5,
                overflow: TextOverflow.clip,
              );
            },
          ),
          if (hasRole || hasLocation) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasRole)
                    Text(
                      post.taggedTitle!.trim(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (hasLocation) ...[
                    if (hasRole) const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 15,
                          color: themePrimary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            post.location!.trim(),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF6B7280),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 6),
          Row(
            children: [
              // Like (Heart icon with loader until API responds 200)
              InkWell(
                onTap: _isLiking ? null : _handleLikeTap,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_isLiking)
                        const SizedBox(
                          width: 22,
                          height: 22,
                          child: Center(
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFEF4444),
                              ),
                            ),
                          ),
                        )
                      else
                        post.isLiked
                            ? const Icon(
                                Icons.favorite_rounded,
                                color: Color(0xFFEF4444),
                                size: 22.0,
                              )
                            : const HugeIcon(
                                icon: HugeIcons.strokeRoundedFavourite,
                                color: AppColors.dark,
                                size: 22.0,
                                strokeWidth: 1.8,
                              ),
                      if (post.likesCount > 0) ...[
                        const SizedBox(width: 6),
                        Text(
                          '${post.likesCount}',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: post.isLiked
                                ? const Color(0xFFEF4444)
                                : AppColors.dark,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Comment (Round Chat HugeIcon without "Comment" word)
              InkWell(
                onTap: widget.onCommentTap,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const HugeIcon(
                        icon: HugeIcons.strokeRoundedBubbleChat,
                        color: AppColors.dark,
                        size: 22.0,
                        strokeWidth: 1.8,
                      ),
                      if (post.commentsCount > 0) ...[
                        const SizedBox(width: 6),
                        Text(
                          '${post.commentsCount}',
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.dark,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Pushes Share to the right end
              const Spacer(),

              // Share (Round Share HugeIcon without "Share" word)
              InkWell(
                onTap: widget.onShareTap,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const HugeIcon(
                        icon: HugeIcons.strokeRoundedShare01,
                        color: AppColors.dark,
                        size: 22.0,
                        strokeWidth: 1.8,
                      ),
                      // if (post.sharesCount > 0) ...[
                      //   const SizedBox(width: 6),
                      //   Text(
                      //     '${post.sharesCount}',
                      //     style: const TextStyle(
                      //       fontSize: 14.5,
                      //       fontWeight: FontWeight.w600,
                      //       color: AppColors.dark,
                      //     ),
                      //   ),
                      // ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }
}
