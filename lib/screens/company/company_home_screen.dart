import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../core/api/api_client.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/notification_service.dart';
import '../../core/widgets/dialogs/app_confirm_dialog.dart';
import '../../core/widgets/dialogs/delete_reason_dialog.dart';
import '../../features/bloc/worker_blocs.dart';
import '../../features/repositories/company_repository.dart';
import '../auth/login_screen.dart';
import '../feed/feed_screen.dart';
import 'company_profile_form_screen.dart';
import 'company_profile_screen.dart';
import 'manage_applicants_screen.dart';
// import 'widgets/company_analytics_view.dart';
import 'widgets/company_app_bar.dart';
// import 'widgets/company_applications_view.dart';
import 'widgets/company_chats_view.dart';
import 'widgets/company_home_skeleton.dart';
import 'widgets/company_post_job_sheet.dart';
import 'widgets/company_work_view.dart';
import 'widgets/job_card.dart';
import 'widgets/subcontractor_tenders_view.dart';

class CompanyHomeScreen extends StatefulWidget {
  final int initialTabIndex;

  const CompanyHomeScreen({super.key, this.initialTabIndex = 0});

  @override
  State<CompanyHomeScreen> createState() => _CompanyHomeScreenState();
}

class _CompanyHomeScreenState extends State<CompanyHomeScreen> {
  late int _tabIndex;
  bool _isLoading = true;
  bool _isSubcontractor = false;
  bool _didRemapSubTab = false;

  List<Map<String, dynamic>> _applications = [];
  List<Map<String, dynamic>> _companyJobs = [];
  List<Map<String, dynamic>> _companyConversations = [];
  Map<String, dynamic>? _myProfile;
  Map<String, dynamic>? _reportsData;

  String _appStatusFilter = 'all';
  final Set<String> _selectedAppIds = {};
  final Set<String> _deletingJobIds = {};
  bool _isDeletingAllJobs = false;
  bool _isBulkAction = false;

  final TextEditingController _hiringSearchCtrl = TextEditingController();
  String _hiringSearchQuery = '';
  String _hiringStatusFilter = 'all';

  final _repo = CompanyRepository();

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTabIndex;
    context.read<NotificationsCubit>().load();
    _loadCompanyData();
  }

  @override
  void dispose() {
    _hiringSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCompanyData() async {
    setState(() => _isLoading = true);
    try {
      final isSub = await _repo.isSubcontractorRole();
      final results = await Future.wait([
        _repo
            .getCompanyApplications(limit: 100)
            .catchError((_) => <Map<String, dynamic>>[]),
        _repo.getMyProfiles().catchError((_) => <Map<String, dynamic>>[]),
        _repo.getCompanyJobs().catchError((_) => <Map<String, dynamic>>[]),
        _repo.getReports().catchError((_) => <String, dynamic>{}),
        _repo.getConversations().catchError((_) => <Map<String, dynamic>>[]),
      ]);

      if (mounted) {
        final rawApps = results[0] as List<Map<String, dynamic>>;
        final profiles = results[1] as List<Map<String, dynamic>>;
        final myProfile = profiles.isNotEmpty ? profiles.first : null;
        final resolvedIsSub = isSub ||
            myProfile?['role']?.toString().trim().toLowerCase() ==
                'subcontractor';
        final rawJobs = results[2] as List<Map<String, dynamic>>;
        final reportsData = results[3] as Map<String, dynamic>;
        final conversations = results[4] as List<Map<String, dynamic>>;

        final myCompanyId = (myProfile?['id'] ?? myProfile?['_id'])
            ?.toString()
            .trim();
        final myCompanyName = myProfile?['name']
            ?.toString()
            .toLowerCase()
            .trim();

        // 1. Filter jobs that belong to this company
        List<Map<String, dynamic>> companyJobs = rawJobs;
        if (myCompanyId != null && myCompanyId.isNotEmpty) {
          final matchedJobs = rawJobs.where((j) {
            final c = j['company'];
            final s = j['subcontractor'];
            final cId =
                (j['companyId'] ??
                        j['subcontractorId'] ??
                        (c is Map ? (c['id'] ?? c['_id']) : null) ??
                        (s is Map ? (s['id'] ?? s['_id']) : null))
                    ?.toString()
                    .trim();
            final cName = (c is Map ? c['name'] : (s is Map ? s['name'] : null))
                ?.toString()
                .toLowerCase()
                .trim();
            return (cId != null && cId == myCompanyId) ||
                (myCompanyName != null &&
                    cName != null &&
                    cName == myCompanyName);
          }).toList();
          if (matchedJobs.isNotEmpty) {
            companyJobs = matchedJobs;
          }
        }

        // 2. Collect all job IDs belonging to this company
        final companyJobIds = companyJobs
            .map((j) => (j['id'] ?? j['_id'] ?? j['jobId'])?.toString().trim())
            .where((id) => id != null && id.isNotEmpty)
            .toSet();

        // 3. Filter applications to only those submitted for this company's jobs
        List<Map<String, dynamic>> companyApps = rawApps;
        if (myCompanyId != null && myCompanyId.isNotEmpty) {
          companyApps = rawApps.where((app) {
            final rawJob = app['job'];
            final appJob = rawJob is Map
                ? rawJob as Map<String, dynamic>
                : <String, dynamic>{};
            final appJobId =
                (app['jobId'] ??
                        app['job_id'] ??
                        (rawJob is String
                            ? rawJob
                            : (appJob['id'] ?? appJob['_id'])))
                    ?.toString()
                    .trim();

            if (appJobId != null && companyJobIds.contains(appJobId)) {
              return true;
            }

            final appCompany = appJob['company'];
            final appCompId =
                (appJob['companyId'] ??
                        (appCompany is Map
                            ? (appCompany['id'] ?? appCompany['_id'])
                            : null))
                    ?.toString()
                    .trim();
            final appCompName = (appCompany is Map ? appCompany['name'] : null)
                ?.toString()
                .toLowerCase()
                .trim();
            if (appCompId != null && appCompId == myCompanyId) return true;
            if (myCompanyName != null &&
                appCompName != null &&
                appCompName == myCompanyName)
              return true;

            return false;
          }).toList();
        }

        setState(() {
          _isSubcontractor = resolvedIsSub;
          if (resolvedIsSub &&
              !_didRemapSubTab &&
              (widget.initialTabIndex == 2 || widget.initialTabIndex == 3) &&
              _tabIndex == widget.initialTabIndex) {
            _tabIndex = widget.initialTabIndex + 1;
            _didRemapSubTab = true;
          }
          _applications = companyApps;
          _myProfile = myProfile;
          _companyJobs = companyJobs;
          _reportsData = reportsData;
          _companyConversations = conversations;
          _selectedAppIds.clear();
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    final confirm = await AppConfirmDialog.show(
      context,
      title: 'Log Out Company?',
      message: 'Are you sure you want to log out of your employer portal?',
      confirmLabel: 'Log Out',
      cancelLabel: 'Cancel',
      icon: Icons.logout_rounded,
      isDestructive: false,
      isCompany: true,
    );

    if (confirm && mounted) {
      ApiClient.isLoggingOut = true;
      try {
        context.read<FeedCubit>().reset();
      } catch (_) {}
      try {
        await NotificationService.instance.handleLogout();
      } catch (_) {}
      await ApiClient.clearAllStorage();
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }

  Future<void> _deleteSubcontractorJobs({
    String? jobId,
    String? jobTitle,
  }) async {
    if (!_isSubcontractor) return;
    final isBulk = jobId == null;
    final label = (jobTitle != null && jobTitle.trim().isNotEmpty)
        ? '"${jobTitle.trim()}"'
        : 'this job post';

    final res = await DeleteReasonDialog.showAndRun<Map<String, dynamic>>(
      context,
      title: isBulk ? 'Delete All Job Posts?' : 'Delete Job Post?',
      message: isBulk
          ? 'All ${_companyJobs.length} of your subcontractor job posts will be permanently deleted. Every job seeker who applied will be notified that the job is now closed.'
          : 'Deleting $label will remove it permanently and notify all job seekers who applied that this job is now closed.',
      confirmLabel: isBulk ? 'Delete All' : 'Delete Job',
      reasonHint: 'Optional reason (e.g. Position closed, site work paused)',
      deletingLabel: isBulk
          ? 'Deleting all job posts & notifying applicants...'
          : 'Deleting $label & notifying applicants...',
      onConfirm: (reason) async {
        if (mounted) {
          setState(() {
            if (isBulk) {
              _isDeletingAllJobs = true;
            } else {
              _deletingJobIds.add(jobId);
            }
          });
        }
        try {
          return isBulk
              ? await _repo.deleteAllJobs(reason: reason)
              : await _repo.deleteJob(jobId, reason: reason);
        } catch (e) {
          if (mounted) {
            setState(() {
              if (isBulk) {
                _isDeletingAllJobs = false;
              } else {
                _deletingJobIds.remove(jobId);
              }
            });
          }
          rethrow;
        }
      },
    );

    if (res == null || !mounted) return;

    await _loadCompanyData();
    if (!mounted) return;

    setState(() {
      if (isBulk) {
        _isDeletingAllJobs = false;
      } else {
        _deletingJobIds.remove(jobId);
      }
    });

    final notified = res['notifiedSeekers'] ?? 0;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isBulk
              ? 'All job posts deleted ($notified applicant(s) notified).'
              : 'Job deleted and applied job seekers notified ($notified).',
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _publishJob(String jobId) async {
    try {
      await _repo.updateJob(jobId, {'status': 'published'});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Job published successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _loadCompanyData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to publish job: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _closeJob(String jobId) async {
    final confirm = await AppConfirmDialog.show(
      context,
      title: 'Close Job Requirement?',
      message:
          'Are you sure you want to close this job posting? Workers will no longer be able to apply.',
      confirmLabel: 'Close Job',
      cancelLabel: 'Cancel',
      icon: Icons.work_off_rounded,
      isDestructive: false,
      isCompany: true,
    );

    if (confirm && mounted) {
      try {
        await _repo.closeJob(jobId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Job closed successfully.')),
          );
          _loadCompanyData();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error closing job: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  Future<void> _updateAppStatus(
    String appId,
    String status, {
    String? remarks,
    Map<String, dynamic>? app,
  }) async {
    final note = remarks?.trim();
    try {
      await _repo.updateApplicationStatus(appId, status: status, remark: note);

      final targetApp =
          app ??
          _applications.firstWhere(
            (a) => (a['id'] ?? a['_id'])?.toString() == appId,
            orElse: () => <String, dynamic>{},
          );

      final rawJob = targetApp['job'];
      final jobMap = rawJob is Map
          ? Map<String, dynamic>.from(rawJob)
          : <String, dynamic>{};
      final jobId =
          (targetApp['jobId'] ?? jobMap['id'] ?? jobMap['_id'])?.toString() ??
          '';
      final jobTitle = (jobMap['title'] ?? targetApp['jobTitle'] ?? 'Job')
          .toString();

      final rawUser =
          targetApp['user'] ?? targetApp['worker'] ?? targetApp['seeker'];
      final userMap = rawUser is Map
          ? Map<String, dynamic>.from(rawUser)
          : <String, dynamic>{};
      final candidateUserId =
          (targetApp['userId'] ??
                  userMap['id'] ??
                  userMap['_id'] ??
                  targetApp['seekerId'])
              ?.toString();

      // If remarks were entered, send them as chat message & notification
      if (note != null && note.isNotEmpty) {
        final statusCapitalized =
            status.substring(0, 1).toUpperCase() + status.substring(1);
        final chatText = 'Application $statusCapitalized: $note';

        // 1. Send as chat message if conversation exists or can be matched
        try {
          Map<String, dynamic>? matchedConv;
          for (final conv in _companyConversations) {
            final convAppId = conv['applicationId']?.toString();
            final convJobId =
                (conv['jobId'] ??
                        (conv['job'] is Map ? conv['job']['id'] : null))
                    ?.toString();
            final convSeekerId =
                (conv['seekerId'] ??
                        (conv['seeker'] is Map ? conv['seeker']['id'] : null) ??
                        conv['userId'])
                    ?.toString();

            if (convAppId != null &&
                convAppId.isNotEmpty &&
                convAppId == appId) {
              matchedConv = conv;
              break;
            }
            if (candidateUserId != null &&
                candidateUserId.isNotEmpty &&
                convSeekerId == candidateUserId) {
              if (jobId.isEmpty ||
                  convJobId == null ||
                  convJobId.isEmpty ||
                  convJobId == jobId) {
                matchedConv = conv;
                break;
              }
            }
          }

          if (matchedConv != null) {
            final convId = matchedConv['id']?.toString() ?? '';
            if (convId.isNotEmpty) {
              await _repo.sendMessage(convId, chatText);
            }
          } else {
            try {
              await _repo.sendMessage(appId, chatText);
            } catch (_) {}
          }
        } catch (_) {}

        // 2. Dispatch in-app notification directly to candidate
        if (candidateUserId != null && candidateUserId.isNotEmpty) {
          try {
            await _repo.sendNotification(
              title: 'Application $statusCapitalized: $jobTitle',
              body: note,
              event: 'application_update',
              userIds: [candidateUserId],
              referenceId: appId,
            );
          } catch (_) {}
        }
      }

      if (mounted) {
        setState(() {
          for (final a in _applications) {
            if ((a['id'] ?? a['_id'])?.toString() == appId) {
              a['status'] = status;
              if (note != null && note.isNotEmpty) {
                a['reviewRemarks'] = note;
                a['remark'] = note;
              }
            }
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              note != null && note.isNotEmpty
                  ? 'Application $status & remarks sent to candidate!'
                  : 'Application $status!',
            ),
            backgroundColor: Colors.green,
          ),
        );
        _loadCompanyData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update status: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _bulkShortlist() async {
    if (_selectedAppIds.isEmpty) return;
    setState(() => _isBulkAction = true);
    try {
      final res = await _repo.bulkShortlistApplications(
        _selectedAppIds.toList(),
      );
      if (mounted) {
        final count = res['updated'] ?? _selectedAppIds.length;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$count applications shortlisted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _loadCompanyData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Bulk shortlist failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isBulkAction = false);
    }
  }

  bool get _isCompanyVerified {
    final status = (_myProfile?['verificationStatus'] ?? 'pending')
        .toString()
        .toLowerCase()
        .trim();
    return status == 'verified' ||
        status == 'approved' ||
        status == 'completed';
  }

  Widget _companyHeader(TextTheme textTheme) {
    if (_isCompanyVerified) return const SizedBox.shrink();

    final hasProfile = _myProfile != null;
    final rawName =
        _myProfile?['name']?.toString() ??
        _myProfile?['companyName']?.toString() ??
        _myProfile?['fullName']?.toString() ??
        'Sub Contractor Profile';
    final companyName = rawName.replaceAll(
      RegExp(r'\s+Admin$', caseSensitive: false),
      '',
    );
    final status = hasProfile
        ? (_myProfile?['verificationStatus'] ?? 'pending')
              .toString()
              .toUpperCase()
        : 'REQUIRED';
    final statusColor = !hasProfile
        ? AppColors.companyPrimary
        : (status == 'VERIFIED'
              ? AppColors.success
              : (status == 'REJECTED'
                    ? AppColors.error
                    : const Color(0xFFF59E0B)));

    return InkWell(
      onTap: () async {
        if (!hasProfile) {
          final shouldSetup = await AppConfirmDialog.show(
            context,
            title: 'Sub Contractor Profile Required',
            message:
                'You must register your sub contractor profile credentials before posting job requirements on the platform.',
            confirmLabel: 'Setup Profile',
            cancelLabel: 'Cancel',
            icon: Icons.business_rounded,
            isDestructive: false,
          );
          if (shouldSetup && mounted) {
            final created = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) => const CompanyProfileFormScreen(),
              ),
            );
            if (created == true && mounted) _loadCompanyData();
          }
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CompanyProfileScreen()),
          ).then((_) => _loadCompanyData());
        }
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 78,
        decoration: BoxDecoration(
          color: AppColors.dark,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/company_bg.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                  errorBuilder: (_, _, _) => const SizedBox(),
                ),
              ),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        AppColors.dark,
                        AppColors.dark.withValues(alpha: 0.94),
                        AppColors.dark.withValues(alpha: 0.65),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: !hasProfile
                            ? AppColors.companyTagBackground
                            : AppColors.companyPrimary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        !hasProfile
                            ? Icons.domain_add_rounded
                            : Icons.apartment_rounded,
                        color: !hasProfile
                            ? AppColors.companyPrimary
                            : Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            hasProfile ? companyName : 'Complete Profile',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            hasProfile
                                ? 'Manage site hiring & sub contractor details'
                                : 'Set up credentials to start posting job requirements',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.7),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white70,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Map<String, dynamic> _toJobCardMap(Map<String, dynamic> raw) {
    final id = (raw['_id'] ?? raw['id'] ?? raw['jobId'] ?? '').toString();
    final rawLoc = raw['locationDetails'] ?? raw['location'];
    var city = '';
    var state = '';
    if (rawLoc is Map) {
      city = (rawLoc['city'] ?? '').toString();
      state = (rawLoc['state'] ?? '').toString();
    } else if (rawLoc != null) {
      final parts = rawLoc
          .toString()
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (parts.isNotEmpty) city = parts.first;
      if (parts.length > 1) state = parts.sublist(1).join(', ');
    }
    if (city.isEmpty) city = 'Site Location';
    if (state.isEmpty) state = 'India';

    final rawPay = raw['dailyPay'] ?? raw['compensation'];
    final payNum = rawPay is num
        ? rawPay.toInt()
        : (int.tryParse(rawPay?.toString() ?? '') ?? 0);
    final salary = raw['salary'] is Map
        ? Map<String, dynamic>.from(raw['salary'] as Map)
        : (payNum > 0
            ? <String, dynamic>{
                'min': payNum,
                'max': payNum,
                'unit': '/day',
              }
            : null);

    final expLevel = (raw['experienceLevel'] ?? 'Any').toString().toLowerCase();
    final experience = raw['experience'] is Map
        ? Map<String, dynamic>.from(raw['experience'] as Map)
        : (expLevel.contains('fresher')
            ? <String, dynamic>{'min': 0, 'max': 1, 'unit': 'years'}
            : expLevel.contains('experienced')
                ? <String, dynamic>{'min': 2, 'max': 5, 'unit': 'years'}
                : <String, dynamic>{'min': 0, 'max': 5, 'unit': 'years'});

    final matchingApps = _applications.where((a) {
      final j = a['job'];
      final aJobId =
          (a['jobId'] ?? a['job_id'] ?? (j is Map ? (j['id'] ?? j['_id']) : null))
              ?.toString();
      return aJobId == id;
    }).toList();

    var applied = 0;
    var shortlisted = 0;
    var hired = 0;
    var rejected = 0;
    for (final a in matchingApps) {
      switch ((a['status'] ?? 'pending').toString().toLowerCase()) {
        case 'shortlisted':
          shortlisted++;
          break;
        case 'accepted':
        case 'hired':
          hired++;
          break;
        case 'rejected':
          rejected++;
          break;
        default:
          applied++;
          break;
      }
    }

    final backendApplicants = raw['applicants'] is Map
        ? Map<String, dynamic>.from(raw['applicants'] as Map)
        : null;
    final totalCount = matchingApps.isNotEmpty
        ? matchingApps.length
        : ((backendApplicants?['total'] as num?)?.toInt() ??
            (raw['applicantsCount'] as num?)?.toInt() ??
            0);

    final createdAt = DateTime.tryParse(raw['createdAt']?.toString() ?? '');
    final postedDaysAgo = raw['postedDaysAgo'] is int
        ? raw['postedDaysAgo'] as int
        : (createdAt != null
            ? DateTime.now().difference(createdAt.toLocal()).inDays.clamp(0, 999)
            : 0);

    final rawStatus =
        (raw['displayStatus'] ?? raw['status'] ?? 'published').toString();
    final lowerStatus = rawStatus.toLowerCase();
    final statusLabel = (lowerStatus == 'published' || lowerStatus == 'active')
        ? 'Active'
        : '${rawStatus[0].toUpperCase()}${rawStatus.substring(1)}';

    return {
      '_id': id,
      'id': id,
      'title': (raw['title'] ?? 'Job Requirement').toString(),
      'location': {'city': city, 'state': state},
      'salary': salary,
      'employmentType':
          (raw['employmentType'] ?? raw['projectType'] ?? 'Contract').toString(),
      'experience': experience,
      'applicants': matchingApps.isNotEmpty || backendApplicants == null
          ? {
              'total': totalCount,
              'applied': applied,
              'shortlisted': shortlisted,
              'hired': hired,
              'rejected': rejected,
            }
          : backendApplicants,
      'status': statusLabel,
      'postedDaysAgo': postedDaysAgo,
    };
  }

  bool _isJobActive(Map<String, dynamic> raw) {
    final st =
        (raw['displayStatus'] ?? raw['status'] ?? 'published')
            .toString()
            .toLowerCase();
    return st == 'active' || st == 'published';
  }

  List<Widget> _buildHiringContent() {
    final activeCount = _companyJobs.where(_isJobActive).length;
    final closedCount = _companyJobs.length - activeCount;
    final query = _hiringSearchQuery.trim().toLowerCase();

    final filteredJobs = _companyJobs.where((raw) {
      final isActive = _isJobActive(raw);
      if (_hiringStatusFilter == 'active' && !isActive) return false;
      if (_hiringStatusFilter == 'closed' && isActive) return false;

      if (query.isEmpty) return true;

      final title = (raw['title'] ?? '').toString().toLowerCase();
      final locStr = (raw['location'] ?? '').toString().toLowerCase();
      final locDetails = raw['locationDetails'] is Map
          ? '${raw['locationDetails']['city'] ?? ''} ${raw['locationDetails']['state'] ?? ''}'
              .toLowerCase()
          : '';
      final skills = raw['skills'] is List
          ? (raw['skills'] as List).join(' ').toLowerCase()
          : '';
      return title.contains(query) ||
          locStr.contains(query) ||
          locDetails.contains(query) ||
          skills.contains(query);
    }).toList();

    return [
      // Search bar
      Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: TextField(
          controller: _hiringSearchCtrl,
          textInputAction: TextInputAction.search,
          onChanged: (val) => setState(() => _hiringSearchQuery = val),
          decoration: InputDecoration(
            hintText: 'Search jobs by title, location or skill...',
            hintStyle: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textMuted,
            ),
            prefixIcon: const Padding(
              padding: EdgeInsets.all(12),
              child: HugeIcon(
                icon: HugeIcons.strokeRoundedSearch01,
                color: AppColors.textSecondary,
                size: 20,
                strokeWidth: 1.8,
              ),
            ),
            suffixIcon: _hiringSearchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(
                      Icons.clear,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () {
                      _hiringSearchCtrl.clear();
                      setState(() => _hiringSearchQuery = '');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
        ),
      ),

      // Filter buttons: All / Active Jobs / Closed Jobs with counts + Subcontractor Delete All
      Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _hiringFilterButton('all', 'All (${_companyJobs.length})'),
                  const SizedBox(width: 8),
                  _hiringFilterButton('active', 'Active Jobs ($activeCount)'),
                  const SizedBox(width: 8),
                  _hiringFilterButton('closed', 'Closed Jobs ($closedCount)'),
                ],
              ),
            ),
          ),
          if (_isSubcontractor && _companyJobs.isNotEmpty) ...[
            const SizedBox(width: 8),
            InkWell(
              onTap: _isDeletingAllJobs ? null : () => _deleteSubcontractorJobs(),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isDeletingAllJobs)
                      const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFDC2626),
                        ),
                      )
                    else
                      const Icon(
                        Icons.delete_sweep_rounded,
                        size: 15,
                        color: Color(0xFFDC2626),
                      ),
                    const SizedBox(width: 4),
                    Text(
                      _isDeletingAllJobs ? 'Deleting...' : 'Delete All',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFDC2626),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
      const SizedBox(height: 14),

      if (filteredJobs.isEmpty)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              const HugeIcon(
                icon: HugeIcons.strokeRoundedSearch01,
                size: 36,
                color: AppColors.textMuted,
                strokeWidth: 1.6,
              ),
              const SizedBox(height: 10),
              const Text(
                'No Matching Jobs Found',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Try clearing your search or switching job status.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  _hiringSearchCtrl.clear();
                  setState(() {
                    _hiringSearchQuery = '';
                    _hiringStatusFilter = 'all';
                  });
                },
                child: const Text('Reset Filters'),
              ),
            ],
          ),
        )
      else
        ...filteredJobs.map((rawJob) {
          final cardJob = _toJobCardMap(rawJob);
          final loc = cardJob['location'] as Map<String, dynamic>;
          final locText = '${loc['city']}, ${loc['state']}';
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: JobCard(
              job: cardJob,
              onManage: (id) => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ManageApplicantsScreen(
                    jobId: id,
                    jobTitle: cardJob['title'] as String,
                    location: locText,
                    applications: _applications,
                    onUpdateStatus: _updateAppStatus,
                    isSubcontractor: _isSubcontractor,
                    onApplicationsChanged: _loadCompanyData,
                  ),
                ),
              ),
              onEdit: (_) => CompanyPostJobSheet.show(
                context,
                myProfile: _myProfile,
                initialJob: rawJob,
                onJobPosted: _loadCompanyData,
              ),
              onDelete: _isSubcontractor
                  ? (id) => _deleteSubcontractorJobs(
                        jobId: id,
                        jobTitle: cardJob['title']?.toString(),
                      )
                  : null,
              isDeleting:
                  _isDeletingAllJobs ||
                  _deletingJobIds.contains(cardJob['id']?.toString()),
            ),
          );
        }),
    ];
  }

  Widget _hiringFilterButton(String value, String label) {
    final isSelected = _hiringStatusFilter == value;
    final Color activeBg = value == 'closed'
        ? const Color(0xFF374151)
        : (value == 'active'
            ? const Color(0xFF16A34A)
            : AppColors.companyPrimary);

    return GestureDetector(
      onTap: () => setState(() => _hiringStatusFilter = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? activeBg : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hiringTabIndex = _isSubcontractor ? 3 : 2;
    final effectiveTabIndex = _tabIndex.clamp(0, _isSubcontractor ? 4 : 3);

    return Theme(
      data: AppTheme.companyTheme(context),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: effectiveTabIndex == 0
            ? null
            : CompanyAppBar(
                logoUrl:
                    _myProfile?['logoUrl']?.toString() ??
                    _myProfile?['avatarUrl']?.toString() ??
                    _myProfile?['logo']?.toString() ??
                    _myProfile?['avatar']?.toString() ??
                    _myProfile?['profileImage']?.toString() ??
                    _myProfile?['imageUrl']?.toString() ??
                    _myProfile?['image']?.toString() ??
                    (_myProfile?['user'] is Map
                        ? (_myProfile!['user']['avatarUrl'] ??
                                  _myProfile!['user']['avatar'])
                              ?.toString()
                        : null),
                companyName:
                    _myProfile?['name']?.toString() ??
                    _myProfile?['companyName']?.toString() ??
                    _myProfile?['businessName']?.toString(),
                onProfileTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CompanyProfileScreen(),
                  ),
                ).then((_) => _loadCompanyData()),
              ),
        bottomNavigationBar: _isLoading
            ? CompanyBottomNavSkeleton(itemCount: _isSubcontractor ? 5 : 4)
            : Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: Color(0xFFF1F5F9), width: 1.0),
                  ),
                ),
                child: BottomNavigationBar(
                  currentIndex: effectiveTabIndex,
                  onTap: (idx) => setState(() => _tabIndex = idx),
                  selectedItemColor: AppColors.companyPrimary,
                  unselectedItemColor: const Color(0xFF6B7280),
                  selectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 11,
                  ),
                  backgroundColor: Colors.white,
                  elevation: 0,
                  type: BottomNavigationBarType.fixed,
                  items: [
                    const BottomNavigationBarItem(
                      icon: Padding(
                        padding: EdgeInsets.only(bottom: 3),
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedHome01,
                          color: Color(0xFF6B7280),
                          size: 22.0,
                          strokeWidth: 1.8,
                        ),
                      ),
                      activeIcon: Padding(
                        padding: EdgeInsets.only(bottom: 3),
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedHome02,
                          color: AppColors.companyPrimary,
                          size: 22.0,
                          strokeWidth: 2.5,
                        ),
                      ),
                      label: 'Home',
                    ),
                    const BottomNavigationBarItem(
                      icon: Padding(
                        padding: EdgeInsets.only(bottom: 3),
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedBriefcase01,
                          color: Color(0xFF6B7280),
                          size: 22.0,
                          strokeWidth: 1.8,
                        ),
                      ),
                      activeIcon: Padding(
                        padding: EdgeInsets.only(bottom: 3),
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedBriefcase02,
                          color: AppColors.companyPrimary,
                          size: 22.0,
                          strokeWidth: 2.5,
                        ),
                      ),
                      label: 'Work',
                    ),
                    if (_isSubcontractor)
                      const BottomNavigationBarItem(
                        icon: Padding(
                          padding: EdgeInsets.only(bottom: 3),
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedFile01,
                            color: Color(0xFF6B7280),
                            size: 22.0,
                            strokeWidth: 1.8,
                          ),
                        ),
                        activeIcon: Padding(
                          padding: EdgeInsets.only(bottom: 3),
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedFile02,
                            color: AppColors.companyPrimary,
                            size: 22.0,
                            strokeWidth: 2.5,
                          ),
                        ),
                        label: 'Tenders',
                      ),
                    const BottomNavigationBarItem(
                      icon: Padding(
                        padding: EdgeInsets.only(bottom: 3),
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedUserGroup,
                          color: Color(0xFF6B7280),
                          size: 22.0,
                          strokeWidth: 1.8,
                        ),
                      ),
                      activeIcon: Padding(
                        padding: EdgeInsets.only(bottom: 3),
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedUserMultiple,
                          color: AppColors.companyPrimary,
                          size: 22.0,
                          strokeWidth: 2.5,
                        ),
                      ),
                      label: 'Hiring',
                    ),
                    const BottomNavigationBarItem(
                      icon: Padding(
                        padding: EdgeInsets.only(bottom: 3),
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedChat01,
                          color: Color(0xFF6B7280),
                          size: 22.0,
                          strokeWidth: 1.8,
                        ),
                      ),
                      activeIcon: Padding(
                        padding: EdgeInsets.only(bottom: 3),
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedChatting01,
                          color: AppColors.companyPrimary,
                          size: 22.0,
                          strokeWidth: 2.5,
                        ),
                      ),
                      label: 'Chat',
                    ),
                  ],
                ),
              ),
        floatingActionButton: (effectiveTabIndex == hiringTabIndex)
            ? FloatingActionButton(
                onPressed: () => CompanyPostJobSheet.show(
                  context,
                  myProfile: _myProfile,
                  onJobPosted: _loadCompanyData,
                ),
                backgroundColor: AppColors.companyPrimary,
                tooltip: 'Post Job',
                child: const Icon(Icons.add, color: Colors.white, size: 28),
              )
            : null,
        body: SafeArea(
          top: effectiveTabIndex != 0,
          child: _isLoading
              ? CompanyTabLoadingSkeleton(
                  tabIndex: effectiveTabIndex,
                  isSubcontractor: _isSubcontractor,
                )
              : IndexedStack(
                  index: effectiveTabIndex,
                  children: [
                    const FeedScreen(isCompany: true),
                    RefreshIndicator(
                      color: AppColors.companyPrimary,
                      onRefresh: _loadCompanyData,
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          if (!_isCompanyVerified) ...[
                            _companyHeader(textTheme),
                            const SizedBox(height: 16),
                          ],
                          CompanyWorkView(onRefresh: _loadCompanyData),
                        ],
                      ),
                    ),
                    if (_isSubcontractor)
                      RefreshIndicator(
                        color: AppColors.companyPrimary,
                        onRefresh: _loadCompanyData,
                        child: ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            if (!_isCompanyVerified) ...[
                              _companyHeader(textTheme),
                              const SizedBox(height: 16),
                            ],
                            SubcontractorTendersView(
                              onRefresh: _loadCompanyData,
                              onPostJob: () => CompanyPostJobSheet.show(
                                context,
                                myProfile: _myProfile,
                                onJobPosted: _loadCompanyData,
                              ),
                            ),
                          ],
                        ),
                      ),
                    RefreshIndicator(
                      color: AppColors.companyPrimary,
                      onRefresh: _loadCompanyData,
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          if (!_isCompanyVerified) ...[
                            _companyHeader(textTheme),
                            const SizedBox(height: 16),
                          ],
                          if (_companyJobs.isEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 48,
                                horizontal: 20,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.work_outline_rounded,
                                    size: 48,
                                    color: AppColors.textMuted,
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'No Job Postings Yet',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.dark,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Tap + to post a job requirement and review applicants here.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ..._buildHiringContent(),
                        ],
                      ),
                    ),
                    RefreshIndicator(
                      color: AppColors.companyPrimary,
                      onRefresh: _loadCompanyData,
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          if (!_isCompanyVerified) ...[
                            _companyHeader(textTheme),
                            const SizedBox(height: 16),
                          ],
                          CompanyChatsView(
                            companyConversations: _companyConversations,
                            companyUserId: _myProfile?['id']?.toString(),
                            onRefresh: _loadCompanyData,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
