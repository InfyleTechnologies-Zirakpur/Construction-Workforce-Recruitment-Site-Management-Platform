import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../features/repositories/company_repository.dart';

/// Streamlined proposal submission sheet for Subcontractors applying to Company Work Posts.
///
/// Strictly does NOT ask for a resume. Instead captures quotation, team strength,
/// previous work / past projects, and core expertise for fast submission.
class SubcontractorApplySheet extends StatefulWidget {
  final Map<String, dynamic> workPost;
  final Function(Map<String, dynamic> updatedPost)? onApplied;

  /// Renders inside an existing sheet (no second modal, no drag handle).
  final bool embedded;

  /// Called after a successful submission when [embedded] is true.
  final VoidCallback? onBack;

  const SubcontractorApplySheet({
    super.key,
    required this.workPost,
    this.onApplied,
    this.embedded = false,
    this.onBack,
  });

  static Future<bool?> show(
    BuildContext context, {
    required Map<String, dynamic> workPost,
    Function(Map<String, dynamic> updatedPost)? onApplied,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          SubcontractorApplySheet(workPost: workPost, onApplied: onApplied),
    );
  }

  @override
  State<SubcontractorApplySheet> createState() =>
      _SubcontractorApplySheetState();
}

class _SubcontractorApplySheetState extends State<SubcontractorApplySheet> {
  final _formKey = GlobalKey<FormState>();
  final _repo = CompanyRepository();

  late final TextEditingController _quoteController;
  late final TextEditingController _teamStrengthController;
  late final TextEditingController _previousWorkController;
  late final TextEditingController _contactPersonController;
  late final TextEditingController _contactPhoneController;

  final Set<String> _selectedExpertise = {'Masonry', 'Plastering'};
  String _mobilizationTimeline = 'Within 5 Days';
  bool _isSubmitting = false;

  // Measures how much of the form area the keyboard actually covers, so the
  // sheet keeps its full height and the form just scrolls above the keyboard.
  final _bodyKey = GlobalKey();
  double _keyboardOverlap = 0;

  final List<String> _commonExpertise = [
    'Masonry',
    'Plastering',
    'RCC Shuttering',
    'Bar Bending',
    'Concrete Pouring',
    'AAC Blockwork',
    'Scaffolding',
    'Tile Fixing',
  ];

  final List<String> _mobilizationOptions = [
    'Immediate (1-2 Days)',
    'Within 5 Days',
    'Within 10 Days',
    'As Scheduled',
  ];

  @override
  void initState() {
    super.initState();
    final budgetMin = widget.workPost['budgetMin'] ?? 1500000;
    _quoteController = TextEditingController(text: budgetMin.toString());

    // Suggested team based on roles
    final roles = widget.workPost['roles'] as List? ?? [];
    int totalWorkers = 0;
    for (final r in roles) {
      if (r is Map && r['workersRequired'] != null) {
        totalWorkers += (r['workersRequired'] as num).toInt();
      }
    }
    _teamStrengthController = TextEditingController(
      text: totalWorkers > 0
          ? 'Ready gang of $totalWorkers skilled & semi-skilled site workers'
          : 'Ready gang of 30 skilled & semi-skilled site workers',
    );

    _previousWorkController = TextEditingController(
      text:
          'Completed 3 high-rise residential & commercial civil packages in Bangalore & Hyderabad.',
    );
    _contactPersonController = TextEditingController(
      text: 'K. Subcontractor Lead',
    );
    _contactPhoneController = TextEditingController(text: '9876543210');
  }

  @override
  void dispose() {
    _quoteController.dispose();
    _teamStrengthController.dispose();
    _previousWorkController.dispose();
    _contactPersonController.dispose();
    _contactPhoneController.dispose();
    super.dispose();
  }

  Future<void> _submitProposal() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    final workId = widget.workPost['id']?.toString() ?? '';
    final quotedAmount = num.tryParse(_quoteController.text.trim()) ?? 1500000;

    final rawTeam = _teamStrengthController.text.trim();
    final workersMatch = RegExp(r'\d+').firstMatch(rawTeam);
    final workersAvailable = workersMatch != null
        ? int.tryParse(workersMatch.group(0)!)
        : null;
    final proposedDurationDays = (widget.workPost['durationDays'] as num?)
        ?.toInt();

    final proposalData = {
      'workId': workId,
      'quotedAmount': quotedAmount,
      if (proposedDurationDays != null && proposedDurationDays > 0)
        'proposedDurationDays': proposedDurationDays,
      if (workersAvailable != null && workersAvailable > 0)
        'workersAvailable': workersAvailable,
      'coverNote': _previousWorkController.text.trim(),
      'teamStrength': rawTeam,
      'previousWork': _previousWorkController.text.trim(),
      'expertise': _selectedExpertise.toList(),
      'mobilizationTimeline': _mobilizationTimeline,
      'contactPerson': _contactPersonController.text.trim(),
      'contactPhone': _contactPhoneController.text.trim(),
      'submittedAt': DateTime.now().toIso8601String(),
    };

    try {
      await _repo.applyWorkPost(workId, proposalData);

      final updated = Map<String, dynamic>.from(widget.workPost);
      updated['hasApplied'] = true;
      updated['applicationCount'] =
          ((updated['applicationCount'] as num? ?? 0) + 1).toInt();

      if (mounted) {
        widget.onApplied?.call(updated);

        final compName = widget.workPost['company']?['name'] ?? 'Company';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF027A48),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Work proposal submitted successfully to $compName!',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

        if (widget.embedded) {
          widget.onBack?.call();
        } else {
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit proposal: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _measureKeyboardOverlap() {
    if (!mounted) return;
    final box = _bodyKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return;
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final bottom = box.localToGlobal(Offset(0, box.size.height)).dy;
    final keyboardTop = media.size.height - keyboard;
    // 0 when a parent already resized itself for the keyboard (no double gap).
    final overlap = (bottom - keyboardTop).clamp(0.0, keyboard).toDouble();
    if ((overlap - _keyboardOverlap).abs() > 0.5) {
      setState(() => _keyboardOverlap = overlap);
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final title = widget.workPost['title']?.toString() ?? 'Work Package';
    final company =
        widget.workPost['company']?['name']?.toString() ?? 'Company Client';

    // Keep the sheet at full height. The keyboard never shrinks it; the form
    // gets bottom padding equal to the part of it the keyboard covers.
    final maxHeight = media.size.height * 0.90;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _measureKeyboardOverlap(),
    );

    final sheet = Container(
      width: double.infinity,
      constraints: widget.embedded
          ? null
          : BoxConstraints(minHeight: maxHeight, maxHeight: maxHeight),
      decoration: widget.embedded
          ? null
          : const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          if (!widget.embedded)
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.embedded
                            ? 'Apply for Work'
                            : 'Submit Work Proposal',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.dark,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$title • $company',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                // IconButton(
                //   icon: Icon(
                //     widget.embedded ? Icons.arrow_back : Icons.close,
                //     color: AppColors.textSecondary,
                //   ),
                //   onPressed: () => widget.embedded
                //       ? widget.onBack?.call()
                //       : Navigator.pop(context),
                // ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),

          // Form Body
          Expanded(
            key: _bodyKey,
            child: Form(
              key: _formKey,
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                // Bottom padding = the part of the form the keyboard covers
                // (measured, so it also works if a parent already resizes).
                padding: EdgeInsets.fromLTRB(20, 16, 20, 24 + _keyboardOverlap),
                children: [
                  if (widget.embedded) ...[
                    _workDetailsCard(),
                    const SizedBox(height: 16),
                  ],

                  // The client budget hint and the quoted amount field are
                  // intentionally hidden. The quote defaults to the work
                  // post's minimum budget (see _quoteController).
                  const SizedBox(height: 4),

                  // 1. Team Strength
                  _fieldLabel(
                    'Available Team Strength *',
                    'Workers ready to mobilize for this package',
                  ),
                  TextFormField(
                    controller: _teamStrengthController,
                    textInputAction: TextInputAction.next,
                    scrollPadding: const EdgeInsets.only(bottom: 140),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(
                        Icons.groups_outlined,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      hintText: 'e.g. 25 masons and 30 helpers available',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Please specify your team strength'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  // 2. Previous Work / Experience
                  _fieldLabel(
                    'Past Projects & Experience *',
                    'Highlight relevant civil/trade contracts executed',
                  ),
                  TextFormField(
                    controller: _previousWorkController,
                    maxLines: 3,
                    textInputAction: TextInputAction.newline,
                    scrollPadding: const EdgeInsets.only(bottom: 140),
                    decoration: const InputDecoration(
                      hintText:
                          'Mention 2-3 similar past projects, commercial/residential buildings, square footage or client names...',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Please describe past projects'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  // 3. Expertise & Trades
                  _fieldLabel(
                    'Core Specializations',
                    'Select the trades your team excels in',
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ..._commonExpertise.map((exp) {
                        final isSelected = _selectedExpertise.contains(exp);
                        return FilterChip(
                          label: Text(exp),
                          selected: isSelected,
                          selectedColor: AppColors.companyPrimary.withValues(
                            alpha: 0.15,
                          ),
                          checkmarkColor: AppColors.companyPrimary,
                          labelStyle: TextStyle(
                            fontSize: 12.5,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? AppColors.companyPrimary
                                : AppColors.dark,
                          ),
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.companyPrimary
                                : AppColors.border,
                          ),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedExpertise.add(exp);
                              } else {
                                _selectedExpertise.remove(exp);
                              }
                            });
                          },
                        );
                      }),
                      ActionChip(
                        avatar: const Icon(
                          Icons.add_rounded,
                          size: 16,
                          color: AppColors.companyPrimary,
                        ),
                        label: const Text('Add'),
                        labelStyle: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.companyPrimary,
                        ),
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: AppColors.companyPrimary),
                        onPressed: _addCustomExpertise,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 4. Mobilization Timeline
                  _fieldLabel(
                    'Mobilization Timeline',
                    'How fast can your team be on site?',
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _mobilizationTimeline,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(
                        Icons.timer_outlined,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    items: _mobilizationOptions
                        .map(
                          (opt) => DropdownMenuItem(
                            value: opt,
                            child: Text(
                              opt,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _mobilizationTimeline = val);
                      }
                    },
                  ),
                  const SizedBox(height: 16),

                  // 5. Contact Details
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _fieldLabel('Contact Person', null),
                            TextFormField(
                              controller: _contactPersonController,
                              textInputAction: TextInputAction.next,
                              scrollPadding: const EdgeInsets.only(bottom: 160),
                              decoration: const InputDecoration(
                                hintText: 'Lead Engineer / Owner',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _fieldLabel('Phone Number', null),
                            TextFormField(
                              controller: _contactPhoneController,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.done,
                              scrollPadding: const EdgeInsets.only(bottom: 160),
                              decoration: const InputDecoration(
                                hintText: 'Mobile No.',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Fast submit button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitProposal,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.companyPrimary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.send_rounded, size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  widget.embedded
                                      ? 'Submit Application'
                                      : 'Submit Proposal Fast',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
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
        ],
      ),
    );

    return sheet;
  }

  /// Turns one entry of `workPost['roles']` into readable text.
  /// Entries can be plain strings or maps like
  /// {role/name/trade/title: 'Mason', workersRequired: 10}.
  String _requirementLabel(dynamic item) {
    if (item is Map) {
      String name = '';
      for (final key in const ['role', 'name', 'trade', 'title', 'skill']) {
        final v = item[key]?.toString().trim() ?? '';
        if (v.isNotEmpty) {
          name = v;
          break;
        }
      }
      if (name.isEmpty) name = 'Worker';
      final count = item['workersRequired'];
      return count != null ? '$name × $count' : name;
    }
    return item.toString().trim();
  }

  Widget _workDetailsCard() {
    final w = widget.workPost;
    final title = (w['title'] ?? 'Work Package').toString();
    final company = w['company'] is Map
        ? (w['company']['name'] ?? 'Company').toString()
        : 'Company';
    final site = w['site'] is Map
        ? Map<String, dynamic>.from(w['site'] as Map)
        : <String, dynamic>{};
    final siteName = (site['name'] ?? '').toString();
    final city = (site['city'] ?? '').toString();
    final state = (site['state'] ?? '').toString();
    final address = (site['address'] ?? '').toString();
    final location = [
      siteName,
      city,
      state,
    ].where((e) => e.trim().isNotEmpty).join(', ');
    final trade = (w['trade'] ?? '').toString();
    final description = (w['description'] ?? '').toString();
    final budgetMin = w['budgetMin'];
    final budgetMax = w['budgetMax'];
    final duration = w['durationDays'];
    final requirements =
        (w['roles'] as List?)
            ?.map(_requirementLabel)
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];

    Widget tag(String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: AppColors.dark,
        ),
      ),
    );

    Widget requirementChip(String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.companyPrimary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.companyPrimary.withValues(alpha: 0.45),
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: AppColors.dark,
        ),
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            company,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
          if (location.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    location,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (address.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              address,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textMuted,
              ),
            ),
          ],
          if (trade.isNotEmpty || duration != null || budgetMin != null) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (trade.isNotEmpty) tag(trade),
                if (duration != null) tag('$duration days'),
                if (budgetMin != null)
                  tag(
                    budgetMax != null
                        ? '₹$budgetMin - ₹$budgetMax'
                        : '₹$budgetMin',
                  ),
              ],
            ),
          ],
          if (description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(
                fontSize: 12,
                height: 1.35,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (requirements.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Trade requirements',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: requirements.map(requirementChip).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _addCustomExpertise() async {
    var typed = '';
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add expertise'),
        content: TextField(
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'e.g. Waterproofing'),
          onChanged: (v) => typed = v,
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, typed),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty || !mounted) return;

    final existing = _commonExpertise.firstWhere(
      (e) => e.toLowerCase() == trimmed.toLowerCase(),
      orElse: () => '',
    );
    setState(() {
      if (existing.isEmpty) {
        _commonExpertise.add(trimmed);
        _selectedExpertise.add(trimmed);
      } else {
        _selectedExpertise.add(existing);
      }
    });
  }

  Widget _fieldLabel(String label, String? sub) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.dark,
            ),
          ),
          if (sub != null) ...[
            const SizedBox(height: 2),
            Text(
              sub,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}