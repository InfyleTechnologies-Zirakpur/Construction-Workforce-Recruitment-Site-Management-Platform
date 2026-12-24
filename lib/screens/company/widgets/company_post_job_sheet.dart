import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../features/repositories/company_repository.dart';

class CompanyPostJobSheet extends StatefulWidget {
  final VoidCallback onJobPosted;
  final Map<String, dynamic>? initialJob;

  const CompanyPostJobSheet({
    super.key,
    required this.onJobPosted,
    this.initialJob,
  });

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onJobPosted,
    Map<String, dynamic>? initialJob,
  }) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          CompanyPostJobSheet(onJobPosted: onJobPosted, initialJob: initialJob),
    );
  }

  @override
  State<CompanyPostJobSheet> createState() => _CompanyPostJobSheetState();
}

class _CompanyPostJobSheetState extends State<CompanyPostJobSheet> {
  final _title = TextEditingController();
  final _location = TextEditingController();
  final _skillInput = TextEditingController();
  final _description = TextEditingController();
  final _skillFocusNode = FocusNode();
  final _repo = CompanyRepository();

  int _workersNeeded = 5;
  bool _isPosting = false;
  String? _selectedTradePreset;

  final List<String> _categories = [
    'Engineers',
    'Operators',
    'Drivers',
    'Supervisors',
    'Technicians',
  ];
  final List<String> _employmentTypes = ['Full-time', 'Part-time', 'Contract'];
  final List<String> _jobTypeOptions = [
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
  final List<String> _roleTypes = [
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

  final _projectType = TextEditingController();
  final _experienceLevel = TextEditingController();
  final _experienceRequired = TextEditingController();
  String _category = 'Engineers';
  String _employmentType = 'Full-time';
  String _jobType = '';
  String _roleType = '';

  // Predefined trades from Job Seeker screen
  static const List<String> _tradePresets = [
    'Electrician',
    'Plumber',
    'Mason',
    'Carpenter',
    'Painter',
    'Welder',
    'Laborer',
  ];

  static const List<String> _skillSuggestions = [
    'Masonry',
    'Brickwork',
    'Blockwork',
    'Plastering',
    'Painting',
    'Electrical work',
    'Wiring',
    'Installation',
    'Plumbing',
    'Carpentry',
    'Shuttering',
    'Steel fixing',
    'Bar bending',
    'Tiling',
    'Waterproofing',
    'Welding',
    'Fabrication',
    'Concrete work',
    'Maintenance',
  ];

  // Selected skill chips (suggested or custom)
  final List<String> _skillsList = [];

  String _status = 'published';

  bool get _isEditing => widget.initialJob != null;

  @override
  void initState() {
    super.initState();
    _prefillIfEditing();
  }

  void _prefillIfEditing() {
    final job = widget.initialJob;
    if (job == null) return;

    _title.text = (job['title'] ?? '').toString();
    final matchedTrade = _tradePresets.where(
      (t) => t.toLowerCase() == _title.text.trim().toLowerCase(),
    );
    if (matchedTrade.isNotEmpty) {
      _selectedTradePreset = matchedTrade.first;
    }

    final rawLoc = job['location'];
    if (rawLoc is String && rawLoc.trim().isNotEmpty) {
      _location.text = rawLoc.trim();
    } else if (job['locationDetails'] is Map) {
      final d = job['locationDetails'] as Map;
      final parts = [
        d['city'],
        d['state'],
      ].where((e) => e != null && e.toString().trim().isNotEmpty).join(', ');
      _location.text = parts;
    }

    final workers = (job['workforceRequired'] as num?)?.toInt();
    if (workers != null && workers > 0) {
      _workersNeeded = workers;
    }

    final rawSkills = job['skills'];
    if (rawSkills is List) {
      for (final s in rawSkills) {
        final str = s.toString().trim();
        if (str.isNotEmpty && !_skillsList.contains(str)) {
          _skillsList.add(str);
        }
      }
    }

    _description.text = (job['description'] ?? '').toString();
    _projectType.text = (job['projectType'] ?? '').toString();
    _experienceLevel.text = (job['experienceLevel'] ?? '').toString();
    _experienceRequired.text = (job['experienceRequired'] ?? '').toString();
    final cat = (job['category'] ?? '').toString().trim();
    if (cat.isNotEmpty) {
      if (!_categories.contains(cat)) _categories.add(cat);
      _category = cat;
    }
    final emp = (job['employmentType'] ?? '').toString().trim();
    if (emp.isNotEmpty) {
      if (!_employmentTypes.contains(emp)) _employmentTypes.add(emp);
      _employmentType = emp;
    }
    final jt = (job['jobType'] ?? '').toString().trim();
    if (jt.isNotEmpty) {
      if (!_jobTypeOptions.contains(jt)) _jobTypeOptions.add(jt);
      _jobType = jt;
    }
    final rt = (job['type'] ?? '').toString().trim();
    if (rt.isNotEmpty) {
      if (!_roleTypes.contains(rt)) _roleTypes.add(rt);
      _roleType = rt;
    }

    final st = (job['status'] ?? 'published').toString().toLowerCase();
    _status = st == 'closed'
        ? 'closed'
        : st == 'draft'
        ? 'draft'
        : 'published';
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _skillInput.dispose();
    _skillFocusNode.dispose();
    _description.dispose();
    super.dispose();
  }

  InputDecoration _cleanDeco(
    String hint, {
    String? counterText,
    TextStyle? hintStyle,
  }) {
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
      counterText: counterText,
      hintText: hint,
      hintStyle:
          hintStyle ??
          const TextStyle(
            fontSize: 15.5,
            color: Color(0xFF98A2B3),
            fontWeight: FontWeight.normal,
          ),
    );
  }

  void _onTradeSelected(String trade) {
    setState(() {
      if (_selectedTradePreset == trade) {
        _selectedTradePreset = null;
      } else {
        _selectedTradePreset = trade;
        _title.text = trade;
      }
    });
  }

  void _autoFillLocation() {
    const target = 'Sector 17, Chandigarh';

    setState(() {
      _location.text = target;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Site location set to: $target'),
        duration: const Duration(seconds: 2),
        backgroundColor: AppColors.companyPrimary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _addSkill(String skill) {
    final trimmed = skill.trim();
    if (trimmed.isEmpty) return;
    if (trimmed.contains(',')) {
      final parts = trimmed.split(',');
      for (final part in parts) {
        final p = part.trim();
        if (p.isNotEmpty && !_skillsList.contains(p)) {
          setState(() {
            _skillsList.add(p);
          });
        }
      }
      _skillInput.clear();
      _skillFocusNode.requestFocus();
      return;
    }
    if (!_skillsList.contains(trimmed)) {
      setState(() {
        _skillsList.add(trimmed);
        _skillInput.clear();
      });
    } else {
      _skillInput.clear();
    }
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
          : 'Manpower requirement for ${_title.text.trim()} at ${_location.text.trim()}.';

      final skills = () {
        final all = List<String>.from(_skillsList);
        if (_skillInput.text.trim().isNotEmpty) {
          final extra = _skillInput.text
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty);
          for (final s in extra) {
            if (!all.contains(s)) all.add(s);
          }
        }
        return all;
      }();

      final payload = <String, dynamic>{
        'title': _title.text.trim(),
        'location': _location.text.trim(),
        'workforceRequired': _workersNeeded,
        'status': _status,
        'projectType': _projectType.text.trim().isEmpty
            ? null
            : _projectType.text.trim(),
        'experienceLevel': _experienceLevel.text.trim().isEmpty
            ? null
            : _experienceLevel.text.trim(),
        'experienceRequired': _experienceRequired.text.trim().isEmpty
            ? null
            : _experienceRequired.text.trim(),
        'category': _category,
        'employmentType': _employmentType,
        'jobType': _jobType.isEmpty ? null : _jobType,
        'type': _roleType.isEmpty ? null : _roleType,
        'skills': skills,
        'description': desc,
      }..removeWhere((k, v) => v == null);

      if (_isEditing) {
        final jobId = (widget.initialJob!['id'] ?? widget.initialJob!['_id'])
            .toString();
        await _repo.updateJob(jobId, payload);
      } else {
        await _repo.createJob(payload);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Job requirement updated successfully!'
                  : 'Job requirement published successfully!',
            ),
            backgroundColor: const Color(0xFF16A34A),
            behavior: SnackBarBehavior.floating,
          ),
        );
        widget.onJobPosted();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPosting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Posting failed: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openOptionPicker({
    required String title,
    required List<String> options,
    required String current,
    required ValueChanged<String> onChanged,
  }) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _OptionPickerSheet(title: title, options: options, current: current),
    );
    if (!mounted || selected == null) return;
    final value = selected.trim();
    if (value.isEmpty) return;
    if (!options.any((o) => o.toLowerCase() == value.toLowerCase())) {
      setState(() => options.add(value));
    }
    onChanged(value);
  }

  Widget _buildPickerField({
    required String label,
    required String value,
    required String hint,
    required VoidCallback onTap,
  }) {
    final hasValue = value.trim().isNotEmpty;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFEAECF0)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF667085),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hasValue ? value.replaceAll('_', ' ') : hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: hasValue
                          ? const Color(0xFF101828)
                          : const Color(0xFF98A2B3),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 20,
              color: Color(0xFF667085),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
              // Top drag pill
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

              // Title Header Row with Close 'X'
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 4,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEditing
                                ? 'Edit Job Requirement'
                                : 'Post New Job Requirement',
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF101828),
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _isEditing
                                ? 'Update job details or change status'
                                : 'Find the right workers for your site',
                            style: const TextStyle(
                              fontSize: 15.5,
                              color: Color(0xFF667085),
                              fontWeight: FontWeight.w400,
                            ),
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
              const SizedBox(height: 12),

              // Predefined trade chips from Job Seeker screen
              SizedBox(
                height: 34,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: _tradePresets.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final trade = _tradePresets[index];
                    final isSelected =
                        _selectedTradePreset == trade ||
                        _title.text.trim().toLowerCase() == trade.toLowerCase();
                    return InkWell(
                      onTap: () => _onTradeSelected(trade),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFFFFF4ED)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.companyPrimary
                                : const Color(0xFFEAECF0),
                            width: isSelected ? 1.4 : 1.1,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            trade,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.companyPrimary
                                  : const Color(0xFF475467),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // Scrollable Form Body
              Flexible(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Job Title Card
                      Container(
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
                              Icons.work_outline_rounded,
                              color: Color(0xFF344054),
                              size: 22,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  RichText(
                                    text: const TextSpan(
                                      text: 'Job Title ',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF475467),
                                      ),
                                      children: [
                                        TextSpan(
                                          text: '*',
                                          style: TextStyle(
                                            color: Color(0xFFF95724),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  TextField(
                                    controller: _title,
                                    onChanged: (val) {
                                      if (_selectedTradePreset != null &&
                                          val.trim().toLowerCase() !=
                                              _selectedTradePreset!
                                                  .toLowerCase()) {
                                        setState(
                                          () => _selectedTradePreset = null,
                                        );
                                      }
                                    },
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF101828),
                                    ),
                                    decoration: _cleanDeco(
                                      'e.g. Electrician, Painter, Helper',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 2. Location / Site Card with Peach GPS Button
                      Container(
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
                              Icons.location_on_outlined,
                              color: Color(0xFF344054),
                              size: 22,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  RichText(
                                    text: const TextSpan(
                                      text: 'Location / Site ',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF475467),
                                      ),
                                      children: [
                                        TextSpan(
                                          text: '*',
                                          style: TextStyle(
                                            color: Color(0xFFF95724),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  TextField(
                                    controller: _location,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF101828),
                                    ),
                                    decoration: _cleanDeco(
                                      'e.g. Sector 17, Chandigarh',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // const SizedBox(width: 8),
                            // InkWell(
                            //   onTap: _autoFillLocation,
                            //   borderRadius: BorderRadius.circular(10),
                            //   child: Container(
                            //     width: 38,
                            //     height: 38,
                            //     decoration: BoxDecoration(
                            //       color: const Color(0xFFFFF4ED),
                            //       borderRadius: BorderRadius.circular(10),
                            //       border: Border.all(
                            //         color: const Color(0xFFFFD9C7),
                            //         width: 1,
                            //       ),
                            //     ),
                            //     child: const Icon(
                            //       Icons.my_location_rounded,
                            //       size: 20,
                            //       color: AppColors.companyPrimary,
                            //     ),
                            //   ),
                            // ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 3. Workers Needed
                      Container(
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
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'Workers Needed',
                                    style: TextStyle(
                                      fontSize: 14,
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
                                          fontSize: 17,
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
                                        borderRadius: BorderRadius.circular(14),
                                        child: Container(
                                          width: 26,
                                          height: 26,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFF2F4F7),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.remove,
                                            size: 15,
                                            color: Color(0xFF475467),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      InkWell(
                                        onTap: () =>
                                            setState(() => _workersNeeded++),
                                        borderRadius: BorderRadius.circular(14),
                                        child: Container(
                                          width: 26,
                                          height: 26,
                                          decoration: const BoxDecoration(
                                            color: AppColors.companyPrimary,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.add,
                                            size: 15,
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
                      const SizedBox(height: 12),

                      // 3b. Job Details (same fields as the Company app)
                      Container(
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Job Details',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF475467),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _projectType,
                                    decoration: _cleanDeco('Project type'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: _experienceLevel,
                                    decoration: _cleanDeco('Experience level'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildPickerField(
                                    label: 'Category',
                                    value: _category,
                                    hint: 'Select category',
                                    onTap: () => _openOptionPicker(
                                      title: 'Category',
                                      options: _categories,
                                      current: _category,
                                      onChanged: (v) =>
                                          setState(() => _category = v),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _buildPickerField(
                                    label: 'Employment type',
                                    value: _employmentType,
                                    hint: 'Select type',
                                    onTap: () => _openOptionPicker(
                                      title: 'Employment type',
                                      options: _employmentTypes,
                                      current: _employmentType,
                                      onChanged: (v) =>
                                          setState(() => _employmentType = v),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildPickerField(
                                    label: 'Job type',
                                    value: _jobType,
                                    hint: 'Select job type',
                                    onTap: () => _openOptionPicker(
                                      title: 'Job type',
                                      options: _jobTypeOptions,
                                      current: _jobType,
                                      onChanged: (v) =>
                                          setState(() => _jobType = v),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _buildPickerField(
                                    label: 'Role type',
                                    value: _roleType,
                                    hint: 'Select role type',
                                    onTap: () => _openOptionPicker(
                                      title: 'Role type',
                                      options: _roleTypes,
                                      current: _roleType,
                                      onChanged: (v) =>
                                          setState(() => _roleType = v),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _experienceRequired,
                              decoration: _cleanDeco('Experience required'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 4. Skills Required Card
                      Container(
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
                              Icons.handyman_outlined,
                              color: Color(0xFF344054),
                              size: 22,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'Skills Required',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF475467),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  TextField(
                                    controller: _skillInput,
                                    focusNode: _skillFocusNode,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (val) => _addSkill(val),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF101828),
                                    ),
                                    decoration: _cleanDeco(
                                      'e.g. Electrical work, Wiring, Installation',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ValueListenableBuilder<TextEditingValue>(
                              valueListenable: _skillInput,
                              builder: (context, value, _) {
                                if (value.text.trim().isEmpty) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => _addSkill(_skillInput.text),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.companyPrimary,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'Add',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Suggested Skills',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475467),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _skillSuggestions.map((skill) {
                          final selected = _skillsList.contains(skill);
                          return FilterChip(
                            label: Text(skill),
                            selected: selected,
                            showCheckmark: false,
                            selectedColor: const Color(0xFFFFF4ED),
                            backgroundColor: Colors.white,
                            side: BorderSide(
                              color: selected
                                  ? AppColors.companyPrimary
                                  : const Color(0xFFEAECF0),
                            ),
                            labelStyle: TextStyle(
                              fontSize: 13,
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: selected
                                  ? AppColors.companyPrimary
                                  : const Color(0xFF475467),
                            ),
                            onSelected: (value) {
                              setState(() {
                                if (value) {
                                  if (!_skillsList.contains(skill)) {
                                    _skillsList.add(skill);
                                  }
                                } else {
                                  _skillsList.remove(skill);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      if (_skillsList.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        const Text(
                          'Selected Skills',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475467),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _skillsList.map((skill) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF4ED),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFFFD9C7),
                                  width: 1.2,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    skill,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFF95724),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      setState(() {
                                        _skillsList.remove(skill);
                                      });
                                    },
                                    child: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        color: AppColors.companyPrimary
                                            .withValues(alpha: 0.15),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        size: 12,
                                        color: AppColors.companyPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                      const SizedBox(height: 12),

                      // 5. Job Description & Site Requirements Card
                      Container(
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.description_outlined,
                                color: Color(0xFF344054),
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'Job Description & Site Requirements',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF475467),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: _description,
                                    maxLines: 3,
                                    maxLength: 500,
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.normal,
                                      color: Color(0xFF101828),
                                    ),
                                    decoration: _cleanDeco(
                                      'Describe the job, work hours, site details, requirements, safety guidelines, etc.',
                                      counterText: '',
                                      hintStyle: const TextStyle(
                                        fontSize: 15,
                                        color: Color(0xFF98A2B3),
                                        height: 1.3,
                                      ),
                                    ),
                                  ),
                                  Align(
                                    alignment: Alignment.bottomRight,
                                    child:
                                        ValueListenableBuilder<
                                          TextEditingValue
                                        >(
                                          valueListenable: _description,
                                          builder: (context, val, _) {
                                            return Text(
                                              '${val.text.length}/500',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: Color(0xFF98A2B3),
                                                fontWeight: FontWeight.w500,
                                              ),
                                            );
                                          },
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...[
                        const SizedBox(height: 12),
                        Container(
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
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text(
                                'Job Status',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF475467),
                                ),
                              ),
                              ChoiceChip(
                                label: const Text('Active'),
                                selected: _status == 'published',
                                selectedColor: const Color(0xFFDCFCE7),
                                labelStyle: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _status == 'published'
                                      ? const Color(0xFF15803D)
                                      : const Color(0xFF667085),
                                ),
                                onSelected: (_) =>
                                    setState(() => _status = 'published'),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: const Text('Draft'),
                                selected: _status == 'draft',
                                selectedColor: const Color(0xFFFEF3C7),
                                labelStyle: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _status == 'draft'
                                      ? const Color(0xFFB45309)
                                      : const Color(0xFF667085),
                                ),
                                onSelected: (_) =>
                                    setState(() => _status = 'draft'),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: const Text('Closed'),
                                selected: _status == 'closed',
                                selectedColor: const Color(0xFFF3F4F6),
                                labelStyle: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _status == 'closed'
                                      ? const Color(0xFF111827)
                                      : const Color(0xFF667085),
                                ),
                                onSelected: (_) =>
                                    setState(() => _status = 'closed'),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),

                      // 6. Publish / Save Button
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.companyPrimary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _isPosting ? null : _submit,
                          child: _isPosting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : Text(
                                  _status == 'draft'
                                      ? 'Save as Draft'
                                      : _isEditing
                                      ? 'Save Changes'
                                      : 'Publish Requirement',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 20),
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
}

class _OptionPickerSheet extends StatefulWidget {
  final String title;
  final List<String> options;
  final String current;

  const _OptionPickerSheet({
    required this.title,
    required this.options,
    required this.current,
  });

  @override
  State<_OptionPickerSheet> createState() => _OptionPickerSheetState();
}

class _OptionPickerSheetState extends State<_OptionPickerSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = widget.options
        .where((o) => o.toLowerCase().replaceAll('_', ' ').contains(q))
        .toList();
    final trimmed = _query.trim();
    final hasExact = widget.options.any(
      (o) => o.toLowerCase() == trimmed.toLowerCase(),
    );
    final canAdd = trimmed.isNotEmpty && !hasExact;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: Material(
          color: Colors.white,
          clipBehavior: Clip.antiAlias,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF101828),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 22),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Search or add custom...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: const Color(0xFFF9FAFB),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFEAECF0)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFEAECF0)),
                      ),
                    ),
                  ),
                ),
                if (canAdd)
                  ListTile(
                    dense: true,
                    leading: const Icon(
                      Icons.add_circle_outline_rounded,
                      color: AppColors.companyPrimary,
                    ),
                    title: Text(
                      'Add "$trimmed"',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.companyPrimary,
                      ),
                    ),
                    onTap: () => Navigator.of(context).pop(trimmed),
                  ),
                Flexible(
                  child: filtered.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'No results found. Type to add a custom value.',
                            style: TextStyle(color: Color(0xFF667085)),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          padding: const EdgeInsets.only(bottom: 16),
                          itemCount: filtered.length,
                          itemBuilder: (_, i) {
                            final option = filtered[i];
                            final isSelected =
                                option.toLowerCase() ==
                                widget.current.trim().toLowerCase();
                            return ListTile(
                              dense: true,
                              title: Text(
                                option.replaceAll('_', ' '),
                                style: TextStyle(
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? AppColors.companyPrimary
                                      : const Color(0xFF101828),
                                ),
                              ),
                              trailing: isSelected
                                  ? const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.companyPrimary,
                                      size: 20,
                                    )
                                  : null,
                              onTap: () => Navigator.of(context).pop(option),
                            );
                          },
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
