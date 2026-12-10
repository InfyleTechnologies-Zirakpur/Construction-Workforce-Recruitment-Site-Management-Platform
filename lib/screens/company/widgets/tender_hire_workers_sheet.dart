import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/dialogs/app_confirm_dialog.dart';
import '../../../features/repositories/company_repository.dart';
import '../company_profile_form_screen.dart';

/// Dedicated modal sheet for posting a workforce job requirement directly
/// from an Awarded Tender in the Subcontractor Tenders tab.
///
/// Unlike [CompanyPostJobSheet] (used by the Hiring tab to pick a tender),
/// this sheet is already scoped to the awarded [tender] and its client [company],
/// and lets the subcontractor quick-fill trade, worker count, wage, and site
/// directly from the tender payload.
class TenderHireWorkersSheet extends StatefulWidget {
  final Map<String, dynamic> tender;
  final VoidCallback? onJobPosted;

  const TenderHireWorkersSheet({
    super.key,
    required this.tender,
    this.onJobPosted,
  });

  static Future<bool?> show(
    BuildContext context, {
    required Map<String, dynamic> tender,
    VoidCallback? onJobPosted,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TenderHireWorkersSheet(
        tender: tender,
        onJobPosted: onJobPosted,
      ),
    );
  }

  @override
  State<TenderHireWorkersSheet> createState() =>
      _TenderHireWorkersSheetState();
}

class _TenderHireWorkersSheetState extends State<TenderHireWorkersSheet> {
  final _title = TextEditingController();
  final _location = TextEditingController();
  final _compensation = TextEditingController();
  final _skillInput = TextEditingController();
  final _description = TextEditingController();
  final _skillFocusNode = FocusNode();
  final _repo = CompanyRepository();

  static const List<String> _tradePresets = [
    'Electrician',
    'Plumber',
    'Mason',
    'Carpenter',
    'Painter',
    'Welder',
    'Laborer',
  ];

  final List<String> _skillsList = [];
  int _workersNeeded = 5;
  int? _selectedRoleIndex;
  String? _selectedTradePreset;
  bool _isPosting = false;

  Map<String, dynamic> get _company {
    final c = widget.tender['company'];
    return c is Map ? Map<String, dynamic>.from(c) : const {};
  }

  Map<String, dynamic> get _site {
    final s = widget.tender['site'];
    return s is Map ? Map<String, dynamic>.from(s) : const {};
  }

  List<Map<String, dynamic>> get _tenderRoles {
    final r = widget.tender['roles'];
    if (r is! List) return const [];
    return r
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  String get _companyName =>
      (_company['name'] ?? 'Client Company').toString().trim();

  String get _tenderId =>
      (widget.tender['id'] ?? widget.tender['_id'] ?? '').toString().trim();

  String get _tenderTitle =>
      (widget.tender['title'] ?? 'Awarded Tender').toString().trim();

  String get _formattedSiteLocation {
    return [
      _site['name']?.toString() ?? '',
      _site['address']?.toString() ?? '',
      _site['city']?.toString() ?? '',
      _site['state']?.toString() ?? '',
    ].where((e) => e.trim().isNotEmpty).join(', ');
  }

  @override
  void initState() {
    super.initState();
    _prefillFromTender();
  }

  void _prefillFromTender() {
    final siteText = _formattedSiteLocation;
    if (siteText.isNotEmpty) {
      _location.text = siteText;
    }

    final roles = _tenderRoles;
    if (roles.isNotEmpty) {
      _applyTenderRole(0, roles.first, notify: false);
    } else if (_tenderTitle.isNotEmpty) {
      _title.text = _tenderTitle;
    }

    final desc = (widget.tender['description'] ?? '').toString().trim();
    if (desc.isNotEmpty) {
      _description.text = desc;
    }
  }

  void _applyTenderRole(
    int index,
    Map<String, dynamic> role, {
    bool notify = true,
  }) {
    final trade = (role['trade'] ?? '').toString().trim();
    final workers = (role['workersRequired'] as num?)?.toInt();
    final wage = num.tryParse(role['wagePerDay']?.toString() ?? '');

    void apply() {
      _selectedRoleIndex = index;
      if (trade.isNotEmpty) {
        _title.text = trade;
        _selectedTradePreset = _tradePresets.cast<String?>().firstWhere(
              (p) => p?.toLowerCase() == trade.toLowerCase(),
              orElse: () => null,
            );
        if (!_skillsList.contains(trade)) {
          _skillsList.add(trade);
        }
      }
      if (workers != null && workers > 0) {
        _workersNeeded = workers;
      }
      if (wage != null && wage > 0) {
        _compensation.text = wage.toInt().toString();
      }
    }

    if (notify) {
      setState(apply);
    } else {
      apply();
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _compensation.dispose();
    _skillInput.dispose();
    _skillFocusNode.dispose();
    _description.dispose();
    super.dispose();
  }

  InputDecoration _cleanDeco(String hint) {
    return InputDecoration(
      isDense: true,
      filled: false,
      fillColor: Colors.transparent,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      disabledBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
      contentPadding: EdgeInsets.zero,
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 15,
        color: Color(0xFF98A2B3),
        fontWeight: FontWeight.normal,
      ),
    );
  }

  void _addSkill(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    final parts = trimmed.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty);
    setState(() {
      for (final p in parts) {
        if (!_skillsList.contains(p)) _skillsList.add(p);
      }
      _skillInput.clear();
    });
    _skillFocusNode.requestFocus();
  }

  Future<void> _submit() async {
    if (_title.text.trim().isEmpty || _location.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Job Title and Site Location are required.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isPosting = true);
    try {
      final desc = _description.text.trim().isNotEmpty
          ? _description.text.trim()
          : 'Manpower requirement for ${_title.text.trim()} ($_tenderTitle - $_companyName) at ${_location.text.trim()}.';

      final parsedPay = num.tryParse(_compensation.text.trim());
      final allSkills = List<String>.from(_skillsList);
      if (_skillInput.text.trim().isNotEmpty) {
        for (final s in _skillInput.text.split(',').map((e) => e.trim())) {
          if (s.isNotEmpty && !allSkills.contains(s)) {
            allSkills.add(s);
          }
        }
      }

      final payload = <String, dynamic>{
        if (_tenderId.isNotEmpty) 'tenderId': _tenderId,
        'title': _title.text.trim(),
        'location': _location.text.trim(),
        if (parsedPay != null && parsedPay > 0) 'compensation': parsedPay,
        'workforceRequired': _workersNeeded,
        'status': 'published',
        'skills': allSkills,
        'description': desc,
      };

      await _repo.createJob(payload);

      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Job requirement published for $_companyName!'),
          backgroundColor: const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
        ),
      );
      widget.onJobPosted?.call();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPosting = false);
      final errStr = e.toString();
      if (errStr.contains('Company profile not found') ||
          errStr.contains('Sub contractor profile not found')) {
        final navigator = Navigator.of(context);
        final onJobPosted = widget.onJobPosted;
        navigator.pop(false);
        final shouldSetup = await AppConfirmDialog.show(
          navigator.context,
          title: 'Sub Contractor Profile Required',
          message:
              'Please complete your sub contractor profile details before posting job requirements.',
          confirmLabel: 'Setup Profile',
          cancelLabel: 'Cancel',
          icon: Icons.business_rounded,
          isDestructive: false,
        );
        if (shouldSetup) {
          final created = await navigator.push<bool>(
            MaterialPageRoute(
              builder: (_) => const CompanyProfileFormScreen(),
            ),
          );
          if (created == true) {
            onJobPosted?.call();
          }
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Posting failed: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isVerified =
        _company['verified'] == true || _company['isVerified'] == true;
    final roles = _tenderRoles;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 44,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD0D5DD),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Post New Job Requirement',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF101828),
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Text(
                                'For ',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF667085),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  _companyName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    color: AppColors.companyPrimaryDark,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (isVerified) ...[
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 15,
                                  color: Color(0xFF16A34A),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: const Icon(
                        Icons.close,
                        color: Color(0xFF101828),
                        size: 22,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Locked Client Company & Awarded Tender Context Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFA7F3D0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.emoji_events_rounded,
                                    size: 18,
                                    color: Color(0xFF047857),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _companyName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF065F46),
                                        ),
                                      ),
                                      Text(
                                        _tenderTitle,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF047857),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFD1FAE5),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'Awarded',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF047857),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (_formattedSiteLocation.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    size: 14,
                                    color: Color(0xFF047857),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      _formattedSiteLocation,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF065F46),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),

                      // Roles from Awarded Tender (quick fill)
                      if (roles.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        const Text(
                          'Roles Needed in This Tender (tap to pre-fill)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF344054),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: List.generate(roles.length, (i) {
                            final r = roles[i];
                            final selected = _selectedRoleIndex == i;
                            final trade = (r['trade'] ?? 'Trade').toString();
                            final count = r['workersRequired'] ?? 0;
                            final wage = r['wagePerDay'] ?? 0;
                            return ChoiceChip(
                              label: Text('$trade • $count'),
                              selected: selected,
                              selectedColor: AppColors.companyPrimaryLight,
                              backgroundColor: Colors.white,
                              side: BorderSide(
                                color: selected
                                    ? AppColors.companyPrimary
                                    : AppColors.border,
                              ),
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? AppColors.companyPrimaryDark
                                    : AppColors.dark,
                              ),
                              onSelected: (_) => _applyTenderRole(i, r),
                            );
                          }),
                        ),
                      ],

                      // Standard Trade Presets
                      const SizedBox(height: 14),
                      const Text(
                        'Trade Presets',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF344054),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: _tradePresets.map((trade) {
                            final selected = _selectedTradePreset == trade;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    _selectedTradePreset =
                                        selected ? null : trade;
                                    if (!selected) {
                                      _title.text = trade;
                                      _selectedRoleIndex = null;
                                    }
                                  });
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.companyPrimary
                                        : const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.companyPrimary
                                          : AppColors.border,
                                    ),
                                  ),
                                  child: Text(
                                    trade,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? Colors.white
                                          : const Color(0xFF344054),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Job Title Field
                      _fieldBox(
                        icon: Icons.work_outline_rounded,
                        label: 'Job Title',
                        requiredField: true,
                        child: TextField(
                          controller: _title,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF101828),
                          ),
                          decoration: _cleanDeco('e.g. Mason, Electrician'),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Location Field
                      _fieldBox(
                        icon: Icons.location_on_outlined,
                        label: 'Location / Site',
                        requiredField: true,
                        child: TextField(
                          controller: _location,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF101828),
                          ),
                          decoration: _cleanDeco('Site name & city'),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Daily Pay & Workers Needed
                      Row(
                        children: [
                                                   const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFEAECF0),
                                  width: 1.2,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.people_outline_rounded,
                                    color: Color(0xFF344054),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text(
                                          'Workers',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF475467),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Text(
                                              '$_workersNeeded',
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF101828),
                                              ),
                                            ),
                                            const Spacer(),
                                            InkWell(
                                              onTap: () {
                                                if (_workersNeeded > 1) {
                                                  setState(() => _workersNeeded--);
                                                }
                                              },
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              child: Container(
                                                width: 24,
                                                height: 24,
                                                decoration: const BoxDecoration(
                                                  color: Color(0xFFF2F4F7),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons.remove,
                                                  size: 14,
                                                  color: Color(0xFF475467),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            InkWell(
                                              onTap: () =>
                                                  setState(() => _workersNeeded++),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              child: Container(
                                                width: 24,
                                                height: 24,
                                                decoration: const BoxDecoration(
                                                  color: AppColors.companyPrimary,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(
                                                  Icons.add,
                                                  size: 14,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Skills Field
                      _fieldBox(
                        icon: Icons.build_outlined,
                        label: 'Skills / Trades',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_skillsList.isNotEmpty) ...[
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: _skillsList
                                    .map(
                                      (s) => Chip(
                                        label: Text(s),
                                        labelStyle: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.companyPrimaryDark,
                                        ),
                                        backgroundColor:
                                            AppColors.companyPrimaryLight,
                                        side: const BorderSide(
                                          color: AppColors.companyBorder,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                        onDeleted: () => setState(
                                          () => _skillsList.remove(s),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                              const SizedBox(height: 6),
                            ],
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _skillInput,
                                    focusNode: _skillFocusNode,
                                    onSubmitted: _addSkill,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      color: Color(0xFF101828),
                                    ),
                                    decoration: _cleanDeco(
                                      'Add skill & press Enter',
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.add_circle_outline_rounded,
                                    color: AppColors.companyPrimary,
                                  ),
                                  onPressed: () => _addSkill(_skillInput.text),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Description
                      _fieldBox(
                        icon: Icons.description_outlined,
                        label: 'Work Details / Shift Info',
                        child: TextField(
                          controller: _description,
                          maxLines: 3,
                          style: const TextStyle(
                            fontSize: 14.5,
                            color: Color(0xFF101828),
                          ),
                          decoration: _cleanDeco(
                            'Shift timing, site instructions, accommodation...',
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Submit Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isPosting ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.companyPrimary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _isPosting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  'Post Job for $_companyName',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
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
        ),
      ),
    );
  }

  Widget _fieldBox({
    required IconData icon,
    required String label,
    bool requiredField = false,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEAECF0), width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, color: const Color(0xFF344054), size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                RichText(
                  text: TextSpan(
                    text: '$label ',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475467),
                    ),
                    children: [
                      if (requiredField)
                        const TextSpan(
                          text: '*',
                          style: TextStyle(
                            color: Color(0xFFF95724),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
