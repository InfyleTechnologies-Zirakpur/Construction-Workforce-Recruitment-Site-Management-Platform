import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_colors.dart';
import 'subcontractor_apply_sheet.dart';

/// Detailed inspection sheet for a Company Work Post / Tender.
class WorkPostDetailsSheet extends StatefulWidget {
  final Map<String, dynamic> workPost;
  final VoidCallback? onSaveToggle;
  final bool isSaved;
  final Function(Map<String, dynamic> updatedPost)? onApplied;

  /// Opens the sheet already showing the in-place apply form.
  final bool startApplying;

  const WorkPostDetailsSheet({
    super.key,
    required this.workPost,
    this.onSaveToggle,
    this.isSaved = false,
    this.onApplied,
    this.startApplying = false,
  });

  static void show(
    BuildContext context, {
    required Map<String, dynamic> workPost,
    VoidCallback? onSaveToggle,
    bool isSaved = false,
    Function(Map<String, dynamic> updatedPost)? onApplied,
    bool startApplying = false,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WorkPostDetailsSheet(
        workPost: workPost,
        onSaveToggle: onSaveToggle,
        isSaved: isSaved,
        onApplied: onApplied,
        startApplying: startApplying,
      ),
    );
  }

  @override
  State<WorkPostDetailsSheet> createState() => _WorkPostDetailsSheetState();
}

class _WorkPostDetailsSheetState extends State<WorkPostDetailsSheet> {
  late bool _saved;
  late Map<String, dynamic> _post;
  bool _applying = false;

  @override
  void initState() {
    super.initState();
    _saved = widget.isSaved || (widget.workPost['saved'] == true);
    _post = Map<String, dynamic>.from(widget.workPost);
    _applying = widget.startApplying;
  }

  String _formatBudget(num amount) {
    if (amount >= 10000000) {
      return '₹${(amount / 10000000).toStringAsFixed(1)} Cr';
    } else if (amount >= 100000) {
      final lakhs = amount / 100000;
      return '₹${lakhs.toStringAsFixed(lakhs % 1 == 0 ? 0 : 1)} Lakhs';
    }
    return '₹$amount';
  }

  String _formatDate(dynamic dateStr) {
    if (dateStr == null) return '';
    try {
      final dt = DateTime.parse(dateStr.toString()).toLocal();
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
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return dateStr.toString();
    }
  }

  void _sharePost() {
    final title = _post['title'] ?? 'Work Package';
    final company = _post['company']?['name'] ?? 'Company';
    final site = _post['site'];
    final siteStr = site is Map
        ? '${site['name'] ?? ''}, ${site['city'] ?? ''}'
        : '';
    final budgetMin = _post['budgetMin'];
    final budgetMax = _post['budgetMax'];
    final budgetStr = (budgetMin != null && budgetMax != null)
        ? '${_formatBudget(budgetMin)} - ${_formatBudget(budgetMax)}'
        : '';

    final text =
        '🏗️ Civil Work Package: $title\n'
        '🏢 Company: $company\n'
        '📍 Site: $siteStr\n'
        '💰 Budget: $budgetStr\n'
        '📅 Deadline: ${_formatDate(_post['applicationDeadline'])}\n\n'
        'Apply now on FlowHire Subcontractor Portal!';

    Share.share(text, subject: 'Work Post: $title');
  }

  @override
  Widget build(BuildContext context) {
    if (_applying) {
      return Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Expanded(
              child: SubcontractorApplySheet(
                workPost: _post,
                embedded: true,
                onBack: () => setState(() => _applying = false),
                onApplied: (updated) {
                  setState(() => _post = updated);
                  widget.onApplied?.call(updated);
                },
              ),
            ),
          ],
        ),
      );
    }

    final title = _post['title']?.toString() ?? 'Work Package';
    final description = _post['description']?.toString() ?? '';
    final company = _post['company'] is Map
        ? _post['company'] as Map<String, dynamic>
        : <String, dynamic>{};
    final companyName = company['name']?.toString() ?? 'Client Developer';
    final companyLogo = company['logoUrl']?.toString();
    final isVerified = company['verified'] == true;

    final site = _post['site'] is Map
        ? _post['site'] as Map<String, dynamic>
        : <String, dynamic>{};
    final siteName = site['name']?.toString() ?? 'Project Site';
    final city = site['city']?.toString() ?? '';
    final state = site['state']?.toString() ?? '';
    final lat = site['latitude'];
    final lng = site['longitude'];

    final budgetMin = _post['budgetMin'] as num? ?? 1500000;
    final budgetMax = _post['budgetMax'] as num? ?? 2200000;
    final durationDays = _post['durationDays'] ?? 90;
    final startDate = _formatDate(_post['startDate']);
    final endDate = _formatDate(_post['endDate']);
    final deadline = _formatDate(_post['applicationDeadline']);
    final roles = (_post['roles'] as List?)?.cast<dynamic>() ?? [];
    final docs = (_post['requiredDocuments'] as List?)?.cast<dynamic>() ?? [];
    final hasApplied = _post['hasApplied'] == true;
    final applicationCount = _post['applicationCount'] as num? ?? 0;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 4.5,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(3),
            ),
          ),

          // Header Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 40,
                    height: 40,
                    color: const Color(0xFFF1F5F9),
                    child: (companyLogo != null && companyLogo.isNotEmpty)
                        ? Image.network(
                            companyLogo,
                            width: 40,
                            height: 40,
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
                                    size: 22,
                                  ),
                                ),
                          )
                        : const Center(
                            child: Icon(
                              Icons.business_rounded,
                              color: AppColors.companyPrimary,
                              size: 22,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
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
                                fontSize: 14.5,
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
                              size: 16,
                              color: Color(0xFF0284C7),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$city${city.isNotEmpty && state.isNotEmpty ? ', ' : ''}$state',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),

          // Content body
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Title
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 12),

                // Budget Highlight Banner
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.companyPrimary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.companyPrimary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.companyPrimary.withValues(
                            alpha: 0.15,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.payments_rounded,
                          color: AppColors.companyPrimary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Budget Package Range',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_formatBudget(budgetMin)} – ${_formatBudget(budgetMax)}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.dark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          '$durationDays Days',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.companyPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Site Location Details
                _sectionHeader(Icons.location_on_rounded, 'Site Location'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        siteName,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$city, $state',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (lat != null && lng != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.my_location,
                              size: 14,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'GPS: $lat, $lng',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Roles & Workforce Required Table
                _sectionHeader(
                  Icons.engineering_rounded,
                  'Roles & Workers Required',
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      // Header
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: const BoxDecoration(
                          color: Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(11),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                'Trade',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Qty',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            // Expanded(flex: 3, child: Text('Daily Wage', textAlign: TextAlign.right, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary))),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Min Exp',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: AppColors.border),
                      // Rows
                      ...roles.map((r) {
                        if (r is! Map) return const SizedBox.shrink();
                        final trade = r['trade']?.toString() ?? 'Worker';
                        final qty = r['workersRequired']?.toString() ?? '0';
                        final wage = r['wagePerDay']?.toString() ?? '0';
                        final exp =
                            (r['minExperienceYears'] != null &&
                                r['minExperienceYears'] > 0)
                            ? '${r['minExperienceYears']}y'
                            : 'Fresher';

                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: Color(0xFFF1F5F9),
                                width: 1,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Text(
                                  trade,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.dark,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  '$qty workers',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              // Expanded(flex: 3, child: Text('₹$wage/day', textAlign: TextAlign.right, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF027A48)))),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  exp,
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Description
                _sectionHeader(Icons.description_outlined, 'Work Description'),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF334155),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),

                // Timeline & Deadlines
                _sectionHeader(
                  Icons.calendar_month_outlined,
                  'Timeline & Schedule',
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _timelineItem('Start Date', startDate),
                      Container(height: 30, width: 1, color: AppColors.border),
                      _timelineItem('End Date', endDate),
                      Container(height: 30, width: 1, color: AppColors.border),
                      _timelineItem('Deadline', deadline, highlight: true),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Required Compliance Documents
                _sectionHeader(
                  Icons.verified_user_outlined,
                  'Required Documents',
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: docs.map((d) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_circle_outline,
                            size: 14,
                            color: AppColors.companyPrimary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            d.toString(),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.dark,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),

          // Bottom Action Bar
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  // Bookmark button
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      icon: Icon(
                        _saved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        color: _saved
                            ? AppColors.companyPrimary
                            : AppColors.textSecondary,
                      ),
                      onPressed: () {
                        setState(() => _saved = !_saved);
                        widget.onSaveToggle?.call();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Share button
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.share_outlined,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: _sharePost,
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Apply / Applied CTA
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: hasApplied
                          ? Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFA7F3D0),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: Color(0xFF027A48),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Submitted',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF027A48),
                                      fontSize: 18,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ElevatedButton(
                              onPressed: () => setState(() => _applying = true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.companyPrimary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Apply for Work',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                  SizedBox(width: 6),
                                  Icon(Icons.arrow_forward_rounded, size: 18),
                                ],
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.companyPrimary),
        const SizedBox(width: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
      ],
    );
  }

  Widget _timelineItem(String label, String value, {bool highlight = false}) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value.isNotEmpty ? value : 'TBD',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: highlight ? const Color(0xFFDC2626) : AppColors.dark,
          ),
        ),
      ],
    );
  }
}
