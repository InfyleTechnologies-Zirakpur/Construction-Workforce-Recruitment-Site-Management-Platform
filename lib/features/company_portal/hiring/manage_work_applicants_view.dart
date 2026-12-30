import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/dialogs/delete_reason_dialog.dart';
import '../../../core/widgets/portal_widgets.dart';
import '../../../core/widgets/skeleton/company_portal_skeletons.dart';
import 'hiring_controller.dart';
import 'hiring_post_card.dart';
import 'hiring_repository.dart';

/// Unified Manage Applicants view modeled on [ManageApplicantsScreen], shared by
/// both Jobs (`_buildJobsTab`) and Subcontract Work (`_buildSubcontractTab`) in
/// [HiringView].
class ManageHiringApplicantsView extends StatefulWidget {
  final String itemId;
  final String title;
  final String? badge;
  final String subtitle;
  final String description;
  final bool initiallyClosed;
  final String closeActionLabel;
  final String chatKeyPrefix;
  final String chatSeed;
  final bool showQuoteAsBid;
  final List<Map<String, dynamic>> Function() getApplications;
  final Future<void> Function() onToggleStatus;
  final Future<void> Function(String appId, String nextStatus) onStatusChange;
  final Future<void> Function(String appId) onDeleteOne;
  final Future<void> Function(List<String> appIds) onBulkDelete;

  const ManageHiringApplicantsView({
    super.key,
    required this.itemId,
    required this.title,
    this.badge,
    required this.subtitle,
    required this.description,
    required this.initiallyClosed,
    this.closeActionLabel = 'Close post',
    required this.chatKeyPrefix,
    required this.chatSeed,
    this.showQuoteAsBid = false,
    required this.getApplications,
    required this.onToggleStatus,
    required this.onStatusChange,
    required this.onDeleteOne,
    required this.onBulkDelete,
  });

  @override
  State<ManageHiringApplicantsView> createState() =>
      _ManageHiringApplicantsViewState();
}

class _ManageHiringApplicantsViewState
    extends State<ManageHiringApplicantsView> {
  static const _dark = AppColors.dark;
  static const _grey = AppColors.textSecondary;
  static const _border = AppColors.border;
  static const _bg = AppColors.background;

  final _ctrl = Get.find<HiringController>();
  final _searchCtrl = TextEditingController();
  final _repo = HiringRepository();
  final Set<String> _selectedIds = {};

  String _query = '';
  String? _filter; // applied | shortlisted | hired | rejected | null (all)
  bool _isRemoving = false;
  bool _descExpanded = false;
  late bool _isClosed;

  @override
  void initState() {
    super.initState();
    _isClosed = widget.initiallyClosed;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _appId(Map<String, dynamic> a) =>
      (a['id'] ?? a['_id'] ?? '').toString();

  Map<String, dynamic> _person(Map<String, dynamic> a) {
    final nested = a['applicant'] ?? a['user'] ?? a['worker'];
    return nested is Map ? Map<String, dynamic>.from(nested) : a;
  }

  String _name(Map<String, dynamic> a) {
    final p = _person(a);
    return (p['name'] ?? p['fullName'] ?? a['name'] ?? 'Applicant')
        .toString();
  }

  String _company(Map<String, dynamic> a) {
    final p = _person(a);
    return (a['company'] ??
            p['currentCompany'] ??
            p['company'] ??
            a['headline'] ??
            '')
        .toString();
  }

  String _email(Map<String, dynamic> a) {
    final p = _person(a);
    return (p['email'] ?? a['email'] ?? '').toString();
  }

  String _phone(Map<String, dynamic> a) {
    final p = _person(a);
    return (p['phone'] ?? a['phone'] ?? '').toString();
  }

  String _locationText(Map<String, dynamic> a) {
    final p = _person(a);
    final loc = p['location'] ?? a['location'];
    if (loc is Map) {
      return [loc['city'], loc['state']]
          .where((e) => e != null && e.toString().isNotEmpty)
          .join(', ');
    }
    return loc?.toString() ?? '';
  }

  String _experienceText(Map<String, dynamic> a) {
    final p = _person(a);
    final raw = a['experience'] ?? p['experienceYears'] ?? a['experienceYears'];
    if (raw == null) return '';
    if (raw is num) return '$raw years experience';
    final s = raw.toString().trim();
    if (s.isEmpty) return '';
    return num.tryParse(s) != null ? '$s years experience' : s;
  }

  String _appliedText(Map<String, dynamic> a) {
    final raw = (a['appliedAt'] ?? a['appliedDate'] ?? '').toString().trim();
    if (raw.isEmpty) return 'Applied recently';
    if (raw.toLowerCase().startsWith('applied')) return raw;
    return 'Applied $raw';
  }

  ({String label, Color bg, Color fg}) _badge(String bucket) {
    switch (bucket) {
      case 'shortlisted':
        return (
          label: 'Shortlisted',
          bg: AppColors.companyTagBackground,
          fg: AppColors.companyTagText,
        );
      case 'hired':
        return (
          label: 'Hired',
          bg: const Color(0xFFDCFCE7),
          fg: AppColors.success,
        );
      case 'rejected':
        return (
          label: 'Rejected',
          bg: const Color(0xFFFEE2E2),
          fg: AppColors.error,
        );
      default:
        return (
          label: 'Applied',
          bg: AppColors.peachBackground,
          fg: AppColors.peachText,
        );
    }
  }

  List<Map<String, dynamic>> _filtered(List<Map<String, dynamic>> apps) {
    final q = _query.trim().toLowerCase();
    return apps.where((a) {
      if (_filter != null && HiringPostCard.bucketOf(a) != _filter) {
        return false;
      }
      if (q.isEmpty) return true;
      final fields = [
        _name(a),
        _company(a),
        _email(a),
        _phone(a),
        _locationText(a),
        _experienceText(a),
        a['quote'],
      ];
      return fields.any(
        (v) => v != null && v.toString().toLowerCase().contains(q),
      );
    }).toList();
  }

  void _toggleSelectAll(List<Map<String, dynamic>> visibleList) {
    final visibleIds =
        visibleList.map(_appId).where((id) => id.isNotEmpty).toList();
    if (visibleIds.isEmpty) return;
    final allSelected = visibleIds.every(_selectedIds.contains);
    setState(() {
      if (allSelected) {
        _selectedIds.removeAll(visibleIds);
      } else {
        _selectedIds.addAll(visibleIds);
      }
    });
  }

  Future<void> _removeCandidates(
    List<String> ids, {
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final cleanIds = ids.where((id) => id.trim().isNotEmpty).toSet().toList();
    if (cleanIds.isEmpty || _isRemoving) return;

    final ok = await DeleteReasonDialog.showAndRun<bool>(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      reasonHint: 'Optional reason (e.g. Position closed, trade changed)',
      deletingLabel: cleanIds.length == 1
          ? 'Removing candidate...'
          : 'Removing ${cleanIds.length} candidates...',
      onConfirm: (_) async {
        if (mounted) setState(() => _isRemoving = true);
        try {
          if (cleanIds.length == 1) {
            await widget.onDeleteOne(cleanIds.first);
          } else {
            await widget.onBulkDelete(cleanIds);
          }
          return true;
        } catch (_) {
          if (mounted) setState(() => _isRemoving = false);
          rethrow;
        }
      },
    );

    if (ok != true || !mounted) return;
    setState(() {
      _selectedIds.removeAll(cleanIds);
      _isRemoving = false;
    });
  }

  void _openReviewSheet(Map<String, dynamic> app) {
    final appId = _appId(app);
    final p = _person(app);
    final name = _name(app);
    final company = _company(app);
    final phone = _phone(app);
    final email = _email(app);
    final location = _locationText(app);
    final experience = _experienceText(app);
    final quote = widget.showQuoteAsBid ? ((app['quote'] as num?) ?? 0) : 0;
    final expectedDailyWage = app['expectedDailyWage'] as num?;
    final availableFrom = app['availableFrom']?.toString() ?? '';
    final coverNote = (app['coverNote'] ?? app['note'] ?? '').toString();
    final initialRemarks =
        (app['reviewRemarks'] ?? app['remarks'] ?? '').toString();
    final appliedAt = _appliedText(app);
    final nestedPerson = app['applicant'] ?? app['user'] ?? app['worker'];
    final userId = ((nestedPerson is Map
                ? (nestedPerson['id'] ?? nestedPerson['_id'])
                : null) ??
            app['userId'] ??
            app['applicantId'] ??
            app['workerId'] ??
            app['subcontractorId'])
        ?.toString();
    final resumeUrl = (p['resumeUrl'] ?? app['resumeUrl'])?.toString();
    final rawDocs = <Map<String, dynamic>>[];
    final seenDocKeys = <String>{};
    for (final src in [
      app['documents'],
      if (!identical(p, app)) p['documents'],
    ]) {
      if (src is List) {
        for (final item in src.whereType<Map>()) {
          final m = Map<String, dynamic>.from(item);
          final key =
              '${(m['fileUrl'] ?? m['url'] ?? '').toString().trim()}|${(m['originalFilename'] ?? m['name'] ?? '').toString().trim()}';
          if (seenDocKeys.add(key)) {
            rawDocs.add(m);
          }
        }
      }
    }
    if (resumeUrl != null && resumeUrl.trim().isNotEmpty) {
      final exists = rawDocs.any(
        (d) => (d['fileUrl'] ?? d['url'])?.toString() == resumeUrl.trim(),
      );
      if (!exists) {
        rawDocs.insert(0, {
          'type': 'resume',
          'originalFilename': 'Candidate Resume.pdf',
          'fileUrl': resumeUrl.trim(),
        });
      }
    }

    final bucket = HiringPostCard.bucketOf(app);
    final badge = _badge(bucket);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => _HiringApplicantReviewSheet(
        postTitle: widget.title,
        isSubcontractor: widget.showQuoteAsBid,
        name: name,
        company: company,
        phone: phone,
        email: email,
        location: location,
        experience: experience,
        quote: quote,
        expectedDailyWage: expectedDailyWage,
        availableFrom: availableFrom,
        coverNote: coverNote,
        initialRemarks: initialRemarks,
        appliedAt: appliedAt,
        bucket: bucket,
        badge: badge,
        userId: userId,
        initialDocs: rawDocs,
        repo: _repo,
        onStatusSelected: (nextStatus, remarks) async {
          await widget.onStatusChange(appId, nextStatus);
          if (remarks.trim().isNotEmpty && appId.isNotEmpty) {
            try {
              await _ctrl.sendApplicantMessage(
                '${widget.chatKeyPrefix}:$appId',
                remarks.trim(),
              );
            } catch (_) {}
          }
          if (sheetCtx.mounted) Navigator.pop(sheetCtx);
        },
        onOpenChat: () {
          Navigator.pop(sheetCtx);
          _openChatModal(app);
        },
      ),
    );
  }

  void _openChatModal(Map<String, dynamic> app) {
    final appId = _appId(app);
    final name = _name(app);
    final company = _company(app);
    final key = '${widget.chatKeyPrefix}:$appId';
    final msgCtrl = TextEditingController();
    _ctrl.loadApplicantChat(key, seed: widget.chatSeed);

    showPortalSheet(
      context,
      title: name,
      subtitle: company.isNotEmpty ? '${widget.title} · $company' : widget.title,
      builder: (_) => Column(
        children: [
          SizedBox(
            height: 260,
            child: Obx(() {
              if (_ctrl.chatLoading.value) {
                return const CompanyChatBubblesSkeleton();
              }
              final msgs = _ctrl.activeChatMessages;
              if (msgs.isEmpty) {
                return const Center(
                  child: Text(
                    'No messages yet — say hello.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                );
              }
              return ListView.builder(
                itemCount: msgs.length,
                itemBuilder: (_, i) {
                  final m = msgs[i];
                  final mine = m['from'] == 'me';
                  return Align(
                    alignment:
                        mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      constraints: const BoxConstraints(maxWidth: 270),
                      decoration: BoxDecoration(
                        color: mine
                            ? AppColors.companyPrimary
                            : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            (m['text'] ?? '').toString(),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: mine ? Colors.white : AppColors.dark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            (m['time'] ?? '').toString(),
                            style: TextStyle(
                              fontSize: 9.5,
                              color: mine
                                  ? Colors.white70
                                  : AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            }),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: msgCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Write a message…',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.companyPrimary,
                ),
                icon: const Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                onPressed: () {
                  final txt = msgCtrl.text.trim();
                  if (txt.isEmpty) return;
                  msgCtrl.clear();
                  _ctrl.sendApplicantMessage(key, txt);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.companyTheme(context),
      child: Obx(() {
        final allApps = widget.getApplications();
        final list = _filtered(allApps);
        final appliedCount =
            allApps.where((a) => HiringPostCard.bucketOf(a) == 'applied').length;
        final shortlistedCount = allApps
            .where((a) => HiringPostCard.bucketOf(a) == 'shortlisted')
            .length;
        final hiredCount =
            allApps.where((a) => HiringPostCard.bucketOf(a) == 'hired').length;
        final rejectedCount = allApps
            .where((a) => HiringPostCard.bucketOf(a) == 'rejected')
            .length;

        return Scaffold(
          backgroundColor: _bg,
          appBar: AppBar(
            backgroundColor: AppColors.card,
            foregroundColor: _dark,
            elevation: 0,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 19,
                color: _dark,
              ),
              onPressed: () => Navigator.maybePop(context),
            ),
            title: const Text(
              'Manage Applicants',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _dark,
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: TextButton(
                  onPressed: () async {
                    setState(() => _isClosed = !_isClosed);
                    await widget.onToggleStatus();
                  },
                  child: Text(
                    _isClosed ? 'Reopen' : widget.closeActionLabel,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _isClosed
                          ? AppColors.companyPrimaryDark
                          : AppColors.error,
                    ),
                  ),
                ),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: _border),
            ),
          ),
          body: Column(
            children: [
              Container(
                width: double.infinity,
                color: AppColors.card,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if ((widget.badge ?? '').trim().isNotEmpty) ...[
                          StatusPill.tone(widget.badge!, 'primary'),
                          const SizedBox(width: 8),
                        ],
                        StatusPill.tone(
                          _isClosed ? 'Closed' : 'Active',
                          _isClosed ? 'gray' : 'green',
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: _dark,
                      ),
                    ),
                    if (widget.subtitle.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle,
                        style: const TextStyle(fontSize: 13, color: _grey),
                      ),
                    ],
                    if (widget.description.trim().isNotEmpty) _description(),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _query = v),
                      style: const TextStyle(fontSize: 14, color: _dark),
                      decoration: InputDecoration(
                        hintText: 'Search applicants...',
                        hintStyle: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textMuted,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: _grey,
                        ),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _query = '');
                                },
                              ),
                        filled: true,
                        fillColor: AppColors.card,
                        isDense: true,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: _border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: _border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.companyPrimary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: _border),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _filterBox(
                          'applied',
                          'Applied',
                          appliedCount,
                          AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        _filterBox(
                          'shortlisted',
                          'Shortlisted',
                          shortlistedCount,
                          AppColors.companyPrimaryDark,
                        ),
                        const SizedBox(width: 8),
                        _filterBox(
                          'hired',
                          'Hired',
                          hiredCount,
                          AppColors.success,
                        ),
                        const SizedBox(width: 8),
                        _filterBox(
                          'rejected',
                          'Rejected',
                          rejectedCount,
                          AppColors.error,
                        ),
                      ],
                    ),
                    if (_filter != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: GestureDetector(
                          onTap: () => setState(() => _filter = null),
                          child: const Text(
                            'Clear filter',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.companyPrimaryDark,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (list.isNotEmpty)
                Builder(
                  builder: (_) {
                    final visibleIds =
                        list.map(_appId).where((id) => id.isNotEmpty).toList();
                    final allSelected = visibleIds.isNotEmpty &&
                        visibleIds.every(_selectedIds.contains);
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
                      child: Row(
                        children: [
                          InkWell(
                            onTap: _isRemoving
                                ? null
                                : () => _toggleSelectAll(list),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 4,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: Checkbox(
                                      value: allSelected,
                                      onChanged: _isRemoving
                                          ? null
                                          : (_) => _toggleSelectAll(list),
                                      activeColor: AppColors.companyPrimary,
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    allSelected
                                        ? 'Deselect All (${visibleIds.length})'
                                        : 'Select All (${visibleIds.length})',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: _dark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (_selectedIds.isNotEmpty)
                            ElevatedButton.icon(
                              onPressed: _isRemoving
                                  ? null
                                  : () => _removeCandidates(
                                        _selectedIds.toList(),
                                        title:
                                            'Remove ${_selectedIds.length} Candidate(s)?',
                                        message:
                                            'Selected applicants will be removed from "${widget.title}".',
                                        confirmLabel:
                                            'Remove (${_selectedIds.length})',
                                      ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFDC2626),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              icon: _isRemoving
                                  ? const CompanyMiniSkeleton(size: 13)
                                  : const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 15,
                                    ),
                              label: Text(
                                'Remove (${_selectedIds.length})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              Expanded(
                child: list.isEmpty
                    ? _emptyState()
                    : RefreshIndicator(
                        color: AppColors.companyPrimary,
                        onRefresh: _ctrl.loadAll,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                          itemCount: list.length,
                          itemBuilder: (_, i) => _applicantCard(list[i]),
                        ),
                      ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _filterBox(String key, String label, int count, Color color) {
    final selected = _filter == key;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _filter = selected ? null : key),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.08) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? color : _border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 11.5, color: _grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded, size: 44, color: Color(0xFF9CA3AF)),
            SizedBox(height: 10),
            Text(
              'No applicants found',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _dark,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Try a different search or clear the filter',
              style: TextStyle(fontSize: 13, color: _grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _description() {
    final text = widget.description.trim();
    final isLong = text.length > 100 || '\n'.allMatches(text).length >= 2;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 180),
            child: SingleChildScrollView(
              child: Text(
                text,
                maxLines: _descExpanded ? null : 2,
                overflow: _descExpanded ? null : TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: _grey,
                ),
              ),
            ),
          ),
          if (isLong)
            GestureDetector(
              onTap: () => setState(() => _descExpanded = !_descExpanded),
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _descExpanded ? 'Show less' : 'Read more',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.companyPrimaryDark,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        children: [
          Icon(icon, size: 15, color: _grey),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: _dark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _applicantCard(Map<String, dynamic> a) {
    final id = _appId(a);
    final isSelected = _selectedIds.contains(id);
    final name = _name(a);
    final company = _company(a);
    final location = _locationText(a);
    final experience = _experienceText(a);
    final quote = widget.showQuoteAsBid ? ((a['quote'] as num?) ?? 0) : 0;
    final badge = _badge(HiringPostCard.bucketOf(a));

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? AppColors.companyPrimary : _border,
          width: isSelected ? 1.5 : 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _openReviewSheet(a),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (id.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 10, right: 8),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: Checkbox(
                            value: isSelected,
                            onChanged: _isRemoving
                                ? null
                                : (val) {
                                    setState(() {
                                      if (val == true) {
                                        _selectedIds.add(id);
                                      } else {
                                        _selectedIds.remove(id);
                                      }
                                    });
                                  },
                            activeColor: AppColors.companyPrimary,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ),
                    ],
                    Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            AppColors.companyPrimary,
                            AppColors.companyPrimaryDark,
                          ],
                        ),
                      ),
                      child: Text(
                        AppFormatters.initials(name),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: _dark,
                            ),
                          ),
                          if (company.isNotEmpty)
                            Text(
                              company,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: _grey,
                              ),
                            ),
                          Text(
                            _appliedText(a),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF9CA3AF),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: badge.bg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badge.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: badge.fg,
                        ),
                      ),
                    ),
                    if (id.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Tooltip(
                        message: 'Remove Candidate',
                        child: InkWell(
                          onTap: _isRemoving
                              ? null
                              : () => _removeCandidates(
                                    [id],
                                    title: 'Remove $name?',
                                    message:
                                        'This candidate will be removed from "${widget.title}".',
                                    confirmLabel: 'Remove',
                                  ),
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                if (quote > 0)
                  _infoRow(
                    Icons.currency_rupee_rounded,
                    'Quote: ${AppFormatters.inr(quote)}',
                  ),
                _infoRow(Icons.mail_outline_rounded, _email(a)),
                _infoRow(Icons.phone_outlined, _phone(a)),
                _infoRow(Icons.location_on_outlined, location),
                _infoRow(Icons.work_outline_rounded, experience),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 36,
                  child: OutlinedButton.icon(
                    onPressed: () => _openReviewSheet(a),
                    icon: const Icon(
                      Icons.description_outlined,
                      size: 16,
                      color: AppColors.companyTagText,
                    ),
                    label: Text(
                      widget.showQuoteAsBid
                          ? 'Review SubContractor'
                          : 'Review Applicant',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _dark,
                      backgroundColor: AppColors.companyPrimaryLight,
                      side: const BorderSide(color: AppColors.companyBorder),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Wrapper preserving [ManageWorkApplicantsView] for subcontract work posts.
class ManageWorkApplicantsView extends StatelessWidget {
  final String postId;
  final String title;
  final String trade;
  final String location;
  final num budget;
  final String duration;
  final String description;
  final bool initiallyClosed;

  const ManageWorkApplicantsView({
    super.key,
    required this.postId,
    required this.title,
    required this.trade,
    required this.location,
    required this.budget,
    required this.duration,
    required this.description,
    required this.initiallyClosed,
  });

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<HiringController>();
    final metaText = [
      if (location.isNotEmpty) location,
      if (budget > 0) AppFormatters.compactInr(budget),
      if (duration.isNotEmpty) duration,
    ].join(' · ');

    return ManageHiringApplicantsView(
      itemId: postId,
      title: title,
      badge: trade,
      subtitle: metaText,
      description: description,
      initiallyClosed: initiallyClosed,
      closeActionLabel: 'Close post',
      chatKeyPrefix: 'work:$postId',
      chatSeed:
          "Hello, I've submitted a quote for $title. Can we go over the scope and site access?",
      showQuoteAsBid: true,
      getApplications: () => ctrl.applicationsForWork(postId),
      onToggleStatus: () => ctrl.toggleWorkPostStatus(postId),
      onStatusChange: (appId, status) => ctrl.updateWorkApplicationStatus(
        applicationId: appId,
        status: status,
      ),
      onDeleteOne: ctrl.deleteWorkApplication,
      onBulkDelete: ctrl.bulkDeleteWorkApplications,
    );
  }
}

class _HiringApplicantReviewSheet extends StatefulWidget {
  final String postTitle;
  final bool isSubcontractor;
  final String name;
  final String company;
  final String phone;
  final String email;
  final String location;
  final String experience;
  final num quote;
  final num? expectedDailyWage;
  final String availableFrom;
  final String coverNote;
  final String initialRemarks;
  final String appliedAt;
  final String bucket;
  final ({String label, Color bg, Color fg}) badge;
  final String? userId;
  final List<Map<String, dynamic>> initialDocs;
  final HiringRepository repo;
  final Future<void> Function(String nextStatus, String remarks) onStatusSelected;
  final VoidCallback onOpenChat;

  const _HiringApplicantReviewSheet({
    required this.postTitle,
    required this.isSubcontractor,
    required this.name,
    required this.company,
    required this.phone,
    required this.email,
    required this.location,
    required this.experience,
    required this.quote,
    required this.expectedDailyWage,
    required this.availableFrom,
    required this.coverNote,
    required this.initialRemarks,
    required this.appliedAt,
    required this.bucket,
    required this.badge,
    required this.userId,
    required this.initialDocs,
    required this.repo,
    required this.onStatusSelected,
    required this.onOpenChat,
  });

  @override
  State<_HiringApplicantReviewSheet> createState() =>
      _HiringApplicantReviewSheetState();
}

// Replace the whole _HiringApplicantReviewSheetState class with this.
// _HiringApplicantReviewSheet and _openReviewSheet stay as they are.
class _HiringApplicantReviewSheetState
    extends State<_HiringApplicantReviewSheet> {
  late final TextEditingController _remarkCtrl;
  late List<Map<String, dynamic>> _docs;
  bool _loadingDocs = false;
  bool _submitting = false;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _remarkCtrl = TextEditingController(text: widget.initialRemarks);
    _docs = List<Map<String, dynamic>>.from(widget.initialDocs);
    _loadDocs();
  }

  @override
  void dispose() {
    _remarkCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDocs() async {
    final uid = widget.userId?.trim() ?? '';
    if (uid.isEmpty) return;
    if (_docs.isEmpty) setState(() => _loadingDocs = true);
    try {
      final fetched = await widget.repo.fetchDocumentsForUser(uid);
      if (mounted && fetched.isNotEmpty) {
        setState(() => _docs = fetched);
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingDocs = false);
    }
  }

  Future<void> _openUrl(String? rawUrl) async {
    if (rawUrl == null || rawUrl.trim().isEmpty) return;
    try {
      final uri = Uri.parse(rawUrl.trim());
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(uri);
      }
    } catch (_) {}
  }

  Future<void> _handleDecision(String nextStatus) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await widget.onStatusSelected(nextStatus, _remarkCtrl.text);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // ───────────────────────── build ─────────────────────────

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final height = MediaQuery.sizeOf(context).height;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 640,
          maxHeight: (height - keyboard) * 0.9,
        ),
        child: Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Everything above the actions scrolls, so nothing overflows
                // when the keyboard is open or the phone is in landscape.
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _header(),
                        const SizedBox(height: 10),
                        _summary(),
                        const SizedBox(height: 12),
                        _tabBar(),
                        const SizedBox(height: 10),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 180),
                          alignment: Alignment.topCenter,
                          child: switch (_tab) {
                            0 => _profileTab(),
                            1 => _documentsTab(),
                            _ => _remarkTab(),
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, color: AppColors.border),
                _actions(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: AppColors.companyPrimary,
          child: Text(
            AppFormatters.initials(widget.name),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '${widget.isSubcontractor ? 'Subcontractor' : 'Candidate'} · ${widget.postTitle}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Open Chat',
          icon: const Icon(
            Icons.chat_bubble_outline_rounded,
            size: 19,
            color: AppColors.companyPrimaryDark,
          ),
          onPressed: _submitting ? null : widget.onOpenChat,
        ),
        IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded, size: 19),
          onPressed: _submitting ? null : () => Navigator.pop(context),
        ),
      ],
    );
  }

  Widget _summary() {
    final amount = widget.isSubcontractor
        ? (widget.quote > 0
              ? AppFormatters.inr(widget.quote)
              : 'As per scope')
        : (widget.expectedDailyWage != null
              ? AppFormatters.inr(widget.expectedDailyWage!)
              : 'As per posting');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.isSubcontractor ? 'Bid quote' : 'Expected daily wage',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textMuted,
                  ),
                ),
                Text(
                  amount,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: widget.badge.bg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              widget.badge.label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: widget.badge.fg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabBar() {
    final labels = [
      'Profile',
      _loadingDocs ? 'Documents' : 'Documents (${_docs.length})',
      'Remark',
    ];

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  FocusScope.of(context).unfocus();
                  setState(() => _tab = i);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 8,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == _tab ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: i == _tab
                            ? AppColors.companyPrimaryDark
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ───────────────────────── tabs ─────────────────────────

  Widget _profileTab() {
    final available = widget.availableFrom.trim();
    final rows =
        <(IconData, String, String)>[
          (Icons.phone_outlined, 'Phone', widget.phone),
          (Icons.mail_outline_rounded, 'Email', widget.email),
          (Icons.business_outlined, 'Company', widget.company),
          (Icons.work_outline_rounded, 'Experience', widget.experience),
          (Icons.location_on_outlined, 'Location', widget.location),
          if (!widget.isSubcontractor)
            (
              Icons.calendar_today_outlined,
              'Available',
              available.isEmpty ? 'Immediate' : available,
            ),
          (
            Icons.access_time_rounded,
            'Applied',
            widget.appliedAt.replaceFirst(
              RegExp(r'^applied\s*', caseSensitive: false),
              '',
            ),
          ),
        ].where((r) => r.$3.trim().isNotEmpty).toList();
    final note = widget.coverNote.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (icon, label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 15, color: AppColors.textMuted),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (note.isNotEmpty) ...[
          const Divider(height: 16, color: AppColors.border),
          const Text(
            'Cover note',
            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
          const SizedBox(height: 3),
          Text(
            note,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ],
    );
  }

  Widget _documentsTab() {
    if (_loadingDocs) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: CompanyTopSkeletonBar(),
      );
    }
    if (_docs.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'No documents attached',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ),
      );
    }
    return Column(children: _docs.map(_documentTile).toList());
  }

  Widget _documentTile(Map<String, dynamic> doc) {
    final docName =
        (doc['originalFilename'] ?? doc['name'] ?? doc['type'] ?? 'Document')
            .toString();
    final docType = (doc['type'] ?? 'document').toString().toLowerCase();
    final fileUrl = (doc['fileUrl'] ?? doc['url'])?.toString() ?? '';
    final isResume =
        docType.contains('resume') ||
        docType.contains('cv') ||
        docName.toLowerCase().contains('resume');

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(
            isResume
                ? Icons.description_rounded
                : Icons.insert_drive_file_outlined,
            size: 20,
            color: isResume
                ? AppColors.companyPrimaryDark
                : AppColors.textSecondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  docName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  docType.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (fileUrl.isNotEmpty)
            TextButton(
              onPressed: () => _openUrl(fileUrl),
              child: const Text('View'),
            ),
        ],
      ),
    );
  }

  Widget _remarkTab() {
    return Padding(
      // Room for the floating label.
      padding: const EdgeInsets.only(top: 6),
      child: TextField(
        controller: _remarkCtrl,
        minLines: 3,
        maxLines: 5,
        enabled: !_submitting,
        style: const TextStyle(fontSize: 13),
        decoration: InputDecoration(
          labelText: 'Remark',
          hintText: 'Add a note or message...',
          helperText: 'Sent as a chat message when you change the status.',
          helperMaxLines: 2,
          alignLabelWithHint: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          isDense: true,
        ),
      ),
    );
  }

  // ───────────────────────── actions ─────────────────────────

  Widget _actions() {
    Widget button(
      String label,
      String status,
      Color color, {
      bool filled = false,
    }) {
      final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      );
      const padding = EdgeInsets.symmetric(horizontal: 6, vertical: 11);
      final onPressed = _submitting ? null : () => _handleDecision(status);
      final child = FittedBox(fit: BoxFit.scaleDown, child: Text(label));

      return Expanded(
        child: filled
            ? ElevatedButton(
                onPressed: onPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: padding,
                  shape: shape,
                ),
                child: child,
              )
            : OutlinedButton(
                onPressed: onPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: color,
                  side: BorderSide(color: color),
                  padding: padding,
                  shape: shape,
                ),
                child: child,
              ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          button('Reject', 'rejected', AppColors.error),
          const SizedBox(width: 8),
          button('Shortlist', 'shortlisted', const Color(0xFFD97706)),
          const SizedBox(width: 8),
          button('Accept', 'hired', const Color(0xFF16A34A), filled: true),
        ],
      ),
    );
  }
}
