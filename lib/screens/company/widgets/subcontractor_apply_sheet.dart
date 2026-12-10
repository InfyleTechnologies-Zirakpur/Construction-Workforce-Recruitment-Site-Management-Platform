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

  const SubcontractorApplySheet({
    super.key,
    required this.workPost,
    this.onApplied,
  });

  static Future<bool?> show(
    BuildContext context, {
    required Map<String, dynamic> workPost,
    Function(Map<String, dynamic> updatedPost)? onApplied,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SubcontractorApplySheet(
        workPost: workPost,
        onApplied: onApplied,
      ),
    );
  }

  @override
  State<SubcontractorApplySheet> createState() => _SubcontractorApplySheetState();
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
      text: 'Completed 3 high-rise residential & commercial civil packages in Bangalore & Hyderabad.',
    );
    _contactPersonController = TextEditingController(text: 'K. Subcontractor Lead');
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

    setState(() => _isSubmitting = true);

    final workId = widget.workPost['id']?.toString() ?? '';
    final quotedAmount = num.tryParse(_quoteController.text.trim()) ?? 1500000;

    final rawTeam = _teamStrengthController.text.trim();
    final workersMatch = RegExp(r'\d+').firstMatch(rawTeam);
    final workersAvailable = workersMatch != null ? int.tryParse(workersMatch.group(0)!) : null;
    final proposedDurationDays =
        (widget.workPost['durationDays'] as num?)?.toInt();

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
      updated['applicationCount'] = ((updated['applicationCount'] as num? ?? 0) + 1).toInt();

      if (mounted) {
        widget.onApplied?.call(updated);
        Navigator.pop(context, true);

        final compName = widget.workPost['company']?['name'] ?? 'Company';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF027A48),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Work proposal submitted successfully to $compName!',
                    style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        );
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

  @override
  Widget build(BuildContext context) {
    final title = widget.workPost['title']?.toString() ?? 'Work Package';
    final company = widget.workPost['company']?['name']?.toString() ?? 'Company Client';
    final site = widget.workPost['site'];
    final siteName = site is Map ? '${site['name'] ?? ''}, ${site['city'] ?? ''}' : '';
    final budgetMin = widget.workPost['budgetMin'];
    final budgetMax = widget.workPost['budgetMax'];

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

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Submit Work Proposal',
                        style: TextStyle(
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
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),

          // Form Body
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  // Client budget hint card
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.companyPrimary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.payments_outlined, color: AppColors.companyPrimary, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Client Estimated Budget',
                                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                              Text(
                                (budgetMin != null && budgetMax != null)
                                    ? '₹$budgetMin - ₹$budgetMax'
                                    : '₹15,00,000 - ₹22,00,000',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.dark,
                                ),
                              ),
                              if (siteName.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Site: $siteName',
                                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 1. Quoted Bid Amount
                  _fieldLabel('Your Quoted Package Amount (₹) *', 'Total proposed execution quotation'),
                  TextFormField(
                    controller: _quoteController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.currency_rupee_rounded, size: 18, color: AppColors.textSecondary),
                      hintText: 'e.g. 1850000',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Please enter your quotation amount';
                      if (num.tryParse(v.trim()) == null) return 'Enter a valid numeric amount';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // 2. Team Strength
                  _fieldLabel('Available Team Strength *', 'Workers ready to mobilize for this package'),
                  TextFormField(
                    controller: _teamStrengthController,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.groups_outlined, size: 20, color: AppColors.textSecondary),
                      hintText: 'e.g. 25 masons and 30 helpers available',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Please specify your team strength' : null,
                  ),
                  const SizedBox(height: 16),

                  // 3. Previous Work / Experience
                  _fieldLabel('Past Projects & Experience *', 'Highlight relevant civil/trade contracts executed'),
                  TextFormField(
                    controller: _previousWorkController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Mention 2-3 similar past projects, commercial/residential buildings, square footage or client names...',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Please describe past projects' : null,
                  ),
                  const SizedBox(height: 16),

                  // 4. Expertise & Trades
                  _fieldLabel('Core Specializations', 'Select the trades your team excels in'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _commonExpertise.map((exp) {
                      final isSelected = _selectedExpertise.contains(exp);
                      return FilterChip(
                        label: Text(exp),
                        selected: isSelected,
                        selectedColor: AppColors.companyPrimary.withValues(alpha: 0.15),
                        checkmarkColor: AppColors.companyPrimary,
                        labelStyle: TextStyle(
                          fontSize: 12.5,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected ? AppColors.companyPrimary : AppColors.dark,
                        ),
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: isSelected ? AppColors.companyPrimary : AppColors.border,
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
                    }).toList(),
                  ),
                  const SizedBox(height: 16),

                  // 5. Mobilization Timeline
                  _fieldLabel('Mobilization Timeline', 'How fast can your team be on site?'),
                  DropdownButtonFormField<String>(
                    initialValue: _mobilizationTimeline,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.timer_outlined, size: 20, color: AppColors.textSecondary),
                    ),
                    items: _mobilizationOptions
                        .map((opt) => DropdownMenuItem(value: opt, child: Text(opt, style: const TextStyle(fontSize: 14))))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _mobilizationTimeline = val);
                    },
                  ),
                  const SizedBox(height: 16),

                  // 6. Contact Details
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _fieldLabel('Contact Person', null),
                            TextFormField(
                              controller: _contactPersonController,
                              decoration: const InputDecoration(hintText: 'Lead Engineer / Owner'),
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
                              decoration: const InputDecoration(hintText: 'Mobile No.'),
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
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.send_rounded, size: 18),
                                SizedBox(width: 8),
                                Text(
                                  'Submit Proposal Fast',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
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
              style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
