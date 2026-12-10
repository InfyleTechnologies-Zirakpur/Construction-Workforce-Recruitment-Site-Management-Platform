import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/dialogs/app_confirm_dialog.dart';
import '../../../core/widgets/skeleton/smart_skeleton.dart';
import '../../../features/repositories/company_repository.dart';
import 'company_home_skeleton.dart';
import 'subcontractor_apply_sheet.dart';
import 'tender_hire_workers_sheet.dart';
import 'work_post_details_sheet.dart';

/// Dedicated "Tenders" hub for Subcontractor role.
///
/// Consolidates:
/// - Awarded Tenders (`GET /tenders/awarded`) with unmasked site & company contact details
/// - Applied, Shortlisted, Rejected & Withdrawn Applications (`GET /tenders/applications/mine`)
/// - Full Tender Directory (`GET /tenders`)
class SubcontractorTendersView extends StatefulWidget {
  final VoidCallback? onRefresh;
  final VoidCallback? onPostJob;

  const SubcontractorTendersView({
    super.key,
    this.onRefresh,
    this.onPostJob,
  });

  @override
  State<SubcontractorTendersView> createState() =>
      _SubcontractorTendersViewState();
}

class _TenderEntry {
  final String keyId;
  final String tenderId;
  final String? applicationId;
  final String bucket; // awarded | pending | shortlisted | rejected | withdrawn | open
  final String rawStatus;
  final Map<String, dynamic> tender;
  final Map<String, dynamic>? application;

  const _TenderEntry({
    required this.keyId,
    required this.tenderId,
    required this.applicationId,
    required this.bucket,
    required this.rawStatus,
    required this.tender,
    required this.application,
  });

  String get title =>
      (tender['title'] ?? application?['tenderTitle'] ?? 'Tender Package')
          .toString();

  String get description => (tender['description'] ?? '').toString();

  Map<String, dynamic> get company {
    if (tender['company'] is Map) {
      return Map<String, dynamic>.from(tender['company'] as Map);
    }
    if (application?['company'] is Map) {
      return Map<String, dynamic>.from(application!['company'] as Map);
    }
    final name = application?['companyName']?.toString();
    return {
      if (name != null && name.isNotEmpty) 'name': name,
    };
  }

  Map<String, dynamic> get site {
    if (tender['site'] is Map) {
      return Map<String, dynamic>.from(tender['site'] as Map);
    }
    if (application?['site'] is Map) {
      return Map<String, dynamic>.from(application!['site'] as Map);
    }
    final city = application?['city']?.toString();
    return {
      if (city != null && city.isNotEmpty) 'city': city,
    };
  }

  List<Map<String, dynamic>> get roles {
    final raw = tender['roles'] ?? application?['roles'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  List<String> get requiredDocuments {
    final raw = tender['requiredDocuments'];
    if (raw is! List) return const [];
    return raw
        .map((e) => e.toString().trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  num? get quotedAmount => _parseNum(
    application?['quotedAmount'] ??
        application?['bidAmount'] ??
        application?['amount'] ??
        tender['awardedAmount'],
  );

  num? get budgetMin => _parseNum(tender['budgetMin']);
  num? get budgetMax => _parseNum(tender['budgetMax']);

  String get remarks => (application?['reviewRemarks'] ??
          application?['rejectionReason'] ??
          application?['remark'] ??
          application?['reason'] ??
          application?['withdrawnReason'] ??
          '')
      .toString()
      .trim();

  static num? _parseNum(dynamic val) {
    if (val == null) return null;
    if (val is num) return val;
    return num.tryParse(val.toString());
  }
}

class _SubcontractorTendersViewState extends State<SubcontractorTendersView> {
  final _repo = CompanyRepository();
  final _searchCtrl = TextEditingController();

  bool _isLoading = true;
  String? _loadError;
  String _activeFilter = 'all'; // all | awarded | applied | shortlisted | rejected | withdrawn | browse
  String _searchQuery = '';
  String? _withdrawingAppId;

  List<Map<String, dynamic>> _awardedTenders = [];
  List<Map<String, dynamic>> _myApplications = [];
  List<Map<String, dynamic>> _allTenders = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final results = await Future.wait([
        _repo.getAwardedTenders().catchError((_) => <Map<String, dynamic>>[]),
        _repo.getMyTenderApplications().catchError((_) => <Map<String, dynamic>>[]),
        _repo.getWorkPosts(limit: 50).catchError((_) => <Map<String, dynamic>>[]),
      ]);

      if (!mounted) return;
      setState(() {
        _awardedTenders = results[0];
        _myApplications = results[1];
        _allTenders = results[2];
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _isLoading = false;
      });
    }
  }

  static String _normalizeBucket(String rawStatus) {
    final s = rawStatus.trim().toLowerCase();
    if (s == 'awarded' || s == 'accepted' || s == 'hired' || s == 'won') {
      return 'awarded';
    }
    if (s == 'shortlisted') return 'shortlisted';
    if (s == 'rejected' || s == 'declined') return 'rejected';
    if (s == 'withdrawn' || s == 'cancelled' || s == 'canceled') {
      return 'withdrawn';
    }
    if (s == 'open') return 'open';
    return 'pending';
  }

  List<_TenderEntry> _buildEntries() {
    final byTenderId = <String, Map<String, dynamic>>{};
    for (final t in _allTenders) {
      final id = (t['id'] ?? t['_id'])?.toString().trim() ?? '';
      if (id.isNotEmpty) byTenderId[id] = t;
    }
    for (final t in _awardedTenders) {
      final id = (t['id'] ?? t['_id'])?.toString().trim() ?? '';
      if (id.isNotEmpty) {
        byTenderId[id] = {...?byTenderId[id], ...t};
      }
    }

    final entries = <_TenderEntry>[];
    final seenAwardedTenderIds = <String>{};

    // 1. Add all subcontractor applications (preserving pending, shortlisted, awarded, rejected, withdrawn)
    for (final app in _myApplications) {
      final rawTender = app['tender'] ?? app['workPost'];
      final embeddedTender = rawTender is Map
          ? Map<String, dynamic>.from(rawTender)
          : <String, dynamic>{};
      final tenderId = (app['tenderId'] ??
              app['workId'] ??
              embeddedTender['id'] ??
              embeddedTender['_id'] ??
              '')
          .toString()
          .trim();
      final appId = (app['id'] ?? app['_id'] ?? '').toString().trim();
      final rawStatus = (app['status'] ?? 'pending').toString().trim();
      final bucket = _normalizeBucket(rawStatus);

      final mergedTender = <String, dynamic>{
        ...?byTenderId[tenderId],
        ...embeddedTender,
        if (tenderId.isNotEmpty) 'id': tenderId,
      };
      if ((mergedTender['title'] ?? '').toString().isEmpty &&
          (app['tenderTitle'] ?? '').toString().isNotEmpty) {
        mergedTender['title'] = app['tenderTitle'];
      }
      if (bucket == 'awarded' && tenderId.isNotEmpty) {
        seenAwardedTenderIds.add(tenderId);
      }

      entries.add(
        _TenderEntry(
          keyId: appId.isNotEmpty ? 'app_$appId' : 'tnd_$tenderId',
          tenderId: tenderId,
          applicationId: appId.isEmpty ? null : appId,
          bucket: bucket,
          rawStatus: rawStatus,
          tender: mergedTender,
          application: app,
        ),
      );
    }

    // 2. Add awarded tenders from GET /tenders/awarded that weren't already covered by an awarded application
    for (final t in _awardedTenders) {
      final tenderId = (t['id'] ?? t['_id'] ?? '').toString().trim();
      if (tenderId.isNotEmpty && seenAwardedTenderIds.contains(tenderId)) {
        continue;
      }
      final appId = t['awardedApplicationId']?.toString().trim();
      final existingAppIdx = entries.indexWhere(
        (e) =>
            (tenderId.isNotEmpty && e.tenderId == tenderId) ||
            (appId != null && appId.isNotEmpty && e.applicationId == appId),
      );
      if (existingAppIdx != -1) {
        final prev = entries[existingAppIdx];
        entries[existingAppIdx] = _TenderEntry(
          keyId: prev.keyId,
          tenderId: tenderId.isNotEmpty ? tenderId : prev.tenderId,
          applicationId: prev.applicationId ?? appId,
          bucket: 'awarded',
          rawStatus: 'awarded',
          tender: {...prev.tender, ...t},
          application: prev.application,
        );
      } else {
        entries.add(
          _TenderEntry(
            keyId: 'awarded_$tenderId',
            tenderId: tenderId,
            applicationId: appId,
            bucket: 'awarded',
            rawStatus: (t['status'] ?? 'awarded').toString(),
            tender: t,
            application: null,
          ),
        );
      }
    }

    return entries;
  }

  List<_TenderEntry> _buildAllTenderBrowseEntries(
    List<_TenderEntry> myEntries,
  ) {
    final myByTenderId = <String, _TenderEntry>{};
    for (final e in myEntries) {
      if (e.tenderId.isNotEmpty && !myByTenderId.containsKey(e.tenderId)) {
        myByTenderId[e.tenderId] = e;
      }
    }

    final result = <_TenderEntry>[];
    final addedIds = <String>{};

    for (final t in _allTenders) {
      final id = (t['id'] ?? t['_id'] ?? '').toString().trim();
      if (id.isNotEmpty) addedIds.add(id);
      final linked = myByTenderId[id];
      final rawStatus = linked?.rawStatus ??
          ((t['hasApplied'] == true) ? 'applied' : (t['status'] ?? 'open').toString());
      final bucket = linked?.bucket ??
          ((t['hasApplied'] == true) ? 'pending' : _normalizeBucket(rawStatus));

      result.add(
        _TenderEntry(
          keyId: 'browse_$id',
          tenderId: id,
          applicationId: linked?.applicationId ?? t['awardedApplicationId']?.toString(),
          bucket: bucket,
          rawStatus: rawStatus,
          tender: linked != null ? {...t, ...linked.tender} : t,
          application: linked?.application,
        ),
      );
    }

    for (final e in myEntries) {
      if (e.tenderId.isEmpty || !addedIds.contains(e.tenderId)) {
        result.add(e);
      }
    }

    return result;
  }

  Future<void> _withdrawApplication(_TenderEntry entry) async {
    final appId = entry.applicationId;
    if (appId == null || appId.isEmpty || _withdrawingAppId != null) return;

    final confirm = await AppConfirmDialog.show(
      context,
      title: 'Withdraw Bid Proposal?',
      message:
          'Are you sure you want to withdraw your application for "${entry.title}"? This action cannot be undone.',
      confirmLabel: 'Withdraw',
      cancelLabel: 'Keep Bid',
      icon: Icons.undo_rounded,
      isDestructive: true,
      isCompany: true,
    );
    if (!confirm || !mounted) return;

    setState(() => _withdrawingAppId = appId);
    try {
      await _repo.withdrawTenderApplication(appId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tender application withdrawn.'),
          backgroundColor: Color(0xFF475569),
        ),
      );
      await _loadData();
      widget.onRefresh?.call();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not withdraw application: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _withdrawingAppId = null);
    }
  }

  Future<void> _openEntryDetails(_TenderEntry entry) async {
    Map<String, dynamic> fullTender = Map<String, dynamic>.from(entry.tender);
    final needFetch = entry.tenderId.isNotEmpty &&
        (entry.description.isEmpty || entry.roles.isEmpty);
    if (needFetch) {
      try {
        final fetched = await _repo.getTenderById(entry.tenderId);
        if (fetched.isNotEmpty) {
          fullTender = {...fetched, ...fullTender};
          if ((fullTender['description'] ?? '').toString().isEmpty) {
            fullTender['description'] = fetched['description'];
          }
          if ((fullTender['roles'] as List?)?.isEmpty ?? true) {
            fullTender['roles'] = fetched['roles'];
          }
          if (fullTender['site'] is! Map && fetched['site'] is Map) {
            fullTender['site'] = fetched['site'];
          }
          if (fullTender['company'] is! Map && fetched['company'] is Map) {
            fullTender['company'] = fetched['company'];
          }
        }
      } catch (_) {}
    }

    if (!mounted) return;
    _showTenderDetailSheet(entry, fullTender);
  }

  void _showTenderDetailSheet(
    _TenderEntry entry,
    Map<String, dynamic> tender,
  ) {
    final site = tender['site'] is Map
        ? Map<String, dynamic>.from(tender['site'] as Map)
        : entry.site;
    final company = tender['company'] is Map
        ? Map<String, dynamic>.from(tender['company'] as Map)
        : entry.company;
    final roles = (tender['roles'] is List)
        ? (tender['roles'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : entry.roles;
    final docs = (tender['requiredDocuments'] is List)
        ? (tender['requiredDocuments'] as List)
            .map((e) => e.toString().trim())
            .where((s) => s.isNotEmpty)
            .toList()
        : entry.requiredDocuments;

    final badge = _statusStyle(entry.bucket, entry.rawStatus);
    final siteLocation = [
      site['address']?.toString() ?? '',
      site['city']?.toString() ?? '',
      site['state']?.toString() ?? '',
    ].where((s) => s.trim().isNotEmpty).join(', ');
    final phone = (company['contactPhone'] ?? company['phone'] ?? '').toString().trim();
    final email = (company['contactEmail'] ?? company['email'] ?? '').toString().trim();
    final contactPerson = (company['contactPerson'] ?? '').toString().trim();
    final quote = entry.quotedAmount;
    final bMin = _TenderEntry._parseNum(tender['budgetMin']);
    final bMax = _TenderEntry._parseNum(tender['budgetMax']);
    final canWithdraw = entry.applicationId != null &&
        (entry.bucket == 'pending' || entry.bucket == 'shortlisted');
    final canApply = entry.bucket == 'open' && tender['hasApplied'] != true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.88,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD0D5DD),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Flexible(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                shrinkWrap: true,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: badge.bg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(badge.icon, size: 14, color: badge.fg),
                            const SizedBox(width: 5),
                            Text(
                              badge.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: badge.fg,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      if (tender['durationDays'] != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${tender['durationDays']} Days',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.dark,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    (tender['title'] ?? entry.title).toString(),
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.dark,
                    ),
                  ),
                  if ((tender['description'] ?? '').toString().trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      tender['description'].toString(),
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],

                  if (entry.remarks.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: entry.bucket == 'rejected'
                            ? const Color(0xFFFEF2F2)
                            : const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: entry.bucket == 'rejected'
                              ? const Color(0xFFFECACA)
                              : const Color(0xFFFDE68A),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            entry.bucket == 'rejected'
                                ? Icons.info_outline_rounded
                                : Icons.rate_review_outlined,
                            size: 18,
                            color: entry.bucket == 'rejected'
                                ? const Color(0xFFB91C1C)
                                : const Color(0xFFB45309),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.bucket == 'rejected'
                                      ? 'Rejection Remarks'
                                      : 'Reviewer Note',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: entry.bucket == 'rejected'
                                        ? const Color(0xFFB91C1C)
                                        : const Color(0xFFB45309),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  entry.remarks,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.dark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        _detailRow(
                          Icons.business_rounded,
                          'Client Company',
                          (company['name'] ?? 'Client Company').toString(),
                          trailing: company['verified'] == true ||
                                  company['isVerified'] == true
                              ? const Icon(
                                  Icons.verified_rounded,
                                  size: 16,
                                  color: Color(0xFF16A34A),
                                )
                              : null,
                        ),
                        if (contactPerson.isNotEmpty) ...[
                          const Divider(height: 16, color: AppColors.border),
                          _detailRow(
                            Icons.person_outline_rounded,
                            'Contact Person',
                            contactPerson,
                          ),
                        ],
                        if (phone.isNotEmpty) ...[
                          const Divider(height: 16, color: AppColors.border),
                          _copyRow(
                            Icons.phone_outlined,
                            'Phone',
                            phone,
                          ),
                        ],
                        if (email.isNotEmpty) ...[
                          const Divider(height: 16, color: AppColors.border),
                          _copyRow(
                            Icons.email_outlined,
                            'Email',
                            email,
                          ),
                        ],
                        const Divider(height: 16, color: AppColors.border),
                        _detailRow(
                          Icons.location_on_outlined,
                          site['name']?.toString() ?? 'Project Site',
                          siteLocation.isNotEmpty ? siteLocation : 'Location TBD',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.companyPrimaryLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.companyBorder),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _metricCol(
                                'Tender Budget',
                                (bMin != null && bMax != null)
                                    ? '${_formatBudget(bMin)} - ${_formatBudget(bMax)}'
                                    : (bMin != null ? _formatBudget(bMin) : 'TBD'),
                              ),
                            ),
                            if (quote != null)
                              Expanded(
                                child: _metricCol(
                                  entry.bucket == 'awarded'
                                      ? 'Awarded Value'
                                      : 'Your Bid Quote',
                                  _formatBudget(quote),
                                ),
                              ),
                          ],
                        ),
                        const Divider(height: 18, color: AppColors.companyBorder),
                        Row(
                          children: [
                            Expanded(
                              child: _metricCol(
                                'Start Date',
                                _formatDate(tender['startDate']),
                              ),
                            ),
                            Expanded(
                              child: _metricCol(
                                'End Date',
                                _formatDate(tender['endDate']),
                              ),
                            ),
                            Expanded(
                              child: _metricCol(
                                'Deadline',
                                _formatDate(tender['applicationDeadline']),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  if (roles.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Required Trades & Rates',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...roles.map((r) {
                      final trade = (r['trade'] ?? 'Worker').toString();
                      final count = r['workersRequired'] ?? 0;
                      final wage = r['wagePerDay'] ?? 0;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.engineering_outlined,
                              size: 18,
                              color: AppColors.companyPrimaryDark,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                trade,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.dark,
                                ),
                              ),
                            ),
                            Text(
                              // '$count workers • ₹$wage/day',
                              '$count workers',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.companyPrimaryDark,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],

                  if (entry.application != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Submitted Proposal Summary',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.dark,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (entry.application!['proposedDurationDays'] != null)
                            _detailRow(
                              Icons.schedule_rounded,
                              'Proposed Duration',
                              '${entry.application!['proposedDurationDays']} days',
                            ),
                          if (entry.application!['workersAvailable'] != null) ...[
                            const SizedBox(height: 6),
                            _detailRow(
                              Icons.groups_outlined,
                              'Workers Committed',
                              '${entry.application!['workersAvailable']}',
                            ),
                          ],
                          if ((entry.application!['coverNote'] ?? '')
                              .toString()
                              .trim()
                              .isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              entry.application!['coverNote'].toString(),
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ],
                          if (entry.application!['submittedAt'] != null ||
                              entry.application!['createdAt'] != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Submitted: ${_formatDate(entry.application!['submittedAt'] ?? entry.application!['createdAt'])}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  if (docs.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Required Documents',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: docs
                          .map(
                            (d) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                d,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.dark,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],

                  const SizedBox(height: 18),
                  if (entry.bucket == 'awarded')
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          TenderHireWorkersSheet.show(
                            context,
                            tender: tender,
                            onJobPosted: () {
                              _loadData();
                              widget.onRefresh?.call();
                            },
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.companyPrimary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.add_business_rounded, size: 18),
                        label: const Text(
                          'Post Manpower Job for Site',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    )
                  else if (canWithdraw)
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _withdrawApplication(entry);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: const BorderSide(color: AppColors.error),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.undo_rounded, size: 18),
                        label: const Text(
                          'Withdraw Application',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    )
                  else if (canApply)
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          SubcontractorApplySheet.show(
                            context,
                            workPost: tender,
                            onApplied: (_) {
                              _loadData();
                              widget.onRefresh?.call();
                            },
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.companyPrimary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: const Text(
                          'Apply / Submit Bid',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(
    IconData icon,
    String label,
    String value, {
    Widget? trailing,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.dark,
                ),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }

  Widget _copyRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.dark,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: const Icon(
            Icons.copy_rounded,
            size: 16,
            color: AppColors.companyPrimaryDark,
          ),
          tooltip: 'Copy $label',
          onPressed: () {
            Clipboard.setData(ClipboardData(text: value));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('$label copied to clipboard'),
                duration: const Duration(seconds: 2),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _metricCol(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.companyTagText,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: AppColors.dark,
          ),
        ),
      ],
    );
  }

  String _formatBudget(num amount) {
    if (amount >= 10000000) {
      final cr = amount / 10000000;
      return '₹${cr.toStringAsFixed(cr % 1 == 0 ? 0 : 2)} Cr';
    }
    if (amount >= 100000) {
      final l = amount / 100000;
      return '₹${l.toStringAsFixed(l % 1 == 0 ? 0 : 1)}L';
    }
    if (amount >= 1000) {
      return '₹${(amount / 1000).toStringAsFixed(0)}k';
    }
    return '₹$amount';
  }

  String _formatDate(dynamic raw) {
    if (raw == null || raw.toString().trim().isEmpty) return 'TBD';
    final d = DateTime.tryParse(raw.toString());
    if (d == null) return raw.toString();
    final local = d.toLocal();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  ({String label, Color bg, Color fg, IconData icon}) _statusStyle(
    String bucket,
    String rawStatus,
  ) {
    switch (bucket) {
      case 'awarded':
        return (
          label: 'Awarded',
          bg: const Color(0xFFECFDF5),
          fg: const Color(0xFF047857),
          icon: Icons.emoji_events_rounded,
        );
      case 'shortlisted':
        return (
          label: 'Shortlisted',
          bg: const Color(0xFFEFF6FF),
          fg: const Color(0xFF1D4ED8),
          icon: Icons.star_rounded,
        );
      case 'rejected':
        return (
          label: 'Rejected',
          bg: const Color(0xFFFEF2F2),
          fg: const Color(0xFFB91C1C),
          icon: Icons.cancel_outlined,
        );
      case 'withdrawn':
        return (
          label: 'Withdrawn',
          bg: const Color(0xFFF1F5F9),
          fg: const Color(0xFF475569),
          icon: Icons.undo_rounded,
        );
      case 'open':
        return (
          label: rawStatus.toLowerCase() == 'open' ? 'Open for Bids' : rawStatus,
          bg: AppColors.companyTagBackground,
          fg: AppColors.companyTagText,
          icon: Icons.gavel_rounded,
        );
      default:
        return (
          label: 'Applied',
          bg: const Color(0xFFFFFBEB),
          fg: const Color(0xFFB45309),
          icon: Icons.hourglass_top_rounded,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return SmartSkeleton.custom(
        enabled: true,
        itemCount: 1,
        spacing: 0,
        itemBuilder: (_, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Bone(
              width: double.infinity,
              height: 46,
              borderRadius: BorderRadius.circular(12),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Bone(width: 82, height: 64, borderRadius: BorderRadius.circular(12)),
                const SizedBox(width: 8),
                Bone(width: 82, height: 64, borderRadius: BorderRadius.circular(12)),
                const SizedBox(width: 8),
                Bone(width: 82, height: 64, borderRadius: BorderRadius.circular(12)),
                const SizedBox(width: 8),
                Bone(width: 82, height: 64, borderRadius: BorderRadius.circular(12)),
              ],
            ),
            const SizedBox(height: 16),
            const WorkPostCardSkeleton(),
            const WorkPostCardSkeleton(),
          ],
        ),
      );
    }

    final myEntries = _buildEntries();
    final browseEntries = _buildAllTenderBrowseEntries(myEntries);

    final awardedCount = myEntries.where((e) => e.bucket == 'awarded').length;
    final pendingCount = myEntries.where((e) => e.bucket == 'pending').length;
    final shortlistedCount =
        myEntries.where((e) => e.bucket == 'shortlisted').length;
    final appliedActiveCount = pendingCount + shortlistedCount;
    final rejectedCount = myEntries.where((e) => e.bucket == 'rejected').length;
    final withdrawnCount = myEntries.where((e) => e.bucket == 'withdrawn').length;

    final sourceList = _activeFilter == 'browse' ? browseEntries : myEntries;
    final query = _searchQuery.trim().toLowerCase();

    final filtered = sourceList.where((e) {
      if (_activeFilter == 'awarded' && e.bucket != 'awarded') return false;
      if (_activeFilter == 'applied' &&
          e.bucket != 'pending' &&
          e.bucket != 'shortlisted') {
        return false;
      }
      if (_activeFilter == 'shortlisted' && e.bucket != 'shortlisted') {
        return false;
      }
      if (_activeFilter == 'rejected' && e.bucket != 'rejected') return false;
      if (_activeFilter == 'withdrawn' && e.bucket != 'withdrawn') return false;

      if (query.isEmpty) return true;

      final roleText = e.roles
          .map((r) => '${r['trade'] ?? ''} ${r['wagePerDay'] ?? ''}')
          .join(' ')
          .toLowerCase();
      final siteText =
          '${e.site['name'] ?? ''} ${e.site['address'] ?? ''} ${e.site['city'] ?? ''} ${e.site['state'] ?? ''}'
              .toLowerCase();
      final companyText = (e.company['name'] ?? '').toString().toLowerCase();
      return e.title.toLowerCase().contains(query) ||
          e.description.toLowerCase().contains(query) ||
          siteText.contains(query) ||
          companyText.contains(query) ||
          roleText.contains(query) ||
          e.remarks.toLowerCase().contains(query);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // KPI Summary Bar
        Row(
          children: [
            _kpiTile(
              'Awarded',
              awardedCount,
              const Color(0xFF047857),
              const Color(0xFFECFDF5),
              'awarded',
            ),
            const SizedBox(width: 8),
            _kpiTile(
              'Applied',
              appliedActiveCount,
              const Color(0xFFB45309),
              const Color(0xFFFFFBEB),
              'applied',
            ),
            const SizedBox(width: 8),
            _kpiTile(
              'Rejected',
              rejectedCount,
              const Color(0xFFB91C1C),
              const Color(0xFFFEF2F2),
              'rejected',
            ),
            const SizedBox(width: 8),
            _kpiTile(
              'Withdrawn',
              withdrawnCount,
              const Color(0xFF475569),
              const Color(0xFFF1F5F9),
              'withdrawn',
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Search Box
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: TextField(
            controller: _searchCtrl,
            textInputAction: TextInputAction.search,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Search awarded, applied, rejected tenders, site or company...',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.textSecondary,
                size: 20,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.clear,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _searchQuery = '');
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

        // Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _filterChip('all', 'All (${myEntries.length})'),
              const SizedBox(width: 8),
              _filterChip('awarded', 'Awarded ($awardedCount)'),
              const SizedBox(width: 8),
              _filterChip('applied', 'Applied ($appliedActiveCount)'),
              const SizedBox(width: 8),
              _filterChip('shortlisted', 'Shortlisted ($shortlistedCount)'),
              const SizedBox(width: 8),
              _filterChip('rejected', 'Rejected ($rejectedCount)'),
              const SizedBox(width: 8),
              _filterChip('withdrawn', 'Withdrawn ($withdrawnCount)'),
              const SizedBox(width: 8),
              _filterChip('browse', 'All Tenders (${browseEntries.length})'),
            ],
          ),
        ),
        const SizedBox(height: 14),

        if (_loadError != null)
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: Color(0xFFB91C1C)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _loadError!,
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFFB91C1C)),
                  ),
                ),
                TextButton(
                  onPressed: _loadData,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),

        if (filtered.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF1F5F9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.assignment_outlined,
                    size: 34,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _activeFilter == 'all'
                      ? 'No Tender Activity Yet'
                      : 'No ${_activeFilter[0].toUpperCase()}${_activeFilter.substring(1)} Tenders',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.dark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tenders you apply to, win, or withdraw will appear here with full status tracking.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (_activeFilter != 'browse') ...[
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => setState(() => _activeFilter = 'browse'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.companyPrimaryDark,
                      side: const BorderSide(color: AppColors.companyPrimary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('Browse All Tenders'),
                  ),
                ],
              ],
            ),
          )
        else
          ...filtered.map(_buildTenderCard),
      ],
    );
  }

  Widget _kpiTile(
    String label,
    int count,
    Color fg,
    Color bg,
    String filterKey,
  ) {
    final selected = _activeFilter == filterKey;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _activeFilter = selected ? 'all' : filterKey;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? bg : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? fg : AppColors.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected ? fg : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChip(String key, String label) {
    final isSelected = _activeFilter == key;
    return InkWell(
      onTap: () => setState(() => _activeFilter = key),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.companyPrimary : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.companyPrimary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildTenderCard(_TenderEntry entry) {
    final badge = _statusStyle(entry.bucket, entry.rawStatus);
    final site = entry.site;
    final company = entry.company;
    final companyName = (company['name'] ?? 'Client Company').toString();
    final isVerified =
        company['verified'] == true || company['isVerified'] == true;
    final phone = (company['contactPhone'] ?? company['phone'] ?? '')
        .toString()
        .trim();
    final email = (company['contactEmail'] ?? company['email'] ?? '')
        .toString()
        .trim();
    final siteLine = [
      site['name']?.toString() ?? '',
      site['address']?.toString() ?? '',
      site['city']?.toString() ?? '',
      site['state']?.toString() ?? '',
    ].where((s) => s.trim().isNotEmpty).join(', ');
    final bMin = entry.budgetMin;
    final bMax = entry.budgetMax;
    final quote = entry.quotedAmount;
    final canWithdraw = entry.applicationId != null &&
        (entry.bucket == 'pending' || entry.bucket == 'shortlisted');
    final isWithdrawing = _withdrawingAppId != null &&
        _withdrawingAppId == entry.applicationId;
    final canApply =
        entry.bucket == 'open' && entry.tender['hasApplied'] != true;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: entry.bucket == 'awarded'
              ? const Color(0xFFA7F3D0)
              : (entry.bucket == 'rejected'
                  ? const Color(0xFFFECACA)
                  : AppColors.border),
        ),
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
          onTap: () => _openEntryDetails(entry),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: Company + Status Badge
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: badge.bg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(badge.icon, size: 19, color: badge.fg),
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
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.dark,
                                  ),
                                ),
                              ),
                              if (isVerified) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 14,
                                  color: Color(0xFF16A34A),
                                ),
                              ],
                            ],
                          ),
                          if (siteLine.isNotEmpty)
                            Text(
                              siteLine,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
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
                        color: badge.bg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        badge.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: badge.fg,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Tender Title & Description
                Text(
                  entry.title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.dark,
                  ),
                ),
                if (entry.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    entry.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
                const SizedBox(height: 10),

                // Financials + Dates Highlight Strip
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              quote != null
                                  ? (entry.bucket == 'awarded'
                                      ? 'Awarded Amount'
                                      : 'Your Bid')
                                  : 'Budget Range',
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              quote != null
                                  ? _formatBudget(quote)
                                  : ((bMin != null && bMax != null)
                                      ? '${_formatBudget(bMin)} - ${_formatBudget(bMax)}'
                                      : (bMin != null
                                          ? _formatBudget(bMin)
                                          : 'TBD')),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.dark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (entry.tender['durationDays'] != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'Duration',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                '${entry.tender['durationDays']}d',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.dark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            entry.bucket == 'awarded'
                                ? 'Start Date'
                                : (entry.application != null
                                    ? 'Applied On'
                                    : 'Deadline'),
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            _formatDate(
                              entry.bucket == 'awarded'
                                  ? entry.tender['startDate']
                                  : (entry.application?['submittedAt'] ??
                                      entry.application?['createdAt'] ??
                                      entry.tender['applicationDeadline']),
                            ),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.dark,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Roles chips
                if (entry.roles.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: entry.roles.take(3).map((r) {
                      final trade = (r['trade'] ?? 'Trade').toString();
                      final count = r['workersRequired'] ?? 0;
                      final wage = r['wagePerDay'] ?? 0;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.companyTagBackground,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.companyTagBorder),
                        ),
                        child: Text(
                          // '$trade • $count @ ₹$wage/d',
                          '$trade • $count',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.companyTagText,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],

                // Awarded contact strip (unmasked phone & email)
                if (entry.bucket == 'awarded' &&
                    (phone.isNotEmpty || email.isNotEmpty)) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        if (phone.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.phone_rounded,
                                size: 14,
                                color: Color(0xFF047857),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                phone,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF047857),
                                ),
                              ),
                            ],
                          ),
                        if (email.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.email_outlined,
                                size: 14,
                                color: Color(0xFF047857),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                email,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF047857),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],

                // Rejection / Review Remarks
                if (entry.remarks.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: entry.bucket == 'rejected'
                          ? const Color(0xFFFEF2F2)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Note: ${entry.remarks}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: entry.bucket == 'rejected'
                            ? const Color(0xFFB91C1C)
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],

                const Divider(height: 20, color: AppColors.border),

                // Footer Actions
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () => _openEntryDetails(entry),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.dark,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.visibility_outlined, size: 16),
                      label: const Text(
                        'View Details',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (canWithdraw)
                      OutlinedButton(
                        onPressed: isWithdrawing
                            ? null
                            : () => _withdrawApplication(entry),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: const BorderSide(color: AppColors.error),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: isWithdrawing
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Withdraw',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      )
                    else if (entry.bucket == 'awarded')
                      ElevatedButton.icon(
                        onPressed: () => TenderHireWorkersSheet.show(
                          context,
                          tender: entry.tender,
                          onJobPosted: () {
                            _loadData();
                            widget.onRefresh?.call();
                          },
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.companyPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        icon: const Icon(Icons.add, size: 15),
                        label: const Text(
                          'Hire Workers',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    else if (canApply)
                      ElevatedButton(
                        onPressed: () {
                          WorkPostDetailsSheet.show(
                            context,
                            workPost: entry.tender,
                            onApplied: (_) {
                              _loadData();
                              widget.onRefresh?.call();
                            },
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.companyPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Apply',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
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
