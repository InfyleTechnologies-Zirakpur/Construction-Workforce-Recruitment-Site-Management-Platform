import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_colors.dart';
import 'work_post_details_sheet.dart';

class WorkPostCard extends StatelessWidget {
  final Map<String, dynamic> post;
  final bool isSaved;
  final VoidCallback? onSaveToggle;
  final ValueChanged<Map<String, dynamic>>? onApplied;
  final VoidCallback? onTap;
  final bool isCompany;

  const WorkPostCard({
    super.key,
    required this.post,
    this.isSaved = false,
    this.onSaveToggle,
    this.onApplied,
    this.onTap,
    this.isCompany = true,
  });

  String _formatBudget(dynamic amount) {
    if (amount == null) return '₹0';
    final n = num.tryParse(amount.toString()) ?? 0;
    if (n >= 10000000) {
      final cr = n / 10000000;
      return '₹${cr.toStringAsFixed(cr.truncateToDouble() == cr ? 0 : 2)} Cr';
    } else if (n >= 100000) {
      final l = n / 100000;
      return '₹${l.toStringAsFixed(l.truncateToDouble() == l ? 0 : 1)} Lakh';
    } else if (n >= 1000) {
      final k = n / 1000;
      return '₹${k.toStringAsFixed(k.truncateToDouble() == k ? 0 : 0)}k';
    }
    return '₹$n';
  }

  String _formatDate(dynamic dateStr) {
    if (dateStr == null) return '';
    final d = DateTime.tryParse(dateStr.toString());
    if (d == null) return dateStr.toString();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  void _sharePost(BuildContext context) {
    final title = post['title']?.toString() ?? 'Work Package';
    final company = (post['company'] is Map)
        ? post['company']['name'] ?? 'Company'
        : 'Company';
    final site = post['site'];
    final siteStr = site is Map
        ? '${site['name'] ?? ''}, ${site['city'] ?? ''}'
        : '';
    final budgetMin = post['budgetMin'];
    final budgetMax = post['budgetMax'];
    final budgetStr = (budgetMin != null && budgetMax != null)
        ? '${_formatBudget(budgetMin)} - ${_formatBudget(budgetMax)}'
        : '';

    final text =
        '🏗️ Work Package: $title\n'
        '🏢 Company: $company\n'
        '📍 Site: $siteStr\n'
        '💰 Budget: $budgetStr\n'
        '📅 Deadline: ${_formatDate(post['applicationDeadline'])}\n\n'
        'Apply now via FlowHire!';

    Share.share(text, subject: 'Work Post: $title');
  }

  @override
  Widget build(BuildContext context) {
    final title = post['title']?.toString() ?? 'Civil Work Package';
    final description = post['description']?.toString() ?? '';
    final company = post['company'] is Map
        ? post['company'] as Map<String, dynamic>
        : <String, dynamic>{};
    final companyName = company['name']?.toString() ?? 'Infyle Infra Tech';
    final companyLogo = company['logoUrl']?.toString();
    final isVerified = company['verified'] == true;

    final site = post['site'] is Map
        ? post['site'] as Map<String, dynamic>
        : <String, dynamic>{};
    final siteName = site['name']?.toString() ?? 'Site';
    final city = site['city']?.toString() ?? '';
    final state = site['state']?.toString() ?? '';

    final budgetMin = post['budgetMin'] as num? ?? 1500000;
    final budgetMax = post['budgetMax'] as num? ?? 2200000;
    final durationDays = post['durationDays'] ?? 90;
    final deadline = _formatDate(post['applicationDeadline']);
    final roles = (post['roles'] as List?)?.cast<dynamic>() ?? [];
    final docs = (post['requiredDocuments'] as List?)?.cast<dynamic>() ?? [];
    final hasApplied = post['hasApplied'] == true;
    final applicationCount = post['applicationCount'] as num? ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap:
              onTap ??
              () {
                WorkPostDetailsSheet.show(
                  context,
                  workPost: post,
                  isSaved: isSaved,
                  onSaveToggle: onSaveToggle,
                  onApplied: onApplied,
                );
              },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Tag + Company & Post Header
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        width: 36,
                        height: 36,
                        color: const Color(0xFFF1F5F9),
                        child: (companyLogo != null && companyLogo.isNotEmpty)
                            ? Image.network(
                                companyLogo,
                                width: 36,
                                height: 36,
                                fit: BoxFit.cover,
                                headers: const {
                                  'User-Agent':
                                      'Mozilla/5.0 (Windows NT 10.0; Win64; x64)',
                                },
                                errorBuilder: (context, error, stackTrace) =>
                                    const Center(
                                      child: Icon(
                                        Icons.business_rounded,
                                        color: AppColors.companyPrimary,
                                        size: 20,
                                      ),
                                    ),
                              )
                            : const Center(
                                child: Icon(
                                  Icons.business_rounded,
                                  color: AppColors.companyPrimary,
                                  size: 20,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  companyName,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.dark,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isVerified) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.verified,
                                  size: 14,
                                  color: Color(0xFF0284C7),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 1),
                          Text(
                            '$siteName • $city${city.isNotEmpty && state.isNotEmpty ? ', ' : ''}$state',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    // Days duration pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        '$durationDays Days',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Title
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                    letterSpacing: -0.2,
                  ),
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF475569),
                      height: 1.35,
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // Budget & Roles Row
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.payments_rounded,
                        color: AppColors.companyPrimary,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${_formatBudget(budgetMin)} – ${_formatBudget(budgetMax)}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.dark,
                        ),
                      ),
                      const Spacer(),
                      if (deadline.isNotEmpty) ...[
                        const Icon(
                          Icons.timer_outlined,
                          size: 14,
                          color: Color(0xFFDC2626),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Deadline: $deadline',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Roles required chips
                if (roles.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: roles.map((r) {
                      if (r is! Map) return const SizedBox.shrink();
                      final trade = r['trade']?.toString() ?? 'Worker';
                      final count = r['workersRequired']?.toString() ?? '0';
                      final wage = r['wagePerDay']?.toString() ?? '0';
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          '$trade: $count (₹$wage/d)',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF334155),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 8),

                // Required docs chips
                if (docs.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: docs.map((d) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.task_alt,
                            size: 12,
                            color: AppColors.companyPrimary,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            d.toString(),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                      );
                    }).toList(),
                  ),
                const Divider(height: 20, color: AppColors.border),

                // Footer Action Row
                Row(
                  children: [
                    // Applications count
                    Row(
                      children: [
                        const Icon(
                          Icons.assignment_ind_outlined,
                          size: 15,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$applicationCount proposals',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),

                    // Share button
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _sharePost(context),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.share_outlined,
                          size: 19,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),

                    // Save toggle button
                    if (onSaveToggle != null) ...[
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: onSaveToggle,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            isSaved
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            size: 20,
                            color: isSaved
                                ? AppColors.companyPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],

                    // Apply / Applied Status CTA
                    if (hasApplied)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFA7F3D0)),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFF027A48),
                              size: 14,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Applied',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF027A48),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ElevatedButton(
                        onPressed: () {
                          WorkPostDetailsSheet.show(
                            context,
                            workPost: post,
                            isSaved: isSaved,
                            onSaveToggle: onSaveToggle,
                            onApplied: onApplied,
                            startApplying: true,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.companyPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Apply',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(Icons.arrow_forward_rounded, size: 14),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
