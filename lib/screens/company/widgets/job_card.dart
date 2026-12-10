import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/constants/app_colors.dart';

class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.job,
    this.onManage,
    this.onEdit,
    this.onDelete,
    this.isDeleting = false,
  });

  final Map<String, dynamic> job;
  final ValueChanged<String>? onManage;
  final ValueChanged<String>? onEdit;
  final ValueChanged<String>? onDelete;
  final bool isDeleting;

  static const _dark = Color(0xFF111827);
  static const _grey = Color(0xFF6B7280);
  static const _border = Color(0xFFE5E7EB);
  static const _green = Color(0xFF16A34A);

  @override
  Widget build(BuildContext context) {
    if (isDeleting) {
      return _buildDeletingSkeleton();
    }

    final id = (job['_id'] ?? job['id'] ?? '').toString();
    final location = job['location'] as Map<String, dynamic>;
    final salary = job['salary'] is Map
        ? Map<String, dynamic>.from(job['salary'] as Map)
        : null;
    final salaryMin = (salary?['min'] as num?)?.toInt() ?? 0;
    final salaryMax = (salary?['max'] as num?)?.toInt() ?? 0;
    final hasSalary = salary != null && (salaryMin > 0 || salaryMax > 0);
    final experience = job['experience'] as Map<String, dynamic>;
    final applicants = job['applicants'] as Map<String, dynamic>;
    final status = (job['status'] ?? 'Active').toString();
    final days = (job['postedDaysAgo'] as num?)?.toInt() ?? 0;
    final postedLabel = days <= 0 ? 'Just now' : '${days}d ago';
    final isActive = status.toLowerCase() == 'active' ||
        status.toLowerCase() == 'published';

    return Container(
      constraints: const BoxConstraints(maxWidth: 384),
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
          // Job details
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
                        job['title'] as String,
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
                        status,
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
                // Location + posted date on one line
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
                        '${location['city']}, ${location['state']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: _grey),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      postedLabel,
                      style: const TextStyle(fontSize: 11, color: _grey),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (hasSalary) ...[
                      Text(
                        '₹$salaryMin-$salaryMax ${salary['unit'] ?? '/day'}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _green,
                        ),
                      ),
                      const Text(
                        '•',
                        style: TextStyle(color: _border, fontSize: 12),
                      ),
                    ],
                    Text(
                      job['employmentType'] as String,
                      style: const TextStyle(fontSize: 12.5, color: _grey),
                    ),
                    const Text(
                      '•',
                      style: TextStyle(color: _border, fontSize: 12),
                    ),
                    Text(
                      '${experience['min']}-${experience['max']} ${experience['unit']}',
                      style: const TextStyle(fontSize: 12.5, color: _grey),
                    ),
                  ],
                ),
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
                      '${applicants['total']} Total Applicants',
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
                    _StatBox(
                      icon: HugeIcons.strokeRoundedClock01,
                      value: applicants['applied'] as int,
                      label: 'Applied',
                      color: const Color(0xFF2563EB),
                      background: const Color(0xFFEFF6FF),
                    ),
                    const SizedBox(width: 6),
                    _StatBox(
                      icon: HugeIcons.strokeRoundedView,
                      value: applicants['shortlisted'] as int,
                      label: 'Shortlisted',
                      color: const Color(0xFFD97706),
                      background: const Color(0xFFFFFBEB),
                    ),
                    const SizedBox(width: 6),
                    _StatBox(
                      icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                      value: applicants['hired'] as int,
                      label: 'Hired',
                      color: _green,
                      background: const Color(0xFFF0FDF4),
                    ),
                    const SizedBox(width: 6),
                    _StatBox(
                      icon: HugeIcons.strokeRoundedCancelCircle,
                      value: applicants['rejected'] as int,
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // LEFT: delete
                if (onDelete != null)
                  Tooltip(
                    message: 'Delete Job',
                    child: InkWell(
                      onTap: () => onDelete?.call(id),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: const Color(0xFFFECACA),
                          ),
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox.shrink(),

                // RIGHT: manage + edit together
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.companyPrimary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: TextButton(
                        onPressed: () => onManage?.call(id),
                        style: _buttonStyle(Colors.transparent),
                        child: const Text('Manage Applicants'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    TextButton(
                      onPressed: () => onEdit?.call(id),
                      style: _buttonStyle(const Color(0xFFEA580C)),
                      child: const Text('Edit Job'),
                    ),
                  ],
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
      constraints: const BoxConstraints(maxWidth: 384),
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
            child: const Row(
              children: [
                SizedBox(
                  width: 13,
                  height: 13,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFFDC2626),
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Deleting job post & notifying applicants...',
                    style: TextStyle(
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
                      const SizedBox(width: 6),
                      Bone(
                        width: 28,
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

class _StatBox extends StatelessWidget {
  const _StatBox({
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
            // icon and value on the same line
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                HugeIcon(
                  icon: icon,
                  size: 13,
                  color: color,
                  strokeWidth: 2.0,
                ),
                const SizedBox(width: 4),
                Text(
                  '$value',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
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