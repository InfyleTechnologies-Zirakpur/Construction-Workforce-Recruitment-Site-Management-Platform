import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../constants/app_colors.dart';
import '../../../screens/company/widgets/company_home_skeleton.dart';
import 'smart_skeleton.dart';

const ShimmerEffect _portalShimmer = ShimmerEffect(
  baseColor: Color(0xFFE2E8F0),
  highlightColor: Color(0xFFF8FAFC),
);

const ShimmerEffect _amberButtonShimmer = ShimmerEffect(
  baseColor: Color(0xFFF7B532),
  highlightColor: Color(0xFFFFE08A),
);

/// Inline shimmer skeleton placeholder inside buttons / compact action controls
/// (replaces CircularProgressIndicator inside buttons and icon loaders).
class CompanySkeletonButtonContent extends StatelessWidget {
  final double width;
  final double height;
  final String? label;

  const CompanySkeletonButtonContent({
    super.key,
    this.width = 96,
    this.height = 16,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      effect: _amberButtonShimmer,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Bone.circle(size: height),
          const SizedBox(width: 8),
          Bone(
            width: width,
            height: height * 0.75,
            borderRadius: BorderRadius.circular(6),
          ),
        ],
      ),
    );
  }
}

/// Compact shimmer dot/pill replacing inline 14-20px mini spinners.
class CompanyMiniSkeleton extends StatelessWidget {
  final double size;

  const CompanyMiniSkeleton({super.key, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      effect: _portalShimmer,
      child: Bone.circle(size: size),
    );
  }
}

/// Thin horizontal shimmer skeleton bar replacing LinearProgressIndicator.
class CompanyTopSkeletonBar extends StatelessWidget {
  final double height;
  final EdgeInsetsGeometry margin;

  const CompanyTopSkeletonBar({
    super.key,
    this.height = 4,
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Skeletonizer(
        enabled: true,
        effect: _portalShimmer,
        child: Bone(
          width: double.infinity,
          height: height,
          borderRadius: BorderRadius.circular(height),
        ),
      ),
    );
  }
}

/// Feed tab skeleton mimicking CompanyHomeFeedView (hero stats card + quick
/// tiles + feed posts).
class CompanyPortalFeedSkeleton extends StatelessWidget {
  const CompanyPortalFeedSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      effect: _portalShimmer,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Bone(
            width: double.infinity,
            height: 112,
            borderRadius: BorderRadius.circular(18),
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(
              3,
              (i) => Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: i < 2 ? 10 : 0),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: const [
                      Bone.circle(size: 32),
                      SizedBox(height: 8),
                      Bone.text(width: 56, fontSize: 12),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const FeedPostCardSkeleton(showMedia: true),
          const FeedPostCardSkeleton(showMedia: false),
        ],
      ),
    );
  }
}

/// Comments bottom sheet skeleton.
class CompanyCommentsSkeleton extends StatelessWidget {
  const CompanyCommentsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const SmartSkeleton.list(
      itemCount: 4,
      hasLeading: true,
      leadingIsCircle: true,
      leadingSize: 34,
      titleWords: 2,
      subtitleWords: 4,
      hasMeta: false,
      hasTags: false,
      showCardChrome: false,
      padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
    );
  }
}

/// Chat conversation list skeleton.
class CompanyChatsListSkeleton extends StatelessWidget {
  const CompanyChatsListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const SmartSkeleton.list(
      itemCount: 5,
      hasLeading: true,
      leadingIsCircle: true,
      leadingSize: 44,
      titleWords: 2,
      subtitleWords: 4,
      hasMeta: false,
      hasTags: false,
    );
  }
}

/// Alternating left/right message bubble skeleton for chat detail & applicant chat.
class CompanyChatBubblesSkeleton extends StatelessWidget {
  final int count;

  const CompanyChatBubblesSkeleton({super.key, this.count = 6});

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      effect: _portalShimmer,
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: count,
        itemBuilder: (_, i) {
          final isMine = i.isOdd;
          return Align(
            alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment:
                    isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Bone.text(width: isMine ? 140 : 180, fontSize: 13),
                  const SizedBox(height: 6),
                  Bone.text(width: isMine ? 90 : 120, fontSize: 11),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Hiring tab skeleton (summary row + segmented bar + job/applicant cards).
class CompanyHiringSkeleton extends StatelessWidget {
  const CompanyHiringSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      effect: _portalShimmer,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const SmartSkeleton.row(itemCount: 3),
          const SizedBox(height: 14),
          Bone(
            width: double.infinity,
            height: 40,
            borderRadius: BorderRadius.circular(12),
          ),
          const SizedBox(height: 14),
          const SmartSkeleton.list(
            itemCount: 4,
            hasLeading: true,
            leadingSize: 42,
            titleWords: 3,
            subtitleWords: 2,
            tagCount: 3,
          ),
        ],
      ),
    );
  }
}

/// Projects & Sites skeleton (KPI banner + project cards + site carousel).
class CompanyProjectsSkeleton extends StatelessWidget {
  const CompanyProjectsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      effect: _portalShimmer,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(14),
        children: [
          const SmartSkeleton.row(itemCount: 3),
          const SizedBox(height: 14),
          Bone(
            width: double.infinity,
            height: 44,
            borderRadius: BorderRadius.circular(12),
          ),
          const SizedBox(height: 14),
          const SmartSkeleton.list(
            itemCount: 3,
            hasLeading: true,
            leadingSize: 46,
            titleWords: 3,
            subtitleWords: 3,
            hasMeta: true,
            tagCount: 2,
          ),
        ],
      ),
    );
  }
}

/// Compact picker/sheet list skeleton.
class CompanyPickerListSkeleton extends StatelessWidget {
  final int itemCount;

  const CompanyPickerListSkeleton({super.key, this.itemCount = 5});

  @override
  Widget build(BuildContext context) {
    return SmartSkeleton.list(
      itemCount: itemCount,
      hasLeading: true,
      leadingIsCircle: true,
      leadingSize: 38,
      titleWords: 2,
      subtitleWords: 2,
      hasMeta: false,
      hasTags: false,
      padding: const EdgeInsets.symmetric(vertical: 8),
    );
  }
}
