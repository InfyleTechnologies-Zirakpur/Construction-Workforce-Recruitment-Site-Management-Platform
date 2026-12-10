import 'package:construction_workforce_recruitment_site_management_platform/screens/company/supervisor_management_screen.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class CompanyAnalyticsView extends StatelessWidget {
  final Map<String, dynamic>? reportsData;
  final int jobsCount;
  final int applicationsCount;
  final List<Map<String, dynamic>> companyJobs;
  final List<Map<String, dynamic>> applications;
  final VoidCallback? onNavigateToJobs;
  final ValueChanged<String>? onNavigateToApplications;
  final VoidCallback? onPostJob;

  const CompanyAnalyticsView({
    super.key,
    required this.reportsData,
    required this.jobsCount,
    required this.applicationsCount,
    this.companyJobs = const [],
    this.applications = const [],
    this.onNavigateToJobs,
    this.onNavigateToApplications,
    this.onPostJob,
  });

  int _countByStatus(String targetStatus) {
    if (applications.isNotEmpty) {
      return applications.where((a) {
        final st = (a['status'] ?? 'pending').toString().toLowerCase().trim();
        if (targetStatus == 'accepted') {
          return st == 'accepted' || st == 'hired';
        }
        return st == targetStatus;
      }).length;
    }
    // Fallback to reportsData if available
    var d = reportsData ?? {};
    if (d['data'] is Map) d = Map<String, dynamic>.from(d['data']);
    final funnel = d['funnel'] is Map
        ? Map<String, dynamic>.from(d['funnel'])
        : <String, dynamic>{};
    return (num.tryParse(funnel[targetStatus]?.toString() ?? '0') ?? 0).toInt();
  }

  /// Manager Hub card styled like the hero card:
  /// gradient background + wave pattern + image blended in from the right.
  /// Manager Hub card: the image fills the WHOLE card and blends into the
  /// gradient background (fades in from the left, so the text side stays clean).
  ///
  /// Replace your existing `_managerHubCard` method with this one.
  /// Nothing else in the file changes (`_CardWavePainter` stays as it is).
  Widget _managerHubCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String imageAsset,
    required String badgeText,
    required Color badgeColor,
    required VoidCallback? onTap,
  }) {
    final Color dark = Color.lerp(badgeColor, Colors.black, 0.45)!;
    final Color mid = Color.lerp(badgeColor, Colors.black, 0.2)!;

    return Container(
      height: 148,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: dark.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            // 1. Gradient background
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [dark, mid, badgeColor],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),

            // 2. FULL-CARD image, faded in from the left so it blends into the bg
            Positioned.fill(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) => const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0x00000000), // fully hidden on the far left
                    Color(0x40000000),
                    Color(0xB3000000),
                    Color(0xFF000000), // fully visible on the right
                  ],
                  stops: [0.0, 0.3, 0.65, 1.0],
                ).createShader(rect),
                child: ColorFiltered(
                  // Soft tint with the card color so the image sits in the theme
                  colorFilter: ColorFilter.mode(
                    badgeColor.withValues(alpha: 0.28),
                    BlendMode.srcATop,
                  ),
                  child: Image.asset(
                    imageAsset,
                    fit: BoxFit.cover, // fills the full card
                    alignment: Alignment.centerRight,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),

            // 3. Wave pattern over the image (keeps the hero-card texture)
            const Positioned.fill(
              child: CustomPaint(painter: _CardWavePainter()),
            ),

            // 4. Scrim: darkens bottom + left a little so text stays readable
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                    colors: [
                      dark.withValues(alpha: 0.78),
                      dark.withValues(alpha: 0.25),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                ),
              ),
            ),

            // 5. Content (left side)
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, c) {
                  return Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Badge pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            badgeText,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                        const Spacer(),
                        SizedBox(
                          width: c.maxWidth * 0.66,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  height: 1.15,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // 6. Tap ripple on top
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  splashColor: Colors.white.withValues(alpha: 0.12),
                  highlightColor: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSupervisorSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF079455).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Image.asset(
                      'assets/manager/supervisor.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.engineering_rounded,
                        color: Color(0xFF079455),
                        size: 28,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Site Supervisors',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.dark,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Manage on-site workforce supervisors',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildSupervisorTile(
                name: 'Rajesh Verma',
                role: 'Senior Civil Supervisor',
                site: 'Prestige Tower B',
                contact: '+91 98765 43210',
                status: 'On Duty',
                statusColor: AppColors.success,
              ),
              const SizedBox(height: 10),
              _buildSupervisorTile(
                name: 'Anand Kulkarni',
                role: 'Site Safety & Concrete In-charge',
                site: 'Infyle Logistics Park',
                contact: '+91 98123 45678',
                status: 'On Duty',
                statusColor: AppColors.success,
              ),
              const SizedBox(height: 10),
              _buildSupervisorTile(
                name: 'Vikram Singh',
                role: 'Masonry & Finishing In-charge',
                site: 'Prestige Tower B',
                contact: '+91 97654 32109',
                status: 'Inspection',
                statusColor: const Color(0xFFF79009),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Assign Supervisor flow initiated'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.person_add_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                  label: const Text(
                    'Assign New Supervisor',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.companyPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSupervisorTile({
    required String name,
    required String role,
    required String site,
    required String contact,
    required String status,
    required Color statusColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEAECF0), width: 1.1),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.companyPrimary.withValues(alpha: 0.1),
            child: Text(
              name.isNotEmpty ? name[0] : 'S',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.companyPrimary,
                fontSize: 16,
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
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '$role • $site',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.companyPrimary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.phone_rounded,
              color: AppColors.companyPrimary,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required BuildContext context,
    required String label,
    required String value,
    required String subtext,
    required IconData icon,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border, width: 1.1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  if (onTap != null)
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2F4F7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: Color(0xFF667085),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtext,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _interactiveFunnelTile({
    required BuildContext context,
    required String label,
    required String statusKey,
    required int count,
    required int total,
    required Color color,
    required IconData icon,
  }) {
    final ratio = total > 0 ? (count / total).clamp(0.0, 1.0) : 0.0;
    final percentage = total > 0
        ? ((count / total) * 100).toStringAsFixed(0)
        : '0';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onNavigateToApplications?.call(statusKey),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border, width: 1.1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.015),
                  blurRadius: 4,
                  offset: const Offset(0, 1.5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, color: color, size: 16),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15.5,
                                  color: AppColors.dark,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '$count',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: color,
                                  fontSize: 17,
                                ),
                              ),
                              Text(
                                ' ($percentage%)',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: Color(0xFF98A2B3),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 7,
                              color: color,
                              backgroundColor: color.withValues(alpha: 0.12),
                            ),
                          ),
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

  @override
  Widget build(BuildContext context) {
    final effectiveTotalJobs = companyJobs.isNotEmpty
        ? companyJobs.length
        : jobsCount;
    final effectiveTotalApps = applications.isNotEmpty
        ? applications.length
        : applicationsCount;

    final pendingCount = _countByStatus('pending');
    final shortlistedCount = _countByStatus('shortlisted');
    final acceptedCount = _countByStatus('accepted');
    final rejectedCount = _countByStatus('rejected');

    final avgAppsPerJob = effectiveTotalJobs > 0
        ? (effectiveTotalApps / effectiveTotalJobs).toStringAsFixed(1)
        : '0.0';

    final hireRate = effectiveTotalApps > 0
        ? ((acceptedCount / effectiveTotalApps) * 100).toStringAsFixed(0)
        : '0';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title & Helper Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Manager Hub',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Operations, hiring & site management',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bolt_rounded, size: 13, color: AppColors.success),
                  SizedBox(width: 3),
                  Text(
                    'Live',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // First: 4 Manager Hub Cards (Applicants, Company Projects, Job Post, Supervisor)
        LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 320;
            final double cardWidth = isNarrow
                ? constraints.maxWidth
                : (constraints.maxWidth - 12) / 2;

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                // 1st Card: Applicants (applicants.png)
                SizedBox(
                  width: cardWidth,
                  child: _managerHubCard(
                    context: context,
                    title: 'Applicants',
                    subtitle: 'Review candidates',
                    imageAsset: 'assets/manager/applicants.png',
                    badgeText: '$effectiveTotalApps Total',
                    badgeColor: const Color(0xFF175CD3),
                    onTap: () => onNavigateToApplications?.call('all'),
                  ),
                ),

                // 2nd Card: Company Projects (companyProj.png)
                SizedBox(
                  width: cardWidth,
                  child: _managerHubCard(
                    context: context,
                    title: 'Company Projects',
                    subtitle: 'Ongoing site works',
                    imageAsset: 'assets/manager/companyProj.png',
                    badgeText: '$effectiveTotalJobs Sites',
                    badgeColor: AppColors.companyPrimary,
                    onTap: onNavigateToJobs,
                  ),
                ),

                // 3rd Card: Job Post (jobpost.png)
                SizedBox(
                  width: cardWidth,
                  child: _managerHubCard(
                    context: context,
                    title: 'Job Post',
                    subtitle: 'Post & manage jobs',
                    imageAsset: 'assets/manager/jobpost.png',
                    badgeText: 'Create',
                    badgeColor: const Color(0xFFF79009),
                    onTap: () {
                      if (onPostJob != null) {
                        onPostJob!();
                      } else {
                        onNavigateToJobs?.call();
                      }
                    },
                  ),
                ),

                // 4th Card: Supervisor (supervisor.png)
                SizedBox(
                  width: cardWidth,
                  child: _managerHubCard(
                    context: context,
                    title: 'Supervisor',
                    subtitle: 'Site team & staff',
                    imageAsset: 'assets/manager/supervisor.png',
                    badgeText: 'Manage',
                    badgeColor: const Color(0xFF079455),
                    onTap: () => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const SupervisorManagementScreen()),
),
                  ),
                ),
              ],
            );
          },
        ),

        const SizedBox(height: 24),

        // Section Title: Performance & Analytics
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recruitment Performance',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
            Text(
              'Realtime insights',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Quick Stats Row: Hiring Rate & Candidate Density
        LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 320;
            final double cardWidth = isNarrow
                ? constraints.maxWidth
                : (constraints.maxWidth - 12) / 2;

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: _statCard(
                    context: context,
                    label: 'Hiring Rate',
                    value: '$hireRate%',
                    subtext: 'Accepted candidates',
                    icon: Icons.check_circle_rounded,
                    color: AppColors.success,
                    onTap: () => onNavigateToApplications?.call('accepted'),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _statCard(
                    context: context,
                    label: 'Applications / Job',
                    value: avgAppsPerJob,
                    subtext: 'Candidate density',
                    icon: Icons.trending_up_rounded,
                    color: const Color(0xFF7F56D9),
                    onTap: () => onNavigateToApplications?.call('all'),
                  ),
                ),
              ],
            );
          },
        ),

        const SizedBox(height: 22),

        // Section Title: Interactive Recruitment Funnel
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recruitment Funnel Breakdown',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
            Text(
              'Tap stage to view',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // 4 Clickable Funnel Stage Cards
        _interactiveFunnelTile(
          context: context,
          label: 'Pending Review',
          statusKey: 'pending',
          count: pendingCount,
          total: effectiveTotalApps,
          color: const Color(0xFFF79009),
          icon: Icons.hourglass_top_rounded,
        ),
        _interactiveFunnelTile(
          context: context,
          label: 'Shortlisted Candidates',
          statusKey: 'shortlisted',
          count: shortlistedCount,
          total: effectiveTotalApps,
          color: const Color(0xFF175CD3),
          icon: Icons.star_rounded,
        ),
        _interactiveFunnelTile(
          context: context,
          label: 'Accepted / Hired',
          statusKey: 'accepted',
          count: acceptedCount,
          total: effectiveTotalApps,
          color: AppColors.success,
          icon: Icons.check_circle_rounded,
        ),
        _interactiveFunnelTile(
          context: context,
          label: 'Rejected',
          statusKey: 'rejected',
          count: rejectedCount,
          total: effectiveTotalApps,
          color: AppColors.error,
          icon: Icons.cancel_rounded,
        ),
      ],
    );
  }
}

/// Soft wave lines drawn over the card gradient (same idea as the hero card).
class _CardWavePainter extends CustomPainter {
  const _CardWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.white.withValues(alpha: 0.06);

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.10);

    // Big soft wave at the bottom
    final p1 = Path()
      ..moveTo(0, size.height * 0.70)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.52,
        size.width * 0.55,
        size.height * 0.95,
        size.width,
        size.height * 0.68,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(p1, fill);

    // Thin wave line
    final p2 = Path()
      ..moveTo(0, size.height * 0.82)
      ..cubicTo(
        size.width * 0.30,
        size.height * 0.62,
        size.width * 0.60,
        size.height * 1.02,
        size.width,
        size.height * 0.78,
      );
    canvas.drawPath(p2, line);

    // Top-left glow circle
    canvas.drawCircle(
      Offset(size.width * 0.05, size.height * 0.05),
      size.width * 0.28,
      Paint()..color = Colors.white.withValues(alpha: 0.05),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
