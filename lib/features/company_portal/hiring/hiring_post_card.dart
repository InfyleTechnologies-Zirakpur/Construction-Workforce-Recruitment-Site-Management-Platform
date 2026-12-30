import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/skeleton/company_portal_skeletons.dart';

/// Unified [JobCard]-style post card shared by both Jobs and Subcontract Work
/// in [HiringView], complete with 4-bucket applicant stats and deleting skeleton.
class HiringPostCard extends StatelessWidget {
  const HiringPostCard({
    super.key,
    required this.title,
    required this.isActive,
    required this.statusLabel,
    required this.location,
    required this.postedAt,
    required this.applications,
    required this.editLabel,
    this.subtitle = '',
    this.highlightText = '',
    this.metaItems = const [],
    this.description = '',
    this.chips = const [],
    this.deleteTooltip = 'Delete',
    this.deletingMessage = 'Deleting post & notifying applicants...',
    this.detailsLabel = 'Details',
    this.onViewDetails,
    this.onManage,
    this.onEdit,
    this.onDelete,
    this.isDeleting = false,
  });

  final String title;
  final bool isActive;
  final String statusLabel;
  final String location;
  final String postedAt;
  final String subtitle;
  final String highlightText;
  final List<String> metaItems;
  final String description;
  final List<String> chips;
  final List<Map<String, dynamic>> applications;
  final String editLabel;
  final String detailsLabel;
  final String deleteTooltip;
  final String deletingMessage;
  final VoidCallback? onViewDetails;
  final VoidCallback? onManage;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isDeleting;

  static const _dark = Color(0xFF111827);
  static const _grey = Color(0xFF6B7280);
  static const _border = Color(0xFFE5E7EB);
  static const _green = Color(0xFF16A34A);

  static String bucketOf(Map<String, dynamic> app) {
    switch ((app['status'] ?? 'applied').toString().toLowerCase()) {
      case 'shortlisted':
        return 'shortlisted';
      case 'hired':
      case 'accepted':
        return 'hired';
      case 'rejected':
        return 'rejected';
      default:
        return 'applied';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isDeleting) {
      return _buildDeletingSkeleton();
    }

    var appliedCount = 0;
    var shortlistedCount = 0;
    var hiredCount = 0;
    var rejectedCount = 0;
    for (final a in applications) {
      switch (bucketOf(a)) {
        case 'shortlisted':
          shortlistedCount++;
          break;
        case 'hired':
          hiredCount++;
          break;
        case 'rejected':
          rejectedCount++;
          break;
        default:
          appliedCount++;
          break;
      }
    }

    final cleanMeta = metaItems
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final hasHighlight = highlightText.trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: _dark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isActive
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: isActive ? const Color(0xFF15803D) : _grey,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    const HugeIcon(
                      icon: HugeIcons.strokeRoundedLocation01,
                      size: 14,
                      color: _grey,
                      strokeWidth: 1.8,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        location.trim().isNotEmpty
                            ? location
                            : (subtitle.trim().isNotEmpty
                                  ? subtitle
                                  : 'Location not specified'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: _grey),
                      ),
                    ),
                    if (postedAt.trim().isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text(
                        postedAt,
                        style: const TextStyle(fontSize: 11, color: _grey),
                      ),
                    ],
                  ],
                ),
                if (subtitle.trim().isNotEmpty &&
                    location.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: _grey,
                    ),
                  ),
                ],
                if (hasHighlight || cleanMeta.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 6,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (hasHighlight)
                        Text(
                          highlightText,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _green,
                          ),
                        ),
                      for (var i = 0; i < cleanMeta.length; i++) ...[
                        if (hasHighlight || i > 0)
                          const Text(
                            '•',
                            style: TextStyle(color: _border, fontSize: 12),
                          ),
                        Text(
                          cleanMeta[i],
                          style: const TextStyle(fontSize: 12.5, color: _grey),
                        ),
                      ],
                    ],
                  ),
                ],
                if (description.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    description.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
                if (chips.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: chips
                        .map(
                          (e) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.companyTagBackground,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.companyBorder,
                              ),
                            ),
                            child: Text(
                              e,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.companyPrimaryDark,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),

          // Applicant stats
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            decoration: const BoxDecoration(
              color: Color(0xFFF9FAFB),
              border: Border(top: BorderSide(color: Color(0xFFF3F4F6))),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const HugeIcon(
                      icon: HugeIcons.strokeRoundedUserMultiple,
                      size: 16,
                      color: _dark,
                      strokeWidth: 1.8,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${applications.length} Total Applicants',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _dark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _HiringStatBox(
                      icon: HugeIcons.strokeRoundedClock01,
                      value: appliedCount,
                      label: 'Applied',
                      color: const Color(0xFF2563EB),
                      background: const Color(0xFFEFF6FF),
                    ),
                    const SizedBox(width: 6),
                    _HiringStatBox(
                      icon: HugeIcons.strokeRoundedView,
                      value: shortlistedCount,
                      label: 'Shortlisted',
                      color: const Color(0xFFD97706),
                      background: const Color(0xFFFFFBEB),
                    ),
                    const SizedBox(width: 6),
                    _HiringStatBox(
                      icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                      value: hiredCount,
                      label: 'Hired',
                      color: _green,
                      background: const Color(0xFFF0FDF4),
                    ),
                    const SizedBox(width: 6),
                    _HiringStatBox(
                      icon: HugeIcons.strokeRoundedCancelCircle,
                      value: rejectedCount,
                      label: 'Rejected',
                      color: const Color(0xFFDC2626),
                      background: const Color(0xFFFEF2F2),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Actions
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (onDelete != null) ...[
                  Tooltip(
                    message: deleteTooltip,
                    child: InkWell(
                      onTap: onDelete,
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (onViewDetails != null)
                        OutlinedButton.icon(
                          onPressed: onViewDetails,
                          icon: const Icon(
                            Icons.description_outlined,
                            size: 13,
                          ),
                          label: Text(
                            detailsLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _dark,
                            side: const BorderSide(color: _border),
                            minimumSize: const Size(0, 28),
                            padding: const EdgeInsets.symmetric(horizontal: 9),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            textStyle: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.companyPrimary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: TextButton(
                          onPressed: onManage,
                          style: _buttonStyle(Colors.transparent),
                          child: const Text(
                            'Manage Applicants',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: onEdit,
                        style: _buttonStyle(const Color(0xFFEA580C)),
                        child: Text(
                          editLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  ButtonStyle _buttonStyle(Color background) {
    return TextButton.styleFrom(
      backgroundColor: background,
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 28),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    );
  }

  Widget _buildDeletingSkeleton() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBFB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFECACA)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            color: const Color(0xFFFEE2E2),
            child: Row(
              children: [
                const CompanyMiniSkeleton(size: 14),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    deletingMessage,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Skeletonizer(
            enabled: true,
            effect: const ShimmerEffect(
              baseColor: Color(0xFFFEE2E2),
              highlightColor: Color(0xFFFFF5F5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Bone.text(width: 160, fontSize: 15),
                          Spacer(),
                          Bone(
                            width: 54,
                            height: 20,
                            borderRadius: BorderRadius.all(Radius.circular(5)),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Row(
                        children: [
                          Bone.text(width: 140, fontSize: 12.5),
                          Spacer(),
                          Bone.text(width: 48, fontSize: 11),
                        ],
                      ),
                      SizedBox(height: 8),
                      Bone.text(width: 185, fontSize: 12),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  color: const Color(0xFFFEF2F2),
                  child: Row(
                    children: List.generate(
                      4,
                      (index) => Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(left: index == 0 ? 0 : 6),
                          child: Bone(
                            height: 40,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Bone(
                        width: 116,
                        height: 28,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      const SizedBox(width: 6),
                      Bone(
                        width: 64,
                        height: 28,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HiringStatBox extends StatelessWidget {
  const _HiringStatBox({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.background,
  });

  final List<List<dynamic>> icon;
  final int value;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                HugeIcon(icon: icon, size: 13, color: color, strokeWidth: 2.0),
                const SizedBox(width: 4),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$value',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: Color(0xFF4B5563),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
