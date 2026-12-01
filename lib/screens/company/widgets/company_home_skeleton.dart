import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/constants/app_colors.dart';

const ShimmerEffect _companySkeletonEffect = ShimmerEffect(
  baseColor: Color(0xFFE2E8F0),
  highlightColor: Color(0xFFF8FAFC),
);

/// Mimics [WorkPostCard] structure: header (logo, company, site, duration),
/// title + description, budget/deadline bar, trade role chips, and footer CTA.
class WorkPostCardSkeleton extends StatelessWidget {
  const WorkPostCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Logo + Company & Site + Duration badge
          Row(
            children: [
              const Bone.circle(size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Bone.text(width: 150, fontSize: 13),
                    SizedBox(height: 5),
                    Bone.text(width: 120, fontSize: 11),
                  ],
                ),
              ),
              Bone(
                width: 66,
                height: 24,
                borderRadius: BorderRadius.circular(8),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Title + Description
          const Bone.text(width: 230, fontSize: 15.5),
          const SizedBox(height: 8),
          const Bone.multiText(lines: 2, fontSize: 13),
          const SizedBox(height: 12),

          // Budget & Deadline Highlight Box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Bone.icon(size: 18),
                SizedBox(width: 6),
                Bone.text(width: 115, fontSize: 14),
                Spacer(),
                Bone.text(width: 95, fontSize: 11.5),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Roles Chips Row
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Bone(width: 112, height: 24, borderRadius: BorderRadius.circular(6)),
              Bone(width: 104, height: 24, borderRadius: BorderRadius.circular(6)),
              Bone(width: 86, height: 24, borderRadius: BorderRadius.circular(6)),
            ],
          ),
          const SizedBox(height: 10),

          // Required Docs Mini Row
          const Row(
            children: [
              Bone.text(width: 48, fontSize: 11),
              SizedBox(width: 12),
              Bone.text(width: 44, fontSize: 11),
              SizedBox(width: 12),
              Bone.text(width: 72, fontSize: 11),
            ],
          ),
          const Divider(height: 20, color: AppColors.border),

          // Footer Action Row (Proposals + Share + Save + Apply CTA)
          Row(
            children: [
              const Bone.text(width: 82, fontSize: 12),
              const Spacer(),
              const Bone.circle(size: 24),
              const SizedBox(width: 10),
              const Bone.circle(size: 24),
              const SizedBox(width: 10),
              Bone(
                width: 80,
                height: 32,
                borderRadius: BorderRadius.circular(8),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Mimics [FeedPostCard] structure: author row, post body, media/card preview,
/// and HugeIcons action bar (Like, Comment, Share).
class FeedPostCardSkeleton extends StatelessWidget {
  final bool showMedia;

  const FeedPostCardSkeleton({super.key, this.showMedia = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Author header
          Row(
            children: [
              const Bone.circle(size: 42),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Bone.text(width: 145, fontSize: 14.5),
                    SizedBox(height: 5),
                    Bone.text(width: 110, fontSize: 12),
                  ],
                ),
              ),
              const Bone.icon(size: 20),
            ],
          ),
          const SizedBox(height: 12),

          // Post content
          const Bone.multiText(lines: 3, fontSize: 14),
          if (showMedia) ...[
            const SizedBox(height: 12),
            Bone(
              width: double.infinity,
              height: 150,
              borderRadius: BorderRadius.circular(12),
            ),
          ],
          const Divider(height: 24, color: AppColors.border),

          // Action Row (Heart, Chat, Share icons + counts)
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Row(
                children: [
                  Bone.circle(size: 20),
                  SizedBox(width: 6),
                  Bone.text(width: 24, fontSize: 13),
                ],
              ),
              Row(
                children: [
                  Bone.circle(size: 20),
                  SizedBox(width: 6),
                  Bone.text(width: 24, fontSize: 13),
                ],
              ),
              Row(
                children: [
                  Bone.circle(size: 20),
                  SizedBox(width: 6),
                  Bone.text(width: 24, fontSize: 13),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Mimics [FeedScreen] in company mode: gradient header layout with [CompanyAppBar],
/// horizontal filter chips, Work Packages section with [WorkPostCardSkeleton],
/// and Community Updates with [FeedPostCardSkeleton].
class CompanyFeedSkeleton extends StatelessWidget {
  final bool includeGradientHeader;

  const CompanyFeedSkeleton({
    super.key,
    this.includeGradientHeader = true,
  });

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final headerExtent = topInset + 60;
    final gradientHeight = headerExtent + 110;

    return Skeletonizer(
      enabled: true,
      effect: _companySkeletonEffect,
      child: Stack(
        children: [
          if (includeGradientHeader)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: gradientHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.companyPrimary,
                      Color.lerp(AppColors.companyPrimary, Colors.white, 0.15)!,
                      Colors.white,
                    ],
                    stops: [0.0, headerExtent / gradientHeight, 1.0],
                  ),
                ),
              ),
            ),
          Column(
            children: [
              if (includeGradientHeader)
                Container(
                  height: headerExtent,
                  padding: EdgeInsets.only(top: topInset, left: 16, right: 16),
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Bone(
                            width: 105,
                            height: 22,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          const SizedBox(height: 5),
                          Bone(
                            width: 145,
                            height: 12,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ],
                      ),
                      const Spacer(),
                      const Bone.circle(size: 26),
                      const SizedBox(width: 12),
                      const Bone.circle(size: 38),
                    ],
                  ),
                ),
              Expanded(
                child: ListView(
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  children: [
                    // Filter Chips Row (All Updates, Work Packages, Community, My Posts)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const NeverScrollableScrollPhysics(),
                      child: Row(
                        children: [
                          Bone(width: 100, height: 34, borderRadius: BorderRadius.circular(10)),
                          const SizedBox(width: 8),
                          Bone(width: 138, height: 34, borderRadius: BorderRadius.circular(10)),
                          const SizedBox(width: 8),
                          Bone(width: 96, height: 34, borderRadius: BorderRadius.circular(10)),
                          const SizedBox(width: 8),
                          Bone(width: 84, height: 34, borderRadius: BorderRadius.circular(10)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Section Header: Available Work Packages + count badge
                    Row(
                      children: [
                        const Bone.icon(size: 18),
                        const SizedBox(width: 6),
                        const Bone.text(width: 165, fontSize: 15),
                        const Spacer(),
                        Bone(
                          width: 56,
                          height: 22,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // WorkPostCard Skeletons
                    const WorkPostCardSkeleton(),
                    const WorkPostCardSkeleton(),

                    // Section Header: Community Updates
                    const SizedBox(height: 6),
                    const Row(
                      children: [
                        Bone.icon(size: 18),
                        SizedBox(width: 6),
                        Bone.text(width: 140, fontSize: 15),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // FeedPostCard Skeleton
                    const FeedPostCardSkeleton(showMedia: true),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Mimics the 5-tab company [BottomNavigationBar] (Home, Work, Hiring, Manager, Chat).
class CompanyBottomNavSkeleton extends StatelessWidget {
  const CompanyBottomNavSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFF1F5F9), width: 1.0),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Skeletonizer(
          enabled: true,
          effect: _companySkeletonEffect,
          child: SizedBox(
            height: 58,
            child: Row(
              children: List.generate(
                5,
                (index) => Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Bone(
                        width: 22,
                        height: 22,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      const SizedBox(height: 5),
                      Bone(
                        width: index == 3 ? 44 : 36,
                        height: 10,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tab-aware loading skeleton for [CompanyHomeScreen] so each tab mimics its
/// major UI layout while data initializes.
class CompanyTabLoadingSkeleton extends StatelessWidget {
  final int tabIndex;

  const CompanyTabLoadingSkeleton({
    super.key,
    required this.tabIndex,
  });

  @override
  Widget build(BuildContext context) {
    if (tabIndex == 0) {
      return const CompanyFeedSkeleton(includeGradientHeader: true);
    }

    return Skeletonizer(
      enabled: true,
      effect: _companySkeletonEffect,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: switch (tabIndex) {
          // Tab 1: Work (Search + Quick Filter Chips + WorkPostCards)
          1 => [
            Bone(width: double.infinity, height: 46, borderRadius: BorderRadius.circular(12)),
            const SizedBox(height: 12),
            Row(
              children: [
                Bone(width: 110, height: 32, borderRadius: BorderRadius.circular(10)),
                const SizedBox(width: 8),
                Bone(width: 96, height: 32, borderRadius: BorderRadius.circular(10)),
                const SizedBox(width: 8),
                Bone(width: 82, height: 32, borderRadius: BorderRadius.circular(10)),
              ],
            ),
            const SizedBox(height: 16),
            const WorkPostCardSkeleton(),
            const WorkPostCardSkeleton(),
          ],
          // Tab 3: Manager (2x2 Hero Hub Cards + Funnel Rows)
          3 => [
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Bone.text(width: 130, fontSize: 20),
                    SizedBox(height: 4),
                    Bone.text(width: 210, fontSize: 13),
                  ],
                ),
                Bone.circle(size: 26),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: Bone(height: 148, borderRadius: BorderRadius.circular(22))),
                const SizedBox(width: 12),
                Expanded(child: Bone(height: 148, borderRadius: BorderRadius.circular(22))),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Bone(height: 148, borderRadius: BorderRadius.circular(22))),
                const SizedBox(width: 12),
                Expanded(child: Bone(height: 148, borderRadius: BorderRadius.circular(22))),
              ],
            ),
            const SizedBox(height: 22),
            Bone(width: double.infinity, height: 68, borderRadius: BorderRadius.circular(14)),
            const SizedBox(height: 10),
            Bone(width: double.infinity, height: 68, borderRadius: BorderRadius.circular(14)),
          ],
          // Tab 2 (Hiring) / Tab 4 (Chat): Application or Chat Card skeletons
          _ => [
            Row(
              children: [
                Bone(width: 78, height: 32, borderRadius: BorderRadius.circular(10)),
                const SizedBox(width: 8),
                Bone(width: 88, height: 32, borderRadius: BorderRadius.circular(10)),
                const SizedBox(width: 8),
                Bone(width: 96, height: 32, borderRadius: BorderRadius.circular(10)),
              ],
            ),
            const SizedBox(height: 16),
            const FeedPostCardSkeleton(showMedia: false),
            const FeedPostCardSkeleton(showMedia: false),
            const FeedPostCardSkeleton(showMedia: false),
          ],
        },
      ),
    );
  }
}
