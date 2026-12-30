import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/portal_widgets.dart';
import '../../../core/widgets/skeleton/company_portal_skeletons.dart';
import '../chat/chat_controller.dart';
import '../chat/company_chat_detail_view.dart';
import '../projects/projects_controller.dart';
import '../tenders/tender_controller.dart';
import 'hiring_controller.dart';
import 'hiring_post_card.dart';
import 'manage_work_applicants_view.dart';
import 'post_job_view.dart';
import 'subcontract_work_card.dart';

/// Searchable bottom-sheet list used to pick a trade.
/// Typing something that is not in the list offers an
/// "Add “…” as custom trade" row. Pops with the chosen trade.
class _TradePickerSheet extends StatefulWidget {
  const _TradePickerSheet({
    required this.options,
    required this.selected,
    this.title = 'Select primary trade',
  });

  final List<String> options;
  final String selected;
  final String title;

  @override
  State<_TradePickerSheet> createState() => _TradePickerSheetState();
}

class _TradePickerSheetState extends State<_TradePickerSheet> {
  final _searchCtrl = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final height = (media.size.height - media.viewInsets.bottom) * 0.8;
    final q = _q.trim();
    final qLower = q.toLowerCase();
    final filtered = widget.options
        .where((t) => qLower.isEmpty || t.toLowerCase().contains(qLower))
        .toList();
    final exact = widget.options.any((t) => t.toLowerCase() == qLower);
    final canAddCustom = q.isNotEmpty && !exact;

    return Theme(
      data: AppTheme.companyTheme(context),
      child: Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: SizedBox(
          height: height,
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.dark,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  controller: _searchCtrl,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onChanged: (v) => setState(() => _q = v),
                  onSubmitted: (v) {
                    final t = v.trim();
                    if (t.isEmpty) return;
                    // Enter picks the best match or adds the custom value.
                    Navigator.pop(
                      context,
                      filtered.isNotEmpty && !canAddCustom ? filtered.first : t,
                    );
                  },
                  decoration: InputDecoration(
                    hintText: 'Search or type a custom trade',
                    isDense: true,
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: q.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _q = '');
                            },
                          ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                  children: [
                    if (canAddCustom)
                      ListTile(
                        leading: const Icon(
                          Icons.add_circle_outline_rounded,
                          color: AppColors.companyPrimaryDark,
                        ),
                        title: Text(
                          'Add “$q” as custom trade',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.companyPrimaryDark,
                          ),
                        ),
                        onTap: () => Navigator.pop(context, q),
                      ),
                    if (filtered.isEmpty && !canAddCustom)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: Text(
                            'No trades found',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ...filtered.map((t) {
                      final isSel =
                          t.toLowerCase() == widget.selected.toLowerCase();
                      return ListTile(
                        dense: true,
                        title: Text(
                          t,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: isSel
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: AppColors.dark,
                          ),
                        ),
                        trailing: isSel
                            ? const Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.companyPrimary,
                                size: 20,
                              )
                            : null,
                        onTap: () => Navigator.pop(context, t),
                      );
                    }),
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

class HiringView extends StatefulWidget {
  /// When set (0 = Jobs, 1 = Subcontract, 2 = Chats), the view is locked to
  /// that section and the top segmented switcher is hidden. Used for role
  /// bottom-navigation tabs (for example HR's Job Seeker, Subcontractor and
  /// Chats tabs).
  final int? lockedTab;
  final bool showBackButton;

  const HiringView({super.key, this.lockedTab, this.showBackButton = false});

  @override
  State<HiringView> createState() => _HiringViewState();
}

class _HiringViewState extends State<HiringView> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _chatTypeFilter = 'all'; // all | job | subcontractor
  String _chatStatusFilter = 'all'; // all | unread | shortlisted | hired
  String _chatTagFilter = ''; // empty = all tags

  static const _suggestedChatTags = <String>[
    'Priority',
    'Follow Up',
    'Site Visit',
    'Rate Negotiating',
    'Verified',
    'Ready to Join',
  ];

  double _sp(BuildContext context, double size) =>
      size * (MediaQuery.sizeOf(context).width / 390).clamp(0.85, 1.15);

  InputDecoration _dec(
    String label, {
    String? hint,
    String? prefix,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label.isEmpty ? null : label,
      hintText: hint,
      prefixText: prefix,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      prefixIcon: prefixIcon,
      prefixIconConstraints: prefixIcon != null
          ? const BoxConstraints(minWidth: 36, minHeight: 36)
          : null,
      suffixIcon: suffixIcon,
      suffixIconConstraints: suffixIcon != null
          ? const BoxConstraints(minWidth: 36, minHeight: 36)
          : null,
    );
  }

  String _formatOptionLabel(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (!trimmed.contains('_')) {
      return trimmed[0].toUpperCase() + trimmed.substring(1);
    }
    return trimmed
        .split('_')
        .where((e) => e.isNotEmpty)
        .map((e) => e[0].toUpperCase() + e.substring(1))
        .join(' ');
  }

  List<DropdownMenuItem<String>> _dropdownItems(
    Iterable<String> values, {
    String Function(String)? labelOf,
  }) {
    final seen = <String>{};
    final items = <DropdownMenuItem<String>>[];
    for (final raw in values) {
      final v = raw.trim();
      if (v.isEmpty || !seen.add(v)) continue;
      items.add(
        DropdownMenuItem<String>(
          value: v,
          child: Text(
            labelOf?.call(v) ?? v,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }
    return items;
  }

  Widget _dropdown<T>({
    Key? fieldKey,
    required BuildContext context,
    required String label,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?>? onChanged,
    String? hint,
    Widget? prefixIcon,
  }) {
    final hasMatch = value != null && items.any((item) => item.value == value);
    return DropdownButtonFormField<T>(
      key: fieldKey,
      initialValue: hasMatch ? value : null,
      isExpanded: true,
      menuMaxHeight: MediaQuery.sizeOf(context).height * 0.4,
      borderRadius: BorderRadius.circular(12),
      dropdownColor: Colors.white,
      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
      style: const TextStyle(fontSize: 12.5, color: AppColors.dark),
      decoration: _dec(label, hint: hint, prefixIcon: prefixIcon),
      hint: hint != null
          ? Text(
              hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
              ),
            )
          : null,
      items: items,
      onChanged: onChanged,
    );
  }

  Widget _sheetSectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 10),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.4,
        color: AppColors.textMuted,
      ),
    ),
  );

  bool _shouldStackPair(BuildContext context, double maxWidth) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return maxWidth < 320 * textScale;
  }
  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matches(Map<String, dynamic> item, List<dynamic> fields) {
    if (_query.isEmpty) return true;
    final haystack = fields
        .map((f) => f?.toString() ?? '')
        .join(' ')
        .toLowerCase();
    return haystack.contains(_query);
  }

  void _onSearchChanged(String value) {
    setState(() => _query = value.trim().toLowerCase());
  }

  static const _trades = [
    'Brickwork',
    'Plaster Work',
    'Paint Work',
    'Tile Work',
    'Steel Fixing',
    'Plumbing',
    'Electrical',
    'Waterproofing',
    'Flooring',
    'False Ceiling',
    'Carpentry',
    'Welding & Fabrication',
    'Shuttering',
    'Concrete Work',
    'Glazing',
    'Fire Fighting',
    'HVAC',
  ];

  /// Custom trades added by the user while posting work (kept for the session
  /// so they show up in the picker next time).
  static final List<String> _customTrades = [];

  /// Role suggestions used by the trade-requirements search.
  static const _tradeRoles = [
    'Mason',
    'Helper',
    'Carpenter',
    'Painter',
    'Plumber',
    'Electrician',
    'Steel Fixer',
    'Bar Bender',
    'Waterproofing',
    'Supervisor',
    'Fitter',
    'Welder',
  ];

  static const _categories = [
    'Engineers',
    'Operators',
    'Drivers',
    'Supervisors',
    'Technicians',
  ];

  static const _jobTypes = ['Full-time', 'Part-time', 'Contract'];

  // Predefined skills for job posting
  static const _predefinedSkills = [
    'Brickwork',
    'Plastering',
    'Blockwork',
    'Concrete Work',
    'Shuttering',
    'Bar Bending',
    'Steel Fixing',
    'Formwork',
    'Scaffolding',
    'Painting',
    'Tiling',
    'Waterproofing',
    'Plumbing',
    'Electrical',
    'Carpentry',
    'Masonry',
    'Excavation',
    'Surveying',
    'Supervision',
    'Quality Control',
    'Safety Officer',
    'Machine Operation',
    'Crane Operation',
    'Heavy Equipment',
    'Estimation',
    'Project Management',
    'Site Management',
    'Quantity Surveying',
    'AutoCAD',
    'Revit',
    'BIM',
  ];

  // Predefined role types
  static const _roleTypes = [
    'mason',
    'carpenter',
    'electrician',
    'plumber',
    'welder',
    'painter',
    'tiler',
    'steel_fixer',
    'shuttering_carpenter',
    'bar_bender',
    'scaffolder',
    'crane_operator',
    'excavator_operator',
    'loader_operator',
    'concrete_pump_operator',
    'foreman',
    'supervisor',
    'site_engineer',
    'project_manager',
    'quantity_surveyor',
    'estimator',
    'safety_officer',
    'quality_engineer',
    'store_keeper',
    'document_controller',
    'cad_operator',
    'bim_modeler',
  ];

  // Predefined job types
  static const _jobTypeOptions = [
    'Site Work',
    'Office Work',
    'Remote',
    'Hybrid',
    'Field Work',
    'Workshop',
    'Fabrication',
    'Installation',
    'Maintenance',
    'Construction',
    'Renovation',
    'Demolition',
    'Civil Works',
    'Structural Works',
    'Finishing Works',
    'MEP Works',
    'Interior Works',
    'Exterior Works',
  ];

  // ───────────────────────── JOB SHEET ─────────────────────────
  void _openPostJobSheet(
    BuildContext context,
    HiringController ctrl, {
    Map<String, dynamic>? existing,
  }) {
    final titleCtrl = TextEditingController(
      text: existing?['title']?.toString() ?? '',
    );
    final locCtrl = TextEditingController(
      text: existing?['location']?.toString() ?? '',
    );
    final descCtrl = TextEditingController(
      text: existing?['description']?.toString() ?? '',
    );
    final compCtrl = TextEditingController(
      text: (existing?['compensation'] ?? existing?['dailyPay'] ?? '')
          .toString(),
    );
    final workforceCtrl = TextEditingController(
      text: existing?['workforceRequired']?.toString() ?? '',
    );
    final projectTypeCtrl = TextEditingController(
      text: existing?['projectType']?.toString() ?? '',
    );
    final expLevelCtrl = TextEditingController(
      text: existing?['experienceLevel']?.toString() ?? '',
    );
    final expReqCtrl = TextEditingController(
      text: existing?['experienceRequired']?.toString() ?? '',
    );
    final customSkillCtrl = TextEditingController();

    // Skills state - multi-select with predefined + custom
    final selectedSkills = <String>{};
    if (existing?['skills'] is List) {
      for (final s in (existing!['skills'] as List)) {
        final v = s.toString().trim();
        if (v.isNotEmpty) selectedSkills.add(v);
      }
    }

    var category = existing == null
        ? 'Engineers'
        : _jobCategory(existing).trim();
    var type = existing == null ? 'Full-time' : _jobType(existing).trim();
    var status = (existing?['status']?.toString() ?? 'published')
        .trim()
        .toLowerCase();
    var roleType = (existing?['type']?.toString() ?? '').trim();
    var jobType = (existing?['jobType']?.toString() ?? '').trim();
    if (category.isEmpty) category = _categories.first;
    if (type.isEmpty) type = _jobTypes.first;
    if (status.isEmpty) status = 'published';

    // AI Description Generator
    bool isGeneratingDesc = false;
    Future<void> generateDescription(StateSetter setSheetState) async {
      final title = titleCtrl.text.trim();
      final location = locCtrl.text.trim();
      if (title.isEmpty || location.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please fill in Job Title and Location first'),
          ),
        );
        return;
      }

      setSheetState(() => isGeneratingDesc = true);
      try {
        final skills = selectedSkills.join(',');

        final queryParams = <String, String>{
          'title': title,
          'location': location,
          if (skills.isNotEmpty) 'skills': skills,
          if (compCtrl.text.trim().isNotEmpty)
            'compensation': compCtrl.text.trim(),
          if (workforceCtrl.text.trim().isNotEmpty)
            'workforceRequired': workforceCtrl.text.trim(),
          if (projectTypeCtrl.text.trim().isNotEmpty)
            'projectType': projectTypeCtrl.text.trim(),
          if (expLevelCtrl.text.trim().isNotEmpty)
            'experienceLevel': expLevelCtrl.text.trim(),
          if (category.isNotEmpty) 'category': category,
          if (type.isNotEmpty) 'employmentType': type,
          if (jobType.isNotEmpty) 'jobType': jobType,
          if (roleType.isNotEmpty) 'type': roleType,
          if (expReqCtrl.text.trim().isNotEmpty)
            'experienceRequired': expReqCtrl.text.trim(),
        };

        final desc = await ctrl.generateJobDescription(queryParams);
        if (!context.mounted) return;
        if (desc != null && desc.isNotEmpty) {
          descCtrl.text = desc;
          setSheetState(() {}); // Refresh the text field
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Description generated ✓'),
              backgroundColor: AppColors.success,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to generate description'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to generate: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      } finally {
        setSheetState(() => isGeneratingDesc = false);
      }
    }

    String? formError;
    var saving = false;

    showPortalSheet(
      context,
      title: existing == null ? 'Post a job' : 'Edit job',
      subtitle: 'Publish a role and collect applications.',
      builder: (ctx) => StatefulBuilder(
        builder: (sbCtx, setSheetState) => LayoutBuilder(
          builder: (layoutCtx, constraints) {
            const gap = 10.0;
            final twoColumns = !_shouldStackPair(
              layoutCtx,
              constraints.maxWidth,
            );
            final half = twoColumns
                ? (constraints.maxWidth - gap) / 2
                : constraints.maxWidth;

            Widget grid(List<Widget> children) => Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final child in children)
                  SizedBox(width: half, child: child),
              ],
            );

            Widget input(
              TextEditingController controller,
              String label, {
              String? hint,
              bool number = false,
              String? prefix,
            }) => TextField(
              controller: controller,
              keyboardType: number ? TextInputType.number : null,
              textInputAction: TextInputAction.next,
              decoration: _dec(label, hint: hint, prefix: prefix),
            );

            Widget dropdown({
              required String label,
              required String? value,
              required List<String> options,
              required ValueChanged<String?> onChanged,
              String Function(String)? labelOf,
            }) => _dropdown<String>(
              context: layoutCtx,
              label: label,
              value: value,
              items: _dropdownItems([
                ...options,
                if (value != null && value.trim().isNotEmpty) value,
              ], labelOf: labelOf),
              onChanged: onChanged,
            );

            void addSkill(String value) {
              final skill = value.trim();
              if (skill.isEmpty) return;
              setSheetState(() {
                if (!selectedSkills.contains(skill)) selectedSkills.add(skill);
                customSkillCtrl.clear();
                formError = null;
              });
            }

            Future<void> submit() async {
              String? error;
              if (titleCtrl.text.trim().isEmpty) {
                error = 'Enter a job title.';
              } else if (locCtrl.text.trim().isEmpty) {
                error = 'Enter a location.';
              } else if (selectedSkills.isEmpty) {
                error = 'Add at least one skill.';
              } else if (descCtrl.text.trim().isEmpty) {
                error = 'Enter a job description.';
              }
              if (error != null) {
                setSheetState(() => formError = error);
                return;
              }

              String? optional(TextEditingController c) =>
                  c.text.trim().isEmpty ? null : c.text.trim();

              final payload = {
                'title': titleCtrl.text.trim(),
                'location': locCtrl.text.trim(),
                'skills': selectedSkills.toList(),
                'description': descCtrl.text.trim(),
                'compensation': int.tryParse(compCtrl.text.trim()),
                'workforceRequired': int.tryParse(workforceCtrl.text.trim()),
                'projectType': optional(projectTypeCtrl),
                'experienceLevel': optional(expLevelCtrl),
                'category': category,
                'employmentType': type,
                'jobType': jobType.isNotEmpty ? jobType : null,
                'type': roleType.isNotEmpty ? roleType : null,
                'experienceRequired': optional(expReqCtrl),
                'status': status,
              };
              payload.removeWhere(
                (k, v) => v == null || (v is List && v.isEmpty),
              );

              setSheetState(() {
                saving = true;
                formError = null;
              });
              try {
                if (existing == null) {
                  await ctrl.createJob(payload);
                } else {
                  await ctrl.updateJob(existing['id'].toString(), payload);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (!ctx.mounted) return;
                setSheetState(() {
                  saving = false;
                  formError = 'Could not save job: $e';
                });
              }
            }

            final suggestions = _predefinedSkills
                .where((s) => !selectedSkills.contains(s))
                .toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Basics ──
                input(
                  titleCtrl,
                  'Job title *',
                  hint: 'Mason - Brickwork & Plastering',
                ),
                const SizedBox(height: gap),
                input(locCtrl, 'Location *', hint: 'Andheri West, Mumbai'),

                // ── Skills: one field for both typing and picking ──
                _sheetSectionTitle('Skills *'),
                TextField(
                  controller: customSkillCtrl,
                  textInputAction: TextInputAction.done,
                  onSubmitted: addSkill,
                  decoration: _dec(
                    '',
                    hint: 'Type a skill or pick from the list',
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Add typed skill',
                          icon: const Icon(Icons.add_rounded, size: 20),
                          onPressed: () => addSkill(customSkillCtrl.text),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Suggested skills',
                          enabled: suggestions.isNotEmpty,
                          icon: const Icon(
                            Icons.arrow_drop_down_rounded,
                            size: 24,
                          ),
                          constraints: BoxConstraints(
                            maxHeight: MediaQuery.sizeOf(layoutCtx).height * 0.35,
                          ),
                          onSelected: addSkill,
                          itemBuilder: (_) => [
                            for (final s in suggestions)
                              PopupMenuItem(
                                value: s,
                                child: Text(
                                  s,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (selectedSkills.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final skill in selectedSkills)
                        InputChip(
                          label: Text(
                            skill,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          labelStyle: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.companyPrimaryDark,
                          ),
                          backgroundColor: AppColors.companyTagBackground,
                          side: const BorderSide(
                            color: AppColors.companyBorder,
                          ),
                          deleteIcon: const Icon(Icons.close_rounded, size: 14),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          onDeleted: () => setSheetState(
                            () => selectedSkills.remove(skill),
                          ),
                        ),
                    ],
                  ),
                ],

                // ── Description ──
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 4),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'DESCRIPTION *',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: isGeneratingDesc
                            ? null
                            : () => generateDescription(setSheetState),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.companyPrimaryDark,
                        ),
                        icon: isGeneratingDesc
                            ? const CompanyMiniSkeleton(size: 14)
                            : const Icon(Icons.auto_awesome, size: 15),
                        label: Text(
                          isGeneratingDesc ? 'Generating…' : 'AI Generate',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                TextField(
                  controller: descCtrl,
                  minLines: 3,
                  maxLines: 6,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _dec(
                    '',
                    hint: 'Responsibilities and requirements…',
                  ),
                ),

                // ── Pay and openings ──
                _sheetSectionTitle('Pay & openings'),
                grid([
                  input(
                    compCtrl,
                    'Daily pay',
                    hint: '800',
                    number: true,
                    prefix: '₹ ',
                  ),
                  input(workforceCtrl, 'Openings', hint: '5', number: true),
                ]),

                // ── Job details ──
                _sheetSectionTitle('Job details'),
                grid([
                  dropdown(
                    label: 'Category',
                    value: category,
                    options: _categories,
                    onChanged: (v) =>
                        setSheetState(() => category = v ?? category),
                  ),
                  dropdown(
                    label: 'Employment type',
                    value: type,
                    options: _jobTypes,
                    onChanged: (v) => setSheetState(() => type = v ?? type),
                  ),
                  dropdown(
                    label: 'Job type',
                    value: jobType.isNotEmpty ? jobType : null,
                    options: _jobTypeOptions,
                    onChanged: (v) => setSheetState(() => jobType = v ?? ''),
                  ),
                  dropdown(
                    label: 'Role type',
                    value: roleType.isNotEmpty ? roleType : null,
                    options: _roleTypes,
                    labelOf: _formatOptionLabel,
                    onChanged: (v) => setSheetState(() => roleType = v ?? ''),
                  ),
                  input(projectTypeCtrl, 'Project type', hint: 'Residential'),
                  input(expLevelCtrl, 'Experience level', hint: '3+ years'),
                  input(expReqCtrl, 'Experience required', hint: '3+ years'),
                ]),

                // ── Status ──
                _sheetSectionTitle('Status'),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final (value, label) in [
                      if (status == 'active') ('active', 'Active'),
                      ('published', 'Published'),
                      ('draft', 'Draft'),
                      ('closed', 'Closed'),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: status == value,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        onSelected: (_) =>
                            setSheetState(() => status = value),
                      ),
                  ],
                ),

                if (formError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    formError!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.error,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: saving ? null : submit,
                    child: saving
                        ? const CompanySkeletonButtonContent(width: 96)
                        : Text(existing == null ? 'Post job' : 'Save changes'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ───────────────────────── WORK SHEET ─────────────────────────
  void _openPostWorkSheet(
    BuildContext context,
    HiringController ctrl, {
    Map<String, dynamic>? existing,
  }) {
    final titleCtrl = TextEditingController(
      text: existing?['title']?.toString() ?? '',
    );
    final descCtrl = TextEditingController(
      text:
          existing?['description']?.toString() ??
          existing?['scope']?.toString() ??
          '',
    );
    final siteNameCtrl = TextEditingController(
      text:
          existing?['site']?.toString() ??
          existing?['siteName']?.toString() ??
          '',
    );
    final siteLocationCtrl = TextEditingController(
      text:
          existing?['siteLocation']?.toString() ??
          existing?['location']?.toString() ??
          '',
    );
    final projectNameCtrl = TextEditingController(
      text: existing?['projectName']?.toString() ?? '',
    );
    final cityCtrl = TextEditingController(
      text: existing?['city']?.toString() ?? '',
    );
    final stateCtrl = TextEditingController(
      text: existing?['state']?.toString() ?? '',
    );
    final siteAddressCtrl = TextEditingController(
      text: existing?['siteAddress']?.toString() ?? '',
    );

    // Trade requirements: name field + optional quantity, shown as chips.
    final tradeReqCtrl = TextEditingController();
    final reqQtyCtrl = TextEditingController();
    var reqQuery = '';
    final requirementChips = <String>[
      ...(existing?['tradeRequirements']?.toString() ?? '')
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty),
    ];

    // "Mason 4" -> "Mason" (used to avoid duplicate requirements)
    String reqName(String chip) =>
        chip.replaceFirst(RegExp(r'\s+\d+$'), '').trim();

    String buildReqLabel(String name) {
      final n = name.trim();
      final qty = int.tryParse(reqQtyCtrl.text.trim());
      return (qty != null && qty > 0) ? '$n $qty' : n;
    }

    void addRequirement(String name, StateSetter setSheetState) {
      final n = name.trim();
      if (n.isEmpty) return;
      final label = buildReqLabel(n);
      setSheetState(() {
        requirementChips.removeWhere(
          (c) => reqName(c).toLowerCase() == reqName(label).toLowerCase(),
        );
        requirementChips.add(label);
        tradeReqCtrl.clear();
        reqQtyCtrl.clear();
        reqQuery = '';
      });
    }

    final durCtrl = TextEditingController(
      text: existing?['duration']?.toString() ?? '',
    );
    var trade = existing?['trade']?.toString() ?? 'Plaster Work';
    var posting = false;
    trade = trade.trim();

    final projectsCtrl = Get.isRegistered<ProjectsController>()
        ? Get.find<ProjectsController>()
        : null;
    final sites = projectsCtrl?.sites ?? const <Map<String, dynamic>>[];
    final projects = projectsCtrl?.projects ?? const <Map<String, dynamic>>[];
    var selectedSiteId = existing?['siteId']?.toString() ?? '';

    showPortalSheet(
      context,
      title: existing == null
          ? 'Post subcontract work'
          : 'Edit subcontract work',
      subtitle: 'Brickwork, plaster, paint, tile work and more.',
      builder: (ctx) => StatefulBuilder(
        builder: (sbCtx, setSheetState) {
          // All trades the picker can show: built-in + custom + current value.
          List<String> tradeOptions() {
            final seen = <String>{};
            final all = <String>[];
            for (final t in [..._trades, ..._customTrades, trade]) {
              final v = t.trim();
              if (v.isEmpty) continue;
              if (seen.add(v.toLowerCase())) all.add(v);
            }
            return all;
          }

          // Suggestions for the requirement chips (trades + roles).
          List<String> requirementSuggestions() {
            final q = reqQuery.trim().toLowerCase();
            final taken = requirementChips
                .map((c) => reqName(c).toLowerCase())
                .toSet();
            final seen = <String>{};
            final out = <String>[];
            for (final t in [..._trades, ..._customTrades, ..._tradeRoles]) {
              final key = t.toLowerCase();
              if (!seen.add(key)) continue;
              if (taken.contains(key)) continue;
              if (q.isNotEmpty && !key.contains(q)) continue;
              out.add(t);
            }
            return out.take(q.isEmpty ? 10 : 8).toList();
          }

          final reqText = tradeReqCtrl.text.trim();
          final suggestions = requirementSuggestions();
          final hasExactSuggestion = [
            ..._trades,
            ..._customTrades,
            ..._tradeRoles,
          ].any((t) => t.toLowerCase() == reqText.toLowerCase());

          return LayoutBuilder(
            builder: (layoutCtx, constraints) {
              const gap = 10.0;
              final twoColumns = !_shouldStackPair(
                layoutCtx,
                constraints.maxWidth,
              );
              final half = twoColumns
                  ? (constraints.maxWidth - gap) / 2
                  : constraints.maxWidth;

              Widget grid(List<Widget> children) => Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final child in children)
                    SizedBox(width: half, child: child),
                ],
              );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: _dec(
                      'Title *',
                      hint: 'Brickwork — Block C, floors 4–8',
                    ),
                  ),
                  const SizedBox(height: gap),
                  TextField(
                    controller: descCtrl,
                    minLines: 3,
                    maxLines: 5,
                    decoration: _dec(
                      'Description',
                      hint: 'Quantum, inclusions and material scope…',
                    ),
                  ),
                  if (sites.isNotEmpty) ...[
                    _sheetSectionTitle('Site & Location'),
                    _dropdown<String>(
                      context: layoutCtx,
                      label: 'Select site',
                      hint: 'Auto-fills site details',
                      value:
                          sites.any((s) => s['id'].toString() == selectedSiteId)
                          ? selectedSiteId
                          : null,
                      items: sites
                          .map(
                            (s) => DropdownMenuItem(
                              value: s['id'].toString(),
                              child: Text(
                                (s['name'] ?? 'Site').toString(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        Map<String, dynamic>? site;
                        for (final s in sites) {
                          if (s['id'].toString() == (v ?? '')) {
                            site = s;
                            break;
                          }
                        }
                        setSheetState(() {
                          selectedSiteId = v ?? '';
                          if (site == null) return;
                          siteNameCtrl.text = (site['name'] ?? '').toString();
                          var projectName = (site['projectName'] ?? '')
                              .toString();
                          if (projectName.isEmpty) {
                            for (final p in projects) {
                              if (p['id'].toString() ==
                                  (site['projectId'] ?? '').toString()) {
                                projectName = (p['name'] ?? '').toString();
                                break;
                              }
                            }
                          }
                          if (projectName.isNotEmpty) {
                            projectNameCtrl.text = projectName;
                          }
                          final city = (site['city'] ?? '').toString();
                          if (city.isNotEmpty) cityCtrl.text = city;
                          final state = (site['state'] ?? '').toString();
                          if (state.isNotEmpty) stateCtrl.text = state;
                          final address =
                              (site['address'] ?? site['location'] ?? '')
                                  .toString();
                          if (address.isNotEmpty) {
                            siteAddressCtrl.text = address;
                            siteLocationCtrl.text = address;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: gap),
                  ] else
                    _sheetSectionTitle('Site & Location'),
                  grid([
                    TextField(
                      controller: siteNameCtrl,
                      decoration: _dec(
                        'Site',
                        hint: 'Block C — Andheri site',
                      ),
                    ),
                    TextField(
                      controller: projectNameCtrl,
                      decoration: _dec(
                        'Project name',
                        hint: 'Skyline Residency',
                      ),
                    ),
                    TextField(
                      controller: cityCtrl,
                      decoration: _dec('City', hint: 'Mumbai'),
                    ),
                    TextField(
                      controller: stateCtrl,
                      decoration: _dec('State', hint: 'Maharashtra'),
                    ),
                  ]),
                  const SizedBox(height: gap),
                  TextField(
                    controller: siteLocationCtrl,
                    decoration: _dec(
                      'Site location',
                      hint: 'Andheri West, Mumbai',
                    ),
                  ),
                  const SizedBox(height: gap),
                  TextField(
                    controller: siteAddressCtrl,
                    maxLines: 2,
                    decoration: _dec(
                      'Site address',
                      hint: 'Plot 12, SV Road, Andheri West',
                    ),
                  ),
                  _sheetSectionTitle('Primary trade & duration'),
                  // ── Primary trade: searchable list + custom entry ──────────
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      final picked = await showModalBottomSheet<String>(
                        context: sbCtx,
                        isScrollControlled: true,
                        useSafeArea: true,
                        backgroundColor: Colors.white,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                        ),
                        builder: (_) => _TradePickerSheet(
                          title: 'Select primary trade',
                          options: tradeOptions(),
                          selected: trade,
                        ),
                      );
                      final value = picked?.trim() ?? '';
                      if (value.isEmpty) return;
                      setSheetState(() {
                        trade = value;
                        final known = [
                          ..._trades,
                          ..._customTrades,
                        ].any((t) => t.toLowerCase() == value.toLowerCase());
                        if (!known) _customTrades.add(value);
                      });
                    },
                    child: InputDecorator(
                      isEmpty: false,
                      decoration: _dec(
                        'Primary trade',
                        prefixIcon: const Icon(
                          Icons.handyman_outlined,
                          size: 20,
                        ),
                        suffixIcon: const Icon(Icons.search_rounded, size: 20),
                      ).copyWith(
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                      ),
                      child: trade.isEmpty
                          ? const Text(
                              'Tap to search or add a custom trade',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textMuted,
                              ),
                            )
                          : Align(
                              alignment: Alignment.centerLeft,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: constraints.maxWidth - 96,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.companyTagBackground,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.companyBorder,
                                    ),
                                  ),
                                  child: Text(
                                    trade,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.companyPrimaryDark,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: gap),
                  TextField(
                    controller: durCtrl,
                    decoration: _dec('Duration', hint: '45 days'),
                  ),

                  // ── Trade requirements: chips ──────────────────────────────
                  Padding(
                    padding: const EdgeInsets.only(top: 16, bottom: 8),
                    child: Row(
                      children: [
                        const Text(
                          'TRADE REQUIREMENTS',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${requirementChips.length} added',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!twoColumns) ...[
                    TextField(
                      controller: tradeReqCtrl,
                      textInputAction: TextInputAction.done,
                      onChanged: (v) => setSheetState(() => reqQuery = v),
                      onSubmitted: (v) => addRequirement(v, setSheetState),
                      decoration: _dec(
                        'Search or add a trade / role',
                        hint: 'Mason, Helper, custom…',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: reqQtyCtrl,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => addRequirement(
                              tradeReqCtrl.text,
                              setSheetState,
                            ),
                            decoration: _dec('Qty', hint: '4'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 38),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          onPressed: () =>
                              addRequirement(tradeReqCtrl.text, setSheetState),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add'),
                        ),
                      ],
                    ),
                  ] else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: tradeReqCtrl,
                            textInputAction: TextInputAction.done,
                            onChanged: (v) => setSheetState(() => reqQuery = v),
                            onSubmitted: (v) => addRequirement(v, setSheetState),
                            decoration: _dec(
                              'Search or add a trade / role',
                              hint: 'Mason, Helper, custom…',
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: reqQtyCtrl,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => addRequirement(
                              tradeReqCtrl.text,
                              setSheetState,
                            ),
                            decoration: _dec('Qty', hint: '4'),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: 'Add requirement',
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.companyPrimary,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.add_rounded, size: 20),
                          onPressed: () =>
                              addRequirement(tradeReqCtrl.text, setSheetState),
                        ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  // Tap a suggestion to add it as a chip straight away.
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (reqText.isNotEmpty && !hasExactSuggestion)
                        ActionChip(
                          avatar: const Icon(
                            Icons.add_circle_outline_rounded,
                            size: 16,
                            color: AppColors.companyPrimaryDark,
                          ),
                          label: Text(
                            'Add “$reqText”',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.companyPrimaryDark,
                            ),
                          ),
                          side: const BorderSide(
                            color: AppColors.companyPrimary,
                          ),
                          backgroundColor: Colors.white,
                          onPressed: () =>
                              addRequirement(reqText, setSheetState),
                        ),
                      ...suggestions.map(
                        (t) => ActionChip(
                          label: Text(t, style: const TextStyle(fontSize: 12)),
                          onPressed: () => addRequirement(t, setSheetState),
                        ),
                      ),
                    ],
                  ),
                  if (requirementChips.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: requirementChips
                          .map(
                            (c) => InputChip(
                              label: Text(
                                c,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.companyPrimaryDark,
                                ),
                              ),
                              deleteIcon: const Icon(Icons.close, size: 16),
                              backgroundColor: AppColors.companyTagBackground,
                              side: const BorderSide(
                                color: AppColors.companyBorder,
                              ),
                              onDeleted: () => setSheetState(
                                () => requirementChips.remove(c),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ] else
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'No requirements added yet. Tap a suggestion or type your own.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: posting
                          ? null
                          : () async {
                              if (titleCtrl.text.trim().isEmpty) return;
                              final pending = tradeReqCtrl.text.trim();
                              final payload = <String, dynamic>{
                                'trade': trade,
                                'title': titleCtrl.text.trim(),
                                'description': descCtrl.text.trim(),
                                'scope': descCtrl.text.trim(),
                                'siteId': selectedSiteId.isEmpty
                                    ? null
                                    : selectedSiteId,
                                'site': siteNameCtrl.text.trim(),
                                'siteLocation': siteLocationCtrl.text.trim(),
                                'location': siteLocationCtrl.text.trim(),
                                'projectName': projectNameCtrl.text.trim(),
                                'city': cityCtrl.text.trim(),
                                'state': stateCtrl.text.trim(),
                                'siteAddress': siteAddressCtrl.text.trim(),
                                'tradeRequirements': [
                                  ...requirementChips,
                                  // include anything typed but not yet added
                                  if (pending.isNotEmpty)
                                    buildReqLabel(pending),
                                ].join(', '),
                                'duration': durCtrl.text.trim(),
                              };
                              setSheetState(() => posting = true);
                              try {
                                if (existing == null) {
                                  await ctrl.createWorkPost(payload);
                                } else {
                                  await ctrl.updateWorkPost(
                                    existing['id'].toString(),
                                    payload,
                                  );
                                }
                                if (ctx.mounted) Navigator.pop(ctx);
                              } catch (e) {
                                if (!ctx.mounted) return;
                                setSheetState(() => posting = false);
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Could not save work post: $e',
                                    ),
                                  ),
                                );
                              }
                            },
                      child: posting
                          ? const CompanySkeletonButtonContent(width: 96)
                          : Text(
                              existing == null ? 'Post work' : 'Save changes',
                            ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  // ───────────────────────── APPLICANT CHAT ─────────────────────────
  void _openApplicantChat(
    BuildContext context,
    HiringController ctrl,
    Map<String, dynamic> thread,
  ) {
    final key = thread['key'].toString();
    final msgCtrl = TextEditingController();
    ctrl.loadApplicantChat(key, seed: thread['seed']?.toString());

    showPortalSheet(
      context,
      title: thread['name'].toString(),
      subtitle: '${thread['headline']} · ${thread['status']}',
      builder: (ctx) => Column(
        children: [
          Container(
            height: 260,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Obx(() {
              if (ctrl.chatLoading.value) {
                return const CompanyChatBubblesSkeleton(count: 4);
              }
              final msgs = ctrl.activeChatMessages;
              if (msgs.isEmpty) {
                return const Center(
                  child: Text(
                    'No messages yet — say hello.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                );
              }
              return ListView.separated(
                itemCount: msgs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final m = msgs[i];
                  final isMe = m['from'] == 'me';
                  return Align(
                    alignment: isMe
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 260),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isMe ? AppColors.companyPrimary : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: isMe
                            ? null
                            : Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (m['text'] ?? '').toString(),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isMe ? Colors.white : AppColors.dark,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            (m['time'] ?? '').toString(),
                            style: TextStyle(
                              fontSize: 9.5,
                              color: isMe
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
                  ctrl.sendApplicantMessage(key, txt);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ───────────────────────── BUILD ─────────────────────────
  @override
  Widget build(BuildContext context) {
    final ctrl = Get.isRegistered<HiringController>()
        ? Get.find<HiringController>()
        : Get.put(HiringController());
    final tenderCtrl = Get.find<TenderController>();
    final chatCtrl = Get.find<ChatController>();

    return Obx(() {
      final locked = widget.lockedTab;
      // Read the observables unconditionally so this Obx always has a
      // subscription, including when the tab is locked by a role.
      final selectedTab = ctrl.selectedTab.value;
      final statusCounts = ctrl.jobStatusCounts;
      final statusLoading = ctrl.jobStatusLoading.value;
      final active = statusCounts['active'] ?? 0;
      final closed = statusCounts['closed'] ?? 0;
      final draft = statusCounts['draft'] ?? 0;
      final pendingApplications = ctrl.pendingApplicationsCount;
      final tab = locked ?? (selectedTab == 2 ? 0 : selectedTab);
      final threads = ctrl.allCompanyChatThreads;

      return Theme(
        data: AppTheme.companyTheme(context),
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        if (widget.showBackButton) ...[
                          IconButton(
                            tooltip: 'Back',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 19,
                              color: AppColors.dark,
                            ),
                            onPressed: () => Navigator.maybePop(context),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                locked == 0
                                    ? 'Job Seeker'
                                    : locked == 1
                                    ? 'Subcontractor'
                                    : const ['Jobs', 'Subcontract', 'Chats'][tab
                                          .clamp(0, 2)],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: _sp(context, 19),
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.dark,
                                ),
                              ),
                              // Only on the Jobs tab
                              if (tab == 0) ...[
                                Text(
                                  '$active active · $draft draft · $closed closed'
                                  '${pendingApplications > 0 ? ' · $pendingApplications new application${pendingApplications == 1 ? '' : 's'}' : ''}',
                                  style: TextStyle(
                                    fontSize: _sp(context, 11.5),
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                if (statusLoading)
                                  const CompanyTopSkeletonBar(
                                    margin: EdgeInsets.only(top: 4),
                                  ),
                              ],
                            ],
                          ),
                        ),
                        if (tab != 2) ...[
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              minimumSize: Size(0, _sp(context, 30)),
                              padding: EdgeInsets.symmetric(
                                horizontal: _sp(context, 10),
                              ),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              visualDensity: VisualDensity.compact,
                              textStyle: TextStyle(
                                fontSize: _sp(context, 11),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            onPressed: () {
                              if (tab == 0) {
                                Get.to(() => const PostJobView());
                              } else {
                                _openPostWorkSheet(context, ctrl);
                              }
                            },
                            icon: Icon(
                              Icons.add_rounded,
                              size: _sp(context, 14),
                            ),
                            label: Text(tab == 0 ? 'POST JOB' : 'POST WORK'),
                          ),
                        ],
                      ],
                    ),
                    if (locked == null) ...[
                      const SizedBox(height: 10),
                      SegmentedBar<int>(
                        value: tab,
                        onChanged: (v) {
                          if (v == 2) {
                            Get.to(
                              () => const HiringView(
                                lockedTab: 2,
                                showBackButton: true,
                              ),
                            );
                            return;
                          }
                          ctrl.selectedTab.value = v;
                          ctrl.refreshApplications();
                        },
                        options: const [
                          (0, 'JOBS'),
                          (1, 'SUBCONTRACTOR'),
                          (2, 'CHATS'),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: _searchCtrl,
                      onChanged: _onSearchChanged,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: tab == 0
                            ? 'Search jobs, location, skills…'
                            : tab == 1
                            ? 'Search subcontract work…'
                            : 'Search chats, jobs, subcontractors, tags…',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  _onSearchChanged('');
                                },
                              ),
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.companyPrimary,
                  onRefresh: () => Future.wait([
                    ctrl.loadAll(),
                    tenderCtrl.loadAll(),
                    chatCtrl.loadConversations(),
                  ]),
                  child: tab == 0
                      ? _buildJobsTab(context, ctrl)
                      : tab == 1
                      ? _buildSubcontractTab(context, ctrl, tenderCtrl)
                      : _buildChatsTab(context, ctrl, chatCtrl, threads),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  // ───────────────────────── JOBS TAB ─────────────────────────
  Widget _buildJobsTab(BuildContext context, HiringController ctrl) {
    final jobs = ctrl.jobs
        .where(
          (j) => _matches(j, [
            j['title'],
            j['location'],
            j['description'],
            j['category'],
            j['type'],
            j['employmentType'],
            j['skills'],
          ]),
        )
        .toList();

    if (jobs.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(14),
        children: [
          PortalEmptyState(
            icon: _query.isEmpty
                ? Icons.work_outline_rounded
                : Icons.search_off_rounded,
            title: _query.isEmpty
                ? 'No job postings'
                : 'No jobs match “${_searchCtrl.text.trim()}”',
            subtitle: _query.isEmpty
                ? 'Post a role to start receiving applications.'
                : 'Try a different title, location or skill.',
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: jobs.length,
      itemBuilder: (_, i) {
        final j = jobs[i];
        final jid = j['id'].toString();
        final apps = ctrl.applicantsForJob(jid);
        final active = j['status'] == 'active' || j['status'] == 'published';
        final title = (j['title'] ?? '').toString();
        final location = (j['location'] ?? '').toString();
        final salary = _formatSalary(j['salary']);
        final type = _jobType(j);
        final experience = _formatExperience(j['experience']);
        final description = (j['description'] ?? '').toString();
        final skills = j['skills'] is List
            ? (j['skills'] as List)
                  .map((e) => e?.toString().trim() ?? '')
                  .where((e) => e.isNotEmpty)
                  .take(4)
                  .toList()
            : <String>[];

        return HiringPostCard(
          title: title,
          isActive: active,
          statusLabel: active ? 'Active' : 'Closed',
          location: location,
          postedAt: _postedText(j),
          highlightText: salary,
          metaItems: [type, experience],
          description: description,
          chips: skills,
          applications: apps,
          editLabel: 'Edit Job',
          detailsLabel: 'Job Details',
          deleteTooltip: 'Delete Job',
          deletingMessage: 'Deleting job post & notifying applicants...',
          isDeleting: ctrl.deletingJobIds.contains(jid),
          onViewDetails: () => _openJobDetailsSheet(context, ctrl, j, apps),
          onManage: () => Get.to(
            () => ManageHiringApplicantsView(
              itemId: jid,
              title: title,
              subtitle: [
                location,
                salary,
                type,
                experience,
              ].where((e) => e.trim().isNotEmpty).join(' · '),
              description: description,
              initiallyClosed: !active,
              closeActionLabel: 'Close job',
              chatKeyPrefix: 'job:$jid',
              chatSeed:
                  "Hi, I've applied for the $title role. Could we discuss the site and salary details?",
              getApplications: () => ctrl.applicantsForJob(jid),
              onToggleStatus: () => ctrl.toggleJobStatus(jid),
              onStatusChange: (appId, st) => ctrl.updateJobApplicantStatus(
                jobId: jid,
                applicantId: appId,
                status: st,
              ),
              onDeleteOne: (appId) => ctrl.deleteJobApplicant(jid, appId),
              onBulkDelete: (ids) => ctrl.bulkDeleteJobApplicants(jid, ids),
            ),
          ),
          onEdit: () => _openPostJobSheet(context, ctrl, existing: j),
          onDelete: () => _confirmDeleteJob(context, ctrl, jid, title),
        );
      },
    );
  }

  // ───────────────────────── SUBCONTRACT TAB ─────────────────────────
  Widget _buildSubcontractTab(
    BuildContext context,
    HiringController ctrl,
    TenderController tenderCtrl,
  ) {
    final posts = ctrl.workPosts
        .where(
          (w) => _matches(w, [
            w['title'],
            w['trade'],
            w['location'],
            w['siteLocation'],
            w['site'],
            w['siteName'],
            w['projectName'],
            w['city'],
            w['state'],
            w['siteAddress'],
            w['tradeRequirements'],
            w['description'],
            w['scope'],
            w['duration'],
          ]),
        )
        .toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text(
          'SUBCONTRACT WORK POSTS',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        if (posts.isEmpty)
          PortalEmptyState(
            icon: _query.isEmpty
                ? Icons.handyman_outlined
                : Icons.search_off_rounded,
            title: _query.isEmpty
                ? 'No subcontract work posted'
                : 'No subcontract work matches “${_searchCtrl.text.trim()}”',
            subtitle: _query.isEmpty
                ? 'Post brickwork, plaster, paint or tile work to find contractors.'
                : 'Try a different trade, title or location.',
          )
        else
          ...posts.map((w) {
            final wid = w['id'].toString();
            final apps = ctrl.applicationsForWork(wid);
            final title = (w['title'] ?? '').toString();
            final trade = (w['trade'] ?? '').toString();
            final location = (w['siteLocation'] ?? w['location'] ?? '')
                .toString();
            final description = (w['description'] ?? w['scope'] ?? '')
                .toString();
            final duration = (w['duration'] ?? '').toString();
            final budget = (w['budget'] as num?) ?? 0;

            return SubcontractWorkCard(
              workPost: w,
              applications: apps,
              isDeleting: ctrl.deletingWorkIds.contains(wid),
              onViewDetails: () =>
                  _openWorkPostDetailsSheet(context, ctrl, w, apps),
              onManage: () => Get.to(
                () => ManageWorkApplicantsView(
                  postId: wid,
                  title: title,
                  trade: trade,
                  location: location,
                  budget: budget,
                  duration: duration,
                  description: description,
                  initiallyClosed: w['active'] != true,
                ),
              ),
              onEdit: () => _openPostWorkSheet(context, ctrl, existing: w),
              onDelete: () => _confirmDeleteWorkPost(context, ctrl, wid, title),
            );
          }),
      ],
    );
  }

  Future<void> _confirmDeleteWorkPost(
    BuildContext context,
    HiringController ctrl,
    String postId,
    String title,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        titlePadding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
        contentPadding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
        actionsPadding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Delete work post?',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            color: Colors.black,
          ),
        ),
        content: Text(
          'Delete “$title”? All applicant responses will be removed.',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, height: 1.35),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
              visualDensity: VisualDensity.compact,
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ctrl.deleteWorkPost(postId);
    }
  }

  // ───────────────────────── CHATS TAB ─────────────────────────
  List<Map<String, dynamic>> _normalizedCompanyChats(
    HiringController ctrl,
    ChatController chatCtrl,
    List<Map<String, dynamic>> threads,
  ) {
    final items = <Map<String, dynamic>>[];

    for (final t in threads) {
      final sourceType =
          (t['sourceType'] ?? '').toString() == 'subcontractor' ||
              (t['key'] ?? '').toString().startsWith('work:')
          ? 'subcontractor'
          : 'job';
      final tags = (t['customTags'] is List)
          ? (t['customTags'] as List)
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList()
          : <String>[];
      items.add({
        'channel': 'applicant',
        'id': (t['key'] ?? '').toString(),
        'sourceType': sourceType,
        'postId': (t['postId'] ?? '').toString(),
        'appId': (t['appId'] ?? '').toString(),
        'isCompanyChat': t['isCompanyChat'] != false,
        'name': (t['name'] ?? 'Applicant').toString(),
        'postTitle': (t['postTitle'] ?? '').toString(),
        'headline': (t['headline'] ?? '').toString(),
        'status': (t['status'] ?? '').toString().toLowerCase(),
        'lastMessage': (t['lastMessage'] ?? '').toString(),
        'unreadCount': 0,
        'customTags': tags,
        'raw': t,
      });
    }

    for (final c in chatCtrl.conversations) {
      final jobMap = c['job'] is Map ? c['job'] as Map : null;
      if (jobMap != null &&
          jobMap['ownerRole']?.toString() == 'subcontractor') {
        continue;
      }

      final cid = (c['id'] ?? '').toString();
      if (cid.isEmpty) continue;

      final tenderMap = c['tender'] is Map ? c['tender'] as Map : null;
      final isTender =
          (c['chatSourceType']?.toString() == 'subcontractor') ||
          (c['conversationType']?.toString() == 'tender') ||
          (c['tenderId'] != null) ||
          (tenderMap != null) ||
          (c['sourceType']?.toString() == 'subcontractor');
      final sourceType = isTender ? 'subcontractor' : 'job';

      final seekerMap = c['seeker'] is Map ? c['seeker'] as Map : null;
      final name =
          (c['name'] ??
                  seekerMap?['fullName'] ??
                  (isTender ? 'Subcontractor' : 'Applicant'))
              .toString();
      final postId =
          (jobMap?['id'] ??
                  c['jobId'] ??
                  tenderMap?['id'] ??
                  c['tenderId'] ??
                  '')
              .toString();
      final postTitle =
          (jobMap?['title'] ?? tenderMap?['title'] ?? c['postTitle'] ?? '')
              .toString();
      final appMap = c['application'] is Map
          ? c['application'] as Map
          : (c['tenderApplication'] is Map
                ? c['tenderApplication'] as Map
                : null);
      final appId = (appMap?['id'] ?? c['applicationId'] ?? '').toString();
      final status = (appMap?['status'] ?? c['status'] ?? '')
          .toString()
          .toLowerCase();
      final lastMsg = (c['lastMessage'] ?? '').toString();
      final unread =
          ((c['unreadCount'] ?? c['unreadCountCompany']) as num?)?.toInt() ?? 0;
      final tags = (c['customTags'] is List)
          ? (c['customTags'] as List)
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList()
          : <String>[];

      final isCompanyChat =
          jobMap != null ||
          tenderMap != null ||
          c['jobId'] != null ||
          c['tenderId'] != null ||
          c['conversationType'] == 'tender' ||
          c['sourceType'] == 'subcontractor' ||
          c['isCompanyChat'] == true;
      if (!isCompanyChat) continue;

      items.add({
        'channel': 'conversation',
        'id': cid,
        'sourceType': sourceType,
        'postId': postId,
        'appId': appId,
        'isCompanyChat': isCompanyChat,
        'name': name,
        'postTitle': postTitle,
        'headline': postTitle.isNotEmpty ? postTitle : lastMsg,
        'status': status,
        'lastMessage': lastMsg,
        'unreadCount': unread,
        'customTags': tags,
        'raw': c,
      });
    }

    return items;
  }

  void _clearChatFilters() {
    _searchCtrl.clear();
    setState(() {
      _query = '';
      _chatTypeFilter = 'all';
      _chatStatusFilter = 'all';
      _chatTagFilter = '';
    });
  }

  Future<void> _confirmDeleteChat(
    BuildContext context, {
    required String name,
    required Future<void> Function() onDelete,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.error,
                  size: 30,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Delete chat?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Remove your chat with “$name”? Messages in this thread will be deleted.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                        ),
                        onPressed: () => Navigator.pop(dialogCtx, false),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          backgroundColor: AppColors.error,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => Navigator.pop(dialogCtx, true),
                        child: const Text('Delete'),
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

    if (confirmed == true) {
      await onDelete();
    }
  }

  void _openManageChatTagsSheet(
    BuildContext context, {
    required String chatName,
    required String postTitle,
    required String sourceType,
    required List<String> currentTags,
    required List<String> existingCompanyTags,
    required Future<void> Function(List<String> updatedTags) onSave,
  }) {
    final tagCtrl = TextEditingController();
    final selected = List<String>.from(currentTags);
    final pool = <String>{
      ..._suggestedChatTags,
      ...existingCompanyTags,
      ...currentTags,
    }.toList();
    var saving = false;
    String? err;

    showPortalSheet(
      context,
      title: 'Custom Tags',
      subtitle: postTitle.isNotEmpty
          ? '$chatName · $postTitle (${sourceType == 'subcontractor' ? 'Subcontractor' : 'Job'})'
          : '$chatName (${sourceType == 'subcontractor' ? 'Subcontractor' : 'Job'})',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          void addTypedTag() {
            final raw = tagCtrl.text.trim();
            if (raw.isEmpty) return;
            if (raw.length > 24) {
              setSheetState(() => err = 'Tag can be at most 24 characters.');
              return;
            }
            if (selected.length >= 10) {
              setSheetState(() => err = 'Maximum 10 tags per chat.');
              return;
            }
            final duplicate = selected.any(
              (t) => t.toLowerCase() == raw.toLowerCase(),
            );
            if (!duplicate) {
              selected.add(raw);
            }
            if (!pool.any((t) => t.toLowerCase() == raw.toLowerCase())) {
              pool.insert(0, raw);
            }
            tagCtrl.clear();
            setSheetState(() => err = null);
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: tagCtrl,
                      enabled: !saving,
                      maxLength: 24,
                      buildCounter:
                          (
                            _, {
                            required currentLength,
                            required isFocused,
                            maxLength,
                          }) => null,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => addTypedTag(),
                      decoration: const InputDecoration(
                        labelText: 'Create custom tag',
                        hintText: 'e.g. Block B Mason, Call Tomorrow',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: saving ? null : addTypedTag,
                    child: const Text('Add'),
                  ),
                ],
              ),
              if (err != null) ...[
                const SizedBox(height: 6),
                Text(
                  err!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              const Text(
                'TAP TO SELECT OR REMOVE TAGS',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: pool.map((tag) {
                  final isSel = selected.any(
                    (s) => s.toLowerCase() == tag.toLowerCase(),
                  );
                  return FilterChip(
                    label: Text(tag),
                    selected: isSel,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    selectedColor: AppColors.dark,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: isSel ? AppColors.dark : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: isSel ? Colors.white : AppColors.textSecondary,
                    ),
                    onSelected: saving
                        ? null
                        : (_) => setSheetState(() {
                            if (isSel) {
                              selected.removeWhere(
                                (s) => s.toLowerCase() == tag.toLowerCase(),
                              );
                            } else if (selected.length < 10) {
                              selected.add(tag);
                            }
                          }),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheetState(() => saving = true);
                          Navigator.pop(ctx);
                          await onSave(selected);
                        },
                  icon: const Icon(Icons.label_outline_rounded, size: 17),
                  label: const Text('Save Tags'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildChatsTab(
    BuildContext context,
    HiringController ctrl,
    ChatController chatCtrl,
    List<Map<String, dynamic>> threads,
  ) {
    final allChats = _normalizedCompanyChats(ctrl, chatCtrl, threads);
    final jobCount = allChats.where((c) => c['sourceType'] == 'job').length;
    final subCount = allChats
        .where((c) => c['sourceType'] == 'subcontractor')
        .length;
    final unreadTotal = allChats
        .where((c) => ((c['unreadCount'] as num?)?.toInt() ?? 0) > 0)
        .length;

    final allCustomTags = <String>{
      for (final c in allChats) ...(c['customTags'] as List<String>),
    }.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    final activeTagFilter =
        _chatTagFilter.isNotEmpty &&
            allCustomTags.any(
              (t) => t.toLowerCase() == _chatTagFilter.toLowerCase(),
            )
        ? _chatTagFilter
        : '';

    final filtered = allChats.where((c) {
      if (_chatTypeFilter != 'all' && c['sourceType'] != _chatTypeFilter) {
        return false;
      }
      if (_chatStatusFilter == 'unread' &&
          ((c['unreadCount'] as num?)?.toInt() ?? 0) <= 0) {
        return false;
      }
      if (_chatStatusFilter == 'shortlisted' && c['status'] != 'shortlisted') {
        return false;
      }
      if (_chatStatusFilter == 'hired' &&
          c['status'] != 'hired' &&
          c['status'] != 'accepted') {
        return false;
      }
      if (activeTagFilter.isNotEmpty) {
        final tags = c['customTags'] as List<String>;
        if (!tags.any(
          (t) => t.toLowerCase() == activeTagFilter.toLowerCase(),
        )) {
          return false;
        }
      }
      return _matches(c, [
        c['name'],
        c['postTitle'],
        c['headline'],
        c['lastMessage'],
        c['status'],
        c['sourceType'],
        ...(c['customTags'] as List<String>),
      ]);
    }).toList();

    final hasFilters =
        _query.isNotEmpty ||
        _chatTypeFilter != 'all' ||
        _chatStatusFilter != 'all' ||
        activeTagFilter.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (allChats.isNotEmpty) ...[
          SegmentedBar<String>(
            value: _chatTypeFilter,
            onChanged: (v) => setState(() => _chatTypeFilter = v),
            options: [
              ('all', 'All (${allChats.length})'),
              ('job', 'Jobs ($jobCount)'),
              ('subcontractor', 'Subcontractor ($subCount)'),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _chatFilterChip(
                  label: 'All status',
                  selected:
                      _chatStatusFilter == 'all' && activeTagFilter.isEmpty,
                  onTap: () => setState(() {
                    _chatStatusFilter = 'all';
                    _chatTagFilter = '';
                  }),
                ),
                if (unreadTotal > 0 || _chatStatusFilter == 'unread')
                  _chatFilterChip(
                    label: 'Unread ($unreadTotal)',
                    selected: _chatStatusFilter == 'unread',
                    onTap: () => setState(
                      () => _chatStatusFilter = _chatStatusFilter == 'unread'
                          ? 'all'
                          : 'unread',
                    ),
                  ),
                _chatFilterChip(
                  label: 'Shortlisted',
                  selected: _chatStatusFilter == 'shortlisted',
                  onTap: () => setState(
                    () => _chatStatusFilter = _chatStatusFilter == 'shortlisted'
                        ? 'all'
                        : 'shortlisted',
                  ),
                ),
                _chatFilterChip(
                  label: 'Hired',
                  selected: _chatStatusFilter == 'hired',
                  onTap: () => setState(
                    () => _chatStatusFilter = _chatStatusFilter == 'hired'
                        ? 'all'
                        : 'hired',
                  ),
                ),
                for (final tag in allCustomTags)
                  _chatFilterChip(
                    label: '# $tag',
                    selected:
                        activeTagFilter.toLowerCase() == tag.toLowerCase(),
                    onTap: () => setState(
                      () => _chatTagFilter =
                          activeTagFilter.toLowerCase() == tag.toLowerCase()
                          ? ''
                          : tag,
                    ),
                  ),
              ],
            ),
          ),
          if (hasFilters) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'Showing ${filtered.length} of ${allChats.length} chats',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _clearChatFilters,
                  child: const Text(
                    'Clear filters',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.companyPrimaryDark,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
        ],
        if (filtered.isEmpty)
          PortalEmptyState(
            icon: !hasFilters
                ? Icons.chat_bubble_outline_rounded
                : Icons.search_off_rounded,
            title: !hasFilters
                ? 'No chats yet'
                : 'No chats match your search or filters',
            subtitle: !hasFilters
                ? 'Chats from company & HR Jobs and Subcontractor posts will appear here.'
                : 'Try another search keyword or clear active filters.',
            action: hasFilters
                ? OutlinedButton(
                    onPressed: _clearChatFilters,
                    child: const Text('Clear filters'),
                  )
                : null,
          )
        else
          ...filtered.map(
            (chat) =>
                _buildChatCard(context, ctrl, chatCtrl, chat, allCustomTags),
          ),
      ],
    );
  }

  Widget _chatFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        selectedColor: AppColors.dark,
        backgroundColor: Colors.white,
        side: BorderSide(color: selected ? AppColors.dark : AppColors.border),
        labelStyle: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : AppColors.textSecondary,
        ),
        onSelected: (_) => onTap(),
      ),
    );
  }

  Widget _buildChatCard(
    BuildContext context,
    HiringController ctrl,
    ChatController chatCtrl,
    Map<String, dynamic> chat,
    List<String> existingCompanyTags,
  ) {
    final isApplicant = chat['channel'] == 'applicant';
    final id = chat['id'].toString();
    final name = chat['name'].toString();
    final postTitle = chat['postTitle'].toString();
    final headline = chat['headline'].toString();
    final status = chat['status'].toString();
    final lastMessage = chat['lastMessage'].toString();
    final unread = (chat['unreadCount'] as num?)?.toInt() ?? 0;
    final sourceType = chat['sourceType'].toString();
    final isSubcontractor = sourceType == 'subcontractor';
    final isCompanyChat = chat['isCompanyChat'] == true;
    final tags = chat['customTags'] as List<String>;
    final raw = chat['raw'] as Map<String, dynamic>;

    Future<void> saveTags(List<String> updated) async {
      if (isApplicant) {
        await ctrl.updateApplicantChatTags(id, updated);
      } else {
        await chatCtrl.updateTags(id, updated);
      }
    }

    Future<void> deleteThisChat() async {
      if (isApplicant) {
        await ctrl.deleteApplicantChat(id);
      } else {
        await chatCtrl.deleteConversation(id);
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            if (isApplicant) {
              _openApplicantChat(context, ctrl, raw);
            } else {
              Get.to(
                () => CompanyChatDetailView(
                  conversationId: id,
                  title: name,
                  subtitle: postTitle.isNotEmpty ? postTitle : null,
                ),
              );
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: isSubcontractor
                          ? AppColors.companyTagBackground
                          : AppColors.companyPrimary,
                      child: Text(
                        AppFormatters.initials(name),
                        style: TextStyle(
                          color: isSubcontractor
                              ? AppColors.companyPrimaryDark
                              : Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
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
                              Expanded(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                    color: AppColors.dark,
                                  ),
                                ),
                              ),
                              if (unread > 0) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.companyPrimary,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '$unread',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              StatusPill.tone(
                                isSubcontractor ? 'Subcontractor' : 'Job',
                                isSubcontractor ? 'primary' : 'blue',
                              ),
                              if (status.isNotEmpty)
                                StatusPill.tone(
                                  status,
                                  status == 'hired' || status == 'accepted'
                                      ? 'green'
                                      : status == 'shortlisted'
                                      ? 'amber'
                                      : status == 'rejected'
                                      ? 'red'
                                      : 'gray',
                                ),
                            ],
                          ),
                          if (headline.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              headline,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                          if (lastMessage.isNotEmpty &&
                              lastMessage != headline) ...[
                            const SizedBox(height: 2),
                            Text(
                              lastMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isCompanyChat)
                          IconButton(
                            tooltip: 'Manage custom tags',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 32,
                            ),
                            icon: const Icon(
                              Icons.label_outline_rounded,
                              size: 18,
                              color: AppColors.companyPrimaryDark,
                            ),
                            onPressed: () => _openManageChatTagsSheet(
                              context,
                              chatName: name,
                              postTitle: postTitle,
                              sourceType: sourceType,
                              currentTags: tags,
                              existingCompanyTags: existingCompanyTags,
                              onSave: saveTags,
                            ),
                          ),
                        IconButton(
                          tooltip: 'Delete chat',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.error,
                          ),
                          onPressed: () => _confirmDeleteChat(
                            context,
                            name: name,
                            onDelete: deleteThisChat,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (isCompanyChat) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      GestureDetector(
                        onTap: () => _openChatDetailsSheet(context, ctrl, chat),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                size: 13,
                                color: AppColors.dark,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isSubcontractor
                                    ? 'Subcontractor & Work Details'
                                    : 'Candidate & Job Details',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.dark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      for (final tag in tags)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.label_rounded,
                                size: 12,
                                color: AppColors.companyPrimaryDark,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                tag,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.dark,
                                ),
                              ),
                              const SizedBox(width: 4),
                              GestureDetector(
                                onTap: () {
                                  final next = tags
                                      .where((t) => t != tag)
                                      .toList();
                                  saveTags(next);
                                },
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 13,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      GestureDetector(
                        onTap: () => _openManageChatTagsSheet(
                          context,
                          chatName: name,
                          postTitle: postTitle,
                          sourceType: sourceType,
                          currentTags: tags,
                          existingCompanyTags: existingCompanyTags,
                          onSave: saveTags,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.companyPrimaryLight,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.companyBorder),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.add_rounded,
                                size: 13,
                                color: AppColors.companyPrimaryDark,
                              ),
                              SizedBox(width: 2),
                              Text(
                                'Add tag',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.companyPrimaryDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sheetDetailRow(IconData icon, String label, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 15, color: AppColors.textSecondary),
          ),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
          Expanded(
            child: Text(
              value.trim(),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.dark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _descriptionBox(String title, String body) {
    final text = body.trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            text.isEmpty ? 'No description provided.' : text,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: text.isEmpty ? AppColors.textMuted : AppColors.dark,
            ),
          ),
        ],
      ),
    );
  }

  void _openJobDetailsSheet(
    BuildContext context,
    HiringController ctrl,
    Map<String, dynamic> job,
    List<Map<String, dynamic>> apps,
  ) {
    final jid = (job['id'] ?? '').toString();
    final title = (job['title'] ?? 'Job Posting').toString();
    final active = job['status'] == 'active' || job['status'] == 'published';
    final location = (job['location'] ?? '').toString();
    final salary = _formatSalary(job['salary']);
    final type = _jobType(job);
    final experience = _formatExperience(job['experience']);
    final category = _jobCategory(job);
    final description = (job['description'] ?? '').toString();
    final skills = job['skills'] is List
        ? (job['skills'] as List)
              .map((e) => e?.toString().trim() ?? '')
              .where((e) => e.isNotEmpty)
              .toList()
        : <String>[];

    showPortalSheet(
      context,
      title: title,
      subtitle:
          'Job Details · ${active ? 'Active' : 'Closed'} · ${apps.length} applicant${apps.length == 1 ? '' : 's'}',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sheetDetailRow(Icons.location_on_outlined, 'Location', location),
          _sheetDetailRow(Icons.currency_rupee_rounded, 'Salary', salary),
          _sheetDetailRow(Icons.work_outline_rounded, 'Type', type),
          _sheetDetailRow(Icons.timeline_rounded, 'Experience', experience),
          _sheetDetailRow(Icons.category_outlined, 'Category', category),
          const SizedBox(height: 6),
          _descriptionBox('Job Description', description),
          if (skills.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'SKILLS REQUIRED',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: skills
                  .map(
                    (s) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.companyTagBackground,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.companyBorder),
                      ),
                      child: Text(
                        s,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.companyPrimaryDark,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Get.to(
                      () => ManageHiringApplicantsView(
                        itemId: jid,
                        title: title,
                        subtitle: [
                          location,
                          salary,
                          type,
                          experience,
                        ].where((e) => e.trim().isNotEmpty).join(' · '),
                        description: description,
                        initiallyClosed: !active,
                        closeActionLabel: 'Close job',
                        chatKeyPrefix: 'job:$jid',
                        chatSeed:
                            "Hi, I've applied for the $title role. Could we discuss the site and salary details?",
                        getApplications: () => ctrl.applicantsForJob(jid),
                        onToggleStatus: () => ctrl.toggleJobStatus(jid),
                        onStatusChange: (appId, st) =>
                            ctrl.updateJobApplicantStatus(
                              jobId: jid,
                              applicantId: appId,
                              status: st,
                            ),
                        onDeleteOne: (appId) =>
                            ctrl.deleteJobApplicant(jid, appId),
                        onBulkDelete: (ids) =>
                            ctrl.bulkDeleteJobApplicants(jid, ids),
                      ),
                    );
                  },
                  child: const Text('Manage Applicants'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _openPostJobSheet(context, ctrl, existing: job);
                },
                child: const Text('Edit Job'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openWorkPostDetailsSheet(
    BuildContext context,
    HiringController ctrl,
    Map<String, dynamic> workPost,
    List<Map<String, dynamic>> apps,
  ) {
    final wid = (workPost['id'] ?? '').toString();
    final title = (workPost['title'] ?? 'Subcontract Work').toString();
    final trade = (workPost['trade'] ?? '').toString();
    final location = (workPost['siteLocation'] ?? workPost['location'] ?? '')
        .toString();
    final siteLine =
        [
              workPost['projectName'],
              workPost['site'] ?? workPost['siteName'],
              workPost['city'],
              workPost['state'],
            ]
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .join(' · ');
    final address = (workPost['siteAddress'] ?? '').toString();
    final duration = (workPost['duration'] ?? '').toString();
    final budget = (workPost['budget'] as num?) ?? 0;
    final active = workPost['active'] == true;
    final description = (workPost['description'] ?? workPost['scope'] ?? '')
        .toString();
    final reqChips = (workPost['tradeRequirements'] ?? '')
        .toString()
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    showPortalSheet(
      context,
      title: title,
      subtitle:
          'Subcontract Work · ${active ? 'Active' : 'Closed'} · ${apps.length} bid${apps.length == 1 ? '' : 's'}',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sheetDetailRow(Icons.handyman_outlined, 'Trade', trade),
          _sheetDetailRow(
            Icons.currency_rupee_rounded,
            'Budget',
            budget > 0 ? AppFormatters.inr(budget) : 'Negotiable',
          ),
          _sheetDetailRow(Icons.schedule_outlined, 'Duration', duration),
          _sheetDetailRow(Icons.location_on_outlined, 'Location', location),
          _sheetDetailRow(Icons.apartment_outlined, 'Project / Site', siteLine),
          _sheetDetailRow(Icons.map_outlined, 'Site Address', address),
          const SizedBox(height: 6),
          _descriptionBox('Work Scope & Description', description),
          if (reqChips.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'TRADE REQUIREMENTS',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: reqChips
                  .map(
                    (s) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.companyTagBackground,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.companyBorder),
                      ),
                      child: Text(
                        s,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.companyPrimaryDark,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Get.to(
                      () => ManageWorkApplicantsView(
                        postId: wid,
                        title: title,
                        trade: trade,
                        location: location,
                        budget: budget,
                        duration: duration,
                        description: description,
                        initiallyClosed: !active,
                      ),
                    );
                  },
                  child: const Text('Manage Applicants'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _openPostWorkSheet(context, ctrl, existing: workPost);
                },
                child: const Text('Edit Work'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Replace your _openChatDetailsSheet with this, and add the three helpers
  // below it inside the same class.
  void _openChatDetailsSheet(
    BuildContext context,
    HiringController ctrl,
    Map<String, dynamic> chat,
  ) {
    final isApplicant = chat['channel'] == 'applicant';
    final sourceType = chat['sourceType'].toString();
    final isSubcontractor = sourceType == 'subcontractor';
    final postId = (chat['postId'] ?? '').toString();
    final appId = (chat['appId'] ?? '').toString();
    final raw = chat['raw'] as Map<String, dynamic>;
    final name = chat['name'].toString();
    final status = chat['status'].toString();

    Map<String, dynamic>? app;
    Map<String, dynamic>? postMap;

    if (!isSubcontractor) {
      postMap = ctrl.jobs.firstWhereOrNull(
        (j) => j['id']?.toString() == postId,
      );
      if (raw['job'] is Map) {
        postMap ??= Map<String, dynamic>.from(raw['job'] as Map);
      }
      final jobApps = ctrl.applicantsForJob(postId);
      app = jobApps.firstWhereOrNull((a) => a['id']?.toString() == appId);
    } else {
      postMap = ctrl.workPosts.firstWhereOrNull(
        (w) => w['id']?.toString() == postId,
      );
      if (raw['tender'] is Map) {
        postMap ??= Map<String, dynamic>.from(raw['tender'] as Map);
      }
      app = ctrl.workApplications.firstWhereOrNull(
        (a) => a['id']?.toString() == appId,
      );
    }

    final nestedApp = raw['application'] is Map
        ? Map<String, dynamic>.from(raw['application'] as Map)
        : (raw['tenderApplication'] is Map
              ? Map<String, dynamic>.from(raw['tenderApplication'] as Map)
              : null);
    app ??= nestedApp;

    final person = (app?['applicant'] ?? app?['user'] ?? app?['worker']) is Map
        ? Map<String, dynamic>.from(
            (app?['applicant'] ?? app?['user'] ?? app?['worker']) as Map,
          )
        : (raw['seeker'] is Map
              ? Map<String, dynamic>.from(raw['seeker'] as Map)
              : (app ?? <String, dynamic>{}));

    final phone = (person['phone'] ?? app?['phone'] ?? '').toString();
    final email = (person['email'] ?? app?['email'] ?? '').toString();
    final company =
        (app?['company'] ?? person['company'] ?? person['currentCompany'] ?? '')
            .toString();
    final expRaw =
        app?['experience'] ??
        person['experienceYears'] ??
        app?['experienceYears'];
    final experience = expRaw == null
        ? ''
        : (num.tryParse(expRaw.toString()) != null
              ? '$expRaw years'
              : expRaw.toString());
    final quote = (app?['quote'] as num?) ?? 0;
    final wage = app?['expectedDailyWage'] as num?;
    final coverNote = (app?['coverNote'] ?? app?['reviewRemarks'] ?? '')
        .toString();

    final postTitle = (postMap?['title'] ?? chat['postTitle'] ?? '').toString();
    final postDesc = (postMap?['description'] ?? postMap?['scope'] ?? '')
        .toString();
    final postLocation =
        (postMap?['siteLocation'] ?? postMap?['location'] ?? '').toString();
    final postTradeOrType = isSubcontractor
        ? (postMap?['trade'] ?? '').toString()
        : _jobType(postMap ?? const {});
    final postBudgetOrSalary = isSubcontractor
        ? (((postMap?['budget'] as num?) ?? 0) > 0
              ? AppFormatters.inr((postMap!['budget'] as num))
              : '')
        : (postMap?['salary'] != null ? _formatSalary(postMap!['salary']) : '');

    final offer = isSubcontractor
        ? (quote > 0 ? AppFormatters.inr(quote) : '')
        : (wage != null ? AppFormatters.inr(wage) : '');

    var tab = 0;

    showPortalSheet(
      context,
      title: name,
      subtitle: isSubcontractor ? 'Subcontractor' : 'Job Seeker',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Summary: avatar, offer and status
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.companyTagBackground,
                  child: Text(
                    AppFormatters.initials(name),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.companyPrimaryDark,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offer.isEmpty ? name : offer,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.dark,
                        ),
                      ),
                      Text(
                        offer.isEmpty
                            ? (postTitle.isEmpty ? 'Applicant' : postTitle)
                            : (isSubcontractor
                                  ? 'Bid quote'
                                  : 'Expected daily wage'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (status.isNotEmpty)
                  StatusPill.tone(
                    status,
                    status == 'hired' || status == 'accepted'
                        ? 'green'
                        : status == 'shortlisted'
                        ? 'amber'
                        : 'gray',
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _detailTabs(
              labels: ['Profile', isSubcontractor ? 'Work Post' : 'Job'],
              selected: tab,
              onChanged: (i) => setSheetState(() => tab = i),
            ),
            const SizedBox(height: 10),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              alignment: Alignment.topCenter,
              child: tab == 0
                  ? _detailCard(
                      rows: [
                        (Icons.phone_outlined, 'Phone', phone),
                        (Icons.mail_outline_rounded, 'Email', email),
                        (Icons.business_outlined, 'Company', company),
                        (Icons.work_outline_rounded, 'Experience', experience),
                      ],
                      noteTitle: 'Note / Remark',
                      note: coverNote,
                    )
                  : _detailCard(
                      rows: [
                        (Icons.title_rounded, 'Title', postTitle),
                        (
                          Icons.handyman_outlined,
                          isSubcontractor ? 'Trade' : 'Type',
                          postTradeOrType,
                        ),
                        (
                          Icons.currency_rupee_rounded,
                          isSubcontractor ? 'Budget' : 'Salary',
                          postBudgetOrSalary,
                        ),
                        (Icons.location_on_outlined, 'Location', postLocation),
                      ],
                      noteTitle: 'Description',
                      note: postDesc,
                    ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  if (isApplicant) {
                    _openApplicantChat(context, ctrl, raw);
                  } else {
                    Get.to(
                      () => CompanyChatDetailView(
                        conversationId: chat['id'].toString(),
                        title: name,
                        subtitle: postTitle.isNotEmpty ? postTitle : null,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                label: Text(
                  'Chat with ${name.split(' ').first}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailTabs({
    required List<String> labels,
    required int selected,
    required ValueChanged<int> onChanged,
  }) {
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
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: i == selected
                          ? AppColors.companyPrimaryDark
                          : AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _detailCard({
    required List<(IconData, String, String)> rows,
    required String noteTitle,
    required String note,
  }) {
    // Empty values are left out to keep the sheet short.
    final visible = rows.where((r) => r.$3.trim().isNotEmpty).toList();
    final hasNote = note.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (visible.isEmpty && !hasNote)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  'No details available',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ),
            ),
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.border),
            _detailLine(visible[i]),
          ],
          if (hasNote) ...[
            if (visible.isNotEmpty)
              const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    noteTitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    note.trim(),
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailLine((IconData, String, String) row) {
    final (icon, label, value) = row;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: AppColors.textMuted),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.dark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── JOB FORMATTERS ─────────────────────────
// {min: 8, max: 8, unit: /day}  ->  ₹8/day
String _formatSalary(dynamic s) {
  if (s is! Map) return (s ?? '').toString();
  final min = s['min'], max = s['max'];
  final unit = s['unit'] ?? '';
  if (min == null && max == null) return 'Not specified';
  if (min == null || max == null || min == max) return '₹${min ?? max}$unit';
  return '₹$min - ₹$max$unit';
}

// {min: 0, max: 5, unit: years}  ->  0-5 years
String _formatExperience(dynamic e) {
  if (e is! Map) return (e ?? '').toString();
  final min = e['min'] ?? 0, max = e['max'];
  final unit = e['unit'] ?? 'years';
  if (max == null || min == max) return '$min $unit';
  return '$min-$max $unit';
}

String _jobType(Map j) =>
    (j['type'] ?? j['employmentType'] ?? j['projectType'] ?? 'Full-time')
        .toString();

String _jobCategory(Map j) {
  final skills = j['skills'];
  final first = skills is List && skills.isNotEmpty ? skills.first : null;
  return (j['category'] ?? first ?? 'Engineers').toString();
}

String _postedText(Map j) {
  final days = j['postedDaysAgo'];
  if (days == null) return (j['postedDate'] ?? '').toString();
  if (days == 0) return 'Today';
  return days == 1 ? '1 day ago' : '$days days ago';
}

Future<void> _confirmDeleteJob(
  BuildContext context,
  HiringController ctrl,
  String jobId,
  String title,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.error,
                size: 30,
              ),
              const SizedBox(height: 10),
              const Text(
                'Delete job?',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Are you sure you want to delete “$title”? This cannot be undone.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                      ),
                      onPressed: () => Navigator.pop(dialogCtx, false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        backgroundColor: AppColors.error,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(dialogCtx, true),
                      child: const Text('Delete'),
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

  if (confirmed == true) await ctrl.deleteJob(jobId);
}
