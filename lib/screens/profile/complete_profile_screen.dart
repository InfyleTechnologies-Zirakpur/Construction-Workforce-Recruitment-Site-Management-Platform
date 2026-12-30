import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/construction_skills.dart';
import '../../core/models/models.dart';
import '../../core/utils/api_error_parser.dart';
import '../../core/widgets/dialogs/app_confirm_dialog.dart';
import '../../features/bloc/worker_blocs.dart';
import '../home/home_page.dart';
import 'widgets/complete_profile_app_bar.dart';
import 'widgets/complete_profile_basic_info_card.dart';
import 'widgets/complete_profile_documents_studio.dart';
import 'widgets/complete_profile_hero_card.dart';
import 'widgets/complete_profile_section_card.dart';
import 'widgets/complete_profile_stats_bar.dart';
import 'widgets/complete_profile_trade_grid.dart';

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key, required this.phoneNumber});
  final String phoneNumber;

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  // ───────────────────────── STEPS ─────────────────────────
  static const List<String> _stepTitles = [
    'Basic Info',
    'Skills & Role',
    'Experience & Education',
    'Documents',
  ];
  int _step = 0;
  int get _lastStep => _stepTitles.length - 1;

  final _scrollController = ScrollController();
  final _formKey = GlobalKey<FormState>();

  String _workerName = '';
  final _cityController = TextEditingController();
  final _emailController = TextEditingController();
  final _skillSearchController = TextEditingController();
  final _experienceRoleController = TextEditingController();
  final _experienceCompanyController = TextEditingController();
  final _experienceYearsController = TextEditingController(text: '1');
  final _educationQualificationController = TextEditingController();
  final _educationInstituteController = TextEditingController();
  final _educationYearController = TextEditingController();

  String _selectedTrade = 'Site Engineer';
  List<String> _selectedTrades = ['Site Engineer'];
  String _selectedSkillCategoryKey = 'all';
  String _skillSearchQuery = '';

  Uint8List? _photoBytes;
  String? _photoUrl;
  bool _isUploadingPhoto = false;

  final Map<String, String?> _uploadedDocs = {
    'experience_certificate': null,
    'skill_certificate': null,
  };
  String? _uploadingDocType;
  bool _isSavingProfile = false;

  List<Map<String, dynamic>> get _filteredTradeOptions {
    final cats = ConstructionSkills.categories;
    final List<String> pool;
    if (_selectedSkillCategoryKey == 'all') {
      pool = ConstructionSkills.allSkills;
    } else {
      pool = cats
          .where((c) => c.key == _selectedSkillCategoryKey)
          .expand((c) => c.skills)
          .toList();
    }
    final q = _skillSearchQuery.trim().toLowerCase();
    final matched = q.isEmpty
        ? pool
        : pool
            .where((s) =>
                s.toLowerCase().contains(q) ||
                ConstructionSkills.specialtyFor(s).toLowerCase().contains(q))
            .toList();
    return ConstructionSkills.buildOptionMaps(matched);
  }

  void _addCustomSkill(String rawSkill) {
    final cleaned = rawSkill.trim();
    if (cleaned.isEmpty) return;

    final formatted = cleaned.length > 1
        ? '${cleaned[0].toUpperCase()}${cleaned.substring(1)}'
        : cleaned.toUpperCase();

    final alreadyExists = _selectedTrades.any(
      (s) => s.trim().toLowerCase() == formatted.toLowerCase(),
    );
    if (alreadyExists) {
      _skillSearchController.clear();
      setState(() => _skillSearchQuery = '');
      _showSnack('$formatted is already selected.');
      return;
    }

    if (_selectedTrades.length >= 4) {
      _showSnack('Maximum 4 trade skills can be selected.', isError: true);
      return;
    }

    setState(() {
      _selectedTrades.add(formatted);
      _selectedTrade = _selectedTrades.first;
      if (_experienceRoleController.text.isEmpty) {
        _experienceRoleController.text = _selectedTrade;
      }
      _skillSearchController.clear();
      _skillSearchQuery = '';
    });
  }

  bool get _canShowAddCustomSkillBanner {
    final q = _skillSearchQuery.trim().toLowerCase();
    if (q.length < 2 || _filteredTradeOptions.isEmpty) return false;
    final exactInOptions = _filteredTradeOptions.any(
      (o) => (o['name'] ?? '').toString().trim().toLowerCase() == q,
    );
    final alreadySelected = _selectedTrades.any(
      (s) => s.trim().toLowerCase() == q,
    );
    return !exactInOptions && !alreadySelected;
  }

  static const List<String> _citySuggestions = [
    'Mohali',
    'Chandigarh',
    'Zirakpur',
    'Panchkula',
    'Delhi NCR',
    'Ludhiana',
  ];

  static const List<Map<String, dynamic>> _documentSpecs = [
    {
      'type': 'skill_certificate',
      'title': 'Skill Certificate / ITI',
      'subtitle': 'Trade diploma, ITI certificate or license (mandatory)',
      'badge': 'Mandatory',
      'icon': Icons.workspace_premium_outlined,
      'isKey': true,
      'isMandatory': true,
    },
    {
      'type': 'experience_certificate',
      'title': 'Experience Certificate',
      'subtitle': 'Past site proof or contractor letter (optional)',
      'badge': 'Optional',
      'icon': Icons.work_history_outlined,
      'isKey': false,
      'isMandatory': false,
    },
  ];

  @override
  void initState() {
    super.initState();
    _cityController.addListener(() => setState(() {}));
    _emailController.addListener(() => setState(() {}));
    _experienceRoleController.addListener(() => setState(() {}));
    _experienceCompanyController.addListener(() => setState(() {}));
    _experienceYearsController.addListener(() => setState(() {}));
    _educationQualificationController.addListener(() => setState(() {}));

    const storage = FlutterSecureStorage();
    storage.read(key: 'workerName').then((val) {
      if (val != null && val.isNotEmpty && mounted) {
        setState(() => _workerName = val);
      }
    });
    storage.read(key: 'name').then((val) {
      if (val != null && val.isNotEmpty && mounted && _workerName.isEmpty) {
        setState(() => _workerName = val);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = context.read<ProfileCubit>().state;
      if (state is Loaded<WorkerProfile>) {
        final profile = state.data;
        if (profile.name.isNotEmpty &&
            profile.name != 'Worker' &&
            profile.name != 'Job Seeker') {
          setState(() => _workerName = profile.name);
        }
        if (profile.profilePhotoUrl != null &&
            profile.profilePhotoUrl!.trim().isNotEmpty) {
          setState(() => _photoUrl = profile.profilePhotoUrl!.trim());
        }
        if (profile.city.isNotEmpty) {
          _cityController.text = profile.city;
        }
        if (profile.email != null && profile.email!.isNotEmpty) {
          _emailController.text = profile.email!;
        }
        if (profile.skills.isNotEmpty) {
          setState(() {
            _selectedTrades = List<String>.from(profile.skills);
            _selectedTrade = profile.skills.first;
          });
        }
        if (profile.experience.isNotEmpty) {
          final exp = profile.experience.first;
          _experienceRoleController.text = exp.role;
          _experienceCompanyController.text = exp.company;
          _experienceYearsController.text =
              exp.years > 0 ? exp.years.toString() : '1';
        }
        if (profile.education.isNotEmpty) {
          final edu = profile.education.first;
          _educationQualificationController.text = edu.qualification;
          _educationInstituteController.text = edu.instituteName;
          _educationYearController.text = edu.yearOfPassing;
        }
        if (profile.documents.isNotEmpty) {
          setState(() {
            for (final doc in profile.documents) {
              final rawType = (doc['type'] ?? '').toString().toLowerCase();
              final filename =
                  (doc['filename'] ?? doc['title'] ?? 'Uploaded Document')
                      .toString();
              if (rawType.contains('experience')) {
                _uploadedDocs['experience_certificate'] = filename;
              } else if (rawType.contains('skill')) {
                _uploadedDocs['skill_certificate'] = filename;
              }
            }
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _cityController.dispose();
    _emailController.dispose();
    _skillSearchController.dispose();
    _experienceRoleController.dispose();
    _experienceCompanyController.dispose();
    _experienceYearsController.dispose();
    _educationQualificationController.dispose();
    _educationInstituteController.dispose();
    _educationYearController.dispose();
    super.dispose();
  }

  double _calculateProgress() {
    int points = 30; // Name already verified and set at signup
    if (_cityController.text.trim().isNotEmpty) points += 25;
    if (_selectedTrades.isNotEmpty) points += 25;
    if (_uploadedDocs['skill_certificate'] != null) points += 20;
    return (points / 100).clamp(0.0, 1.0);
  }

  int _countUploadedDocs() =>
      _uploadedDocs.values.where((v) => v != null).length;

  // ───────────────────────── STEP NAVIGATION ─────────────────────────
  bool _validateStep(int step) {
    switch (step) {
      case 0:
        if (!(_formKey.currentState?.validate() ?? true)) return false;
        if (_cityController.text.trim().isEmpty) {
          _showSnack('Please enter your city to continue.', isError: true);
          return false;
        }
        return true;
      case 1:
        if (_selectedTrades.isEmpty) {
          _showSnack('Please select at least one skill.', isError: true);
          return false;
        }
        return true;
      case 2:
        return true; // experience & education are optional
      case 3:
        if (_uploadedDocs['skill_certificate'] == null) {
          _showSnack(
            'Please upload your Skill Certificate / ITI to continue.',
            isError: true,
          );
          return false;
        }
        return true;
    }
    return true;
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  void _goNext() {
    FocusScope.of(context).unfocus();
    if (!_validateStep(_step)) return;
    if (_step < _lastStep) {
      setState(() => _step++);
      _scrollToTop();
    } else {
      _saveProfile();
    }
  }

  void _goBack() {
    FocusScope.of(context).unfocus();
    if (_step > 0) {
      setState(() => _step--);
      _scrollToTop();
    }
  }

  void _handleBackPress() {
    if (_step > 0) {
      _goBack();
      return;
    }
    AppConfirmDialog.show(
      context,
      title: 'Complete Your Profile',
      message:
          'Please complete your profile details and upload your mandatory skill certificate to start applying for site jobs.',
      confirmLabel: 'Continue Profile',
      cancelLabel: null,
      icon: Icons.assignment_ind_outlined,
      isDestructive: false,
    );
  }

  // ───────────────────────── UPLOADS ─────────────────────────
  Future<void> _pickPhoto() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image == null || !mounted) return;

      final bytes = await image.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        if (mounted) {
          _showSnack('Photo must be under 5MB.', isError: true);
        }
        return;
      }

      setState(() {
        _isUploadingPhoto = true;
      });

      if (!mounted) return;
      final profileCubit = context.read<ProfileCubit>();
      final url = await profileCubit.uploadPhoto(
        bytes: bytes,
        filename: image.name,
      );
      if (!mounted) return;

      if (url == null || url.trim().isEmpty) {
        setState(() {
          _photoBytes = null;
        });
        _showSnack(
          profileCubit.lastUploadError ??
              'Photo upload failed. Please try an image under 5MB.',
          isError: true,
        );
      } else {
        setState(() {
          _photoBytes = bytes;
          _photoUrl = url.trim();
        });
        _showSnack('Profile photo updated.');
        profileCubit.load();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _photoBytes = null;
        });
        _showSnack('Unable to pick photo: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  Future<void> _pickDocument(String type, String title) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true,
        withReadStream: true,
      );
      if (result == null || result.files.isEmpty || !mounted) return;
      final file = result.files.single;

      List<int>? bytes = file.bytes;
      if (bytes == null && file.readStream != null) {
        bytes = await file.readStream!.expand((chunk) => chunk).toList();
      }
      if (bytes == null || bytes.isEmpty || !mounted) {
        if (mounted) {
          _showSnack(
            'Could not read the selected file. Please try another file.',
            isError: true,
          );
        }
        return;
      }

      if (bytes.length > 10 * 1024 * 1024) {
        if (mounted) {
          _showSnack('File must be under 10MB.', isError: true);
        }
        return;
      }

      var filename = file.name.trim();
      final ext = (file.extension ?? '').trim().toLowerCase();
      if (ext.isNotEmpty && !filename.toLowerCase().endsWith('.$ext')) {
        filename = '$filename.$ext';
      }

      setState(() => _uploadingDocType = type);

      final profileCubit = context.read<ProfileCubit>();
      final document = await profileCubit.uploadDocument(
        bytes: bytes,
        filename: filename,
        type: type,
      );
      if (!mounted) return;

      setState(() {
        _uploadingDocType = null;
        if (document != null) {
          _uploadedDocs[type] = filename;
        }
      });

      if (document == null) {
        _showSnack(
          profileCubit.lastUploadError ??
              'Upload failed for $title. Please try again.',
          isError: true,
        );
      } else {
        _showSnack('$title uploaded successfully.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploadingDocType = null);
      _showSnack(
        ApiErrorParser.extractMessage(e, fallback: 'Failed to upload document.'),
        isError: true,
      );
    }
  }

  // ───────────────────────── SAVE ─────────────────────────
  void _saveProfile() {
    if (_uploadedDocs['skill_certificate'] == null) {
      _showSnack('Please upload your Skill Certificate / ITI to continue.',
          isError: true);
      return;
    }

    final email = _emailController.text.trim();
    final effectiveSkills =
        _selectedTrades.isNotEmpty ? _selectedTrades : [_selectedTrade];

    final expRole = _experienceRoleController.text.trim();
    final expCompany = _experienceCompanyController.text.trim();
    final expYears = _experienceYearsController.text
        .trim()
        .replaceAll(RegExp(r'[^0-9]'), '');

    final List<Map<String, dynamic>> experienceList = [];
    if (expCompany.isNotEmpty || expRole.isNotEmpty) {
      experienceList.add({
        'title': expRole.isNotEmpty ? expRole : effectiveSkills.first,
        'company': expCompany.isNotEmpty ? expCompany : 'XYZ Constructions',
        'years': expYears.isNotEmpty ? expYears : '1',
      });
    }

    final List<Map<String, dynamic>> educationList = [];
    final eduQual = _educationQualificationController.text.trim();
    final eduInst = _educationInstituteController.text.trim();
    final eduYear = _educationYearController.text.trim();
    if (eduQual.isNotEmpty || eduInst.isNotEmpty) {
      educationList.add({
        'qualification':
            eduQual.isNotEmpty ? eduQual : 'Trade / Formal Education',
        if (eduInst.isNotEmpty) 'instituteName': eduInst,
        if (eduYear.isNotEmpty) 'yearOfPassing': eduYear,
      });
    }

    final Map<String, dynamic> body = {
      if (_workerName.isNotEmpty) 'name': _workerName,
      'city': _cityController.text.trim(),
      'skills': effectiveSkills,
      'experience': experienceList,
      'education': educationList,
      'profileCompleted': true,
    };
    if (email.isNotEmpty) {
      body['email'] = email;
    }

    setState(() => _isSavingProfile = true);
    context.read<ProfileCubit>().update(body);
  }

  void _showSnack(String message, {bool isError = false}) {
    final lower = message.toLowerCase();
    final isNet = lower.contains('internet') ||
        lower.contains('connection') ||
        lower.contains('server') ||
        lower.contains('network') ||
        lower.contains('timed out');
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isNet
                  ? Icons.wifi_off_rounded
                  : (isError
                      ? Icons.error_outline_rounded
                      : Icons.check_circle_outline_rounded),
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                  fontSize: 13.5,
                ),
              ),
            ),
          ],
        ),
        backgroundColor:
            isError || isNet ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  // ───────────────────────── BUILD ─────────────────────────
  @override
  Widget build(BuildContext context) {
    final progress = _calculateProgress();
    final progressPercent = (progress * 100).toInt();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBackPress();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: CompleteProfileAppBar(
          progress: progress,
          progressPercent: progressPercent,
          onBackPressed: _handleBackPress,
        ),
        bottomNavigationBar: _buildBottomBar(),
        body: BlocListener<ProfileCubit, LoadState>(
          listener: (context, state) async {
            if (state is Loaded && _isSavingProfile) {
              setState(() => _isSavingProfile = false);

              const storageEncrypted = FlutterSecureStorage(
                aOptions: AndroidOptions(encryptedSharedPreferences: true),
              );
              const storagePlain = FlutterSecureStorage();

              await storageEncrypted.write(
                  key: 'profileCompleted', value: 'true');
              await storagePlain.write(key: 'profileCompleted', value: 'true');
              await storageEncrypted.write(
                  key: 'profileComplete', value: 'true');
              await storagePlain.write(key: 'profileComplete', value: 'true');

              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const HomePage()),
                (_) => false,
              );
            }
            if (state is Failed && _isSavingProfile) {
              setState(() => _isSavingProfile = false);
              _showSnack(state.message, isError: true);
            }
          },
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 580),
                child: Form(
                  key: _formKey,
                  child: ListView(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      _buildStepHeader(),
                      const SizedBox(height: 16),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        transitionBuilder: (child, anim) =>
                            FadeTransition(opacity: anim, child: child),
                        layoutBuilder: (current, previous) => Stack(
                          alignment: Alignment.topCenter,
                          children: [
                            ...previous,
                            if (current != null) current,
                          ],
                        ),
                        child: Column(
                          key: ValueKey<int>(_step),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: _buildStepContent(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── STEP HEADER ─────────────────────────
  Widget _buildStepHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'STEP ${_step + 1} OF ${_stepTitles.length}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
                letterSpacing: 0.8,
              ),
            ),
            Flexible(
              child: Text(
                _stepTitles[_step],
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.dark,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(_stepTitles.length, (i) {
            return Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 5,
                margin: EdgeInsets.only(
                  right: i == _stepTitles.length - 1 ? 0 : 6,
                ),
                decoration: BoxDecoration(
                  color: i <= _step
                      ? AppColors.primary
                      : const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  // ───────────────────────── BOTTOM BAR ─────────────────────────
   Widget _buildBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: BlocBuilder<ProfileCubit, LoadState>(
                builder: (context, state) {
                  final isSmall = MediaQuery.sizeOf(context).width < 380;
                  final isLastStep = _step == _lastStep;
                  final isLoading = isLastStep && state is Loading;
                  final isBusy = isLoading ||
                      _isUploadingPhoto ||
                      _uploadingDocType != null;

                  final text = isLoading
                      ? (isSmall ? 'Saving...' : 'Saving Profile...')
                      : (isLastStep
                          ? (isSmall
                              ? 'Save & Explore'
                              : 'Save Profile & Explore Jobs')
                          : 'Continue');

                  return Row(
                    children: [
                      if (_step > 0) ...[
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              onPressed: isBusy ? null : _goBack,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.dark,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8),
                                side: const BorderSide(
                                  color: AppColors.border,
                                  width: 1.2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Back',
                                  style: TextStyle(
                                    fontSize: isSmall ? 14 : 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        flex: 5,
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: isBusy ? null : _goNext,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: isLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.arrow_forward_rounded,
                                    size: 18),
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                text,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: isSmall ? 14 : 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── STEP CONTENT ─────────────────────────
  List<Widget> _buildStepContent() {
    switch (_step) {
      case 0:
        return _stepBasicInfo();
      case 1:
        return _stepSkills();
      case 2:
        return _stepExperienceEducation();
      default:
        return _stepDocuments();
    }
  }

  // STEP 1 — Hero + personal details
  List<Widget> _stepBasicInfo() {
    return [
      CompleteProfileHeroCard(
        displayName: _workerName,
        displayCity: _cityController.text,
        phoneNumber: widget.phoneNumber,
        selectedTrade: _selectedTrade,
        photoBytes: _photoBytes,
        photoUrl: _photoUrl,
        isUploadingPhoto: _isUploadingPhoto,
        onPickPhoto: _pickPhoto,
      ),
      const SizedBox(height: 14),
      CompleteProfileBasicInfoCard(
        cityController: _cityController,
        emailController: _emailController,
        citySuggestions: _citySuggestions,
        onSelectCity: (city) => setState(() => _cityController.text = city),
      ),
    ];
  }

  // STEP 2 — Skills (up to 4)
  List<Widget> _stepSkills() {
    return [
      CompleteProfileSectionCard(
        title: 'Select Skills & Role',
        subtitle: 'Choose up to 4 construction, machinery & site skills',
        icon: Icons.handyman_rounded,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.peachBackground,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.peachBorder),
          ),
          child: Text(
            '${_selectedTrades.length}/4',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.peachText,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_selectedTrades.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _selectedTrades.map((skill) {
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.peachBackground,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.peachBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            skill,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.peachText,
                            ),
                          ),
                        ),
                        if (_selectedTrades.length > 1) ...[
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () {
                              setState(() {
                                _selectedTrades.remove(skill);
                                _selectedTrade = _selectedTrades.first;
                              });
                            },
                            child: const Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _skillSearchController,
              onChanged: (v) => setState(() => _skillSearchQuery = v),
              onSubmitted: (v) {
                if (_filteredTradeOptions.isEmpty && v.trim().isNotEmpty) {
                  _addCustomSkill(v);
                }
              },
              decoration: InputDecoration(
                hintText: 'Search Site Engineer, JCB, Dumper Driver, QS...',
                hintStyle:
                    const TextStyle(fontSize: 13, color: AppColors.textMuted),
                prefixIcon: const Icon(Icons.search_rounded,
                    size: 18, color: AppColors.textSecondary),
                suffixIcon: _skillSearchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 16),
                        onPressed: () {
                          _skillSearchController.clear();
                          setState(() => _skillSearchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            if (_canShowAddCustomSkillBanner) ...[
              const SizedBox(height: 8),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _addCustomSkill(_skillSearchQuery),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.peachBackground,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.peachBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.add_circle_rounded,
                            size: 18, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Add "${_skillSearchQuery.trim()}"',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.dark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Add this skill',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildCategoryPill('all', 'All'),
                  for (final cat in ConstructionSkills.categories) ...[
                    const SizedBox(width: 6),
                    _buildCategoryPill(cat.key, cat.shortLabel),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: (MediaQuery.sizeOf(context).height * 0.38)
                    .clamp(220.0, 360.0),
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: CompleteProfileTradeGrid(
                  tradeOptions: _filteredTradeOptions,
                  selectedTrade: _selectedTrade,
                  selectedTrades: _selectedTrades,
                  searchQuery: _skillSearchQuery,
                  onAddCustomSkill: _addCustomSkill,
                  onTradeSelected: (trade) {
                    setState(() {
                      if (_selectedTrades.contains(trade)) {
                        if (_selectedTrades.length > 1) {
                          _selectedTrades.remove(trade);
                        }
                      } else {
                        if (_selectedTrades.length < 4) {
                          _selectedTrades.add(trade);
                        } else {
                          _showSnack('Maximum 4 trade skills can be selected.');
                        }
                      }
                      _selectedTrade = _selectedTrades.first;
                      if (_experienceRoleController.text.isEmpty) {
                        _experienceRoleController.text = _selectedTrade;
                      }
                    });
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  // STEP 3 — Experience + Education (both optional)
  List<Widget> _stepExperienceEducation() {
    return [
      CompleteProfileSectionCard(
        title: 'Work Experience',
        subtitle: 'Past company and site experience (optional)',
        icon: Icons.work_history_rounded,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: _labeledField(
                    label: 'Job Title / Trade',
                    controller: _experienceRoleController,
                    hint: 'e.g. Mason',
                    icon: Icons.badge_outlined,
                    capitalization: TextCapitalization.words,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: _labeledField(
                    label: 'Years',
                    controller: _experienceYearsController,
                    hint: 'e.g. 3',
                    icon: Icons.access_time_rounded,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _labeledField(
              label: 'Company / Contractor Name',
              controller: _experienceCompanyController,
              hint: 'e.g. XYZ Constructions',
              icon: Icons.business_outlined,
              capitalization: TextCapitalization.words,
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      CompleteProfileSectionCard(
        title: 'Education & Qualifications',
        subtitle: 'Add schooling, ITI, diploma, degree or safety certification',
        icon: Icons.school_rounded,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children:
                  ConstructionSkills.educationCategories.map((level) {
                final selected =
                    _educationQualificationController.text.trim().toLowerCase() ==
                        level.toLowerCase();
                return InkWell(
                  onTap: () {
                    setState(() {
                      _educationQualificationController.text =
                          selected ? '' : level;
                    });
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary
                          : AppColors.peachBackground,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : AppColors.peachBorder,
                      ),
                    ),
                    child: Text(
                      level,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : AppColors.peachText,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            _labeledField(
              label: 'Qualification / Course',
              controller: _educationQualificationController,
              hint: 'e.g. ITI Electrician / Diploma in Civil / 10th Pass',
              icon: Icons.school_outlined,
              capitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: _labeledField(
                    label: 'School / Institute',
                    controller: _educationInstituteController,
                    hint: 'e.g. Govt ITI / Polytechnic',
                    icon: Icons.account_balance_outlined,
                    capitalization: TextCapitalization.words,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: _labeledField(
                    label: 'Passing Year',
                    controller: _educationYearController,
                    hint: 'e.g. 2022',
                    icon: Icons.calendar_today_outlined,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  // STEP 4 — Summary + Documents
  List<Widget> _stepDocuments() {
  final isSmall = MediaQuery.sizeOf(context).width < 380;
  final count = _countUploadedDocs();
  final done = count == 2;

  final badge = Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: done ? const Color(0xFFDCFCE7) : AppColors.peachBackground,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: done ? const Color(0xFF86EFAC) : AppColors.peachBorder,
      ),
    ),
    child: Text(
      done ? '2/2 Uploaded ✓' : '$count/2 Uploaded',
      style: TextStyle(
        fontSize: isSmall ? 12 : 13,
        fontWeight: FontWeight.w700,
        color: done ? const Color(0xFF15803D) : AppColors.peachText,
      ),
    ),
  );

  return [
    CompleteProfileStatsBar(
      city: _cityController.text,
      selectedTrade: _selectedTrade,
      selectedCount: _selectedTrades.length,
      uploadedDocsCount: count,
    ),
    const SizedBox(height: 14),
    CompleteProfileSectionCard(
      title: 'Verification Documents',
      subtitle:
          'Skill certificate is mandatory; experience certificate is optional',
      icon: Icons.verified_user_rounded,
      trailing: isSmall ? null : badge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isSmall) ...[badge, const SizedBox(height: 12)],
          CompleteProfileDocumentsStudio(
            documentSpecs: _documentSpecs,
            uploadedDocs: _uploadedDocs,
            uploadingDocType: _uploadingDocType,
            onPickDocument: _pickDocument,
          ),
        ],
      ),
    ),
  ];
}

  // ───────────────────────── HELPERS ─────────────────────────
  Widget _labeledField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    TextCapitalization capitalization = TextCapitalization.none,
  }) {
    OutlineInputBorder border() => OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.dark,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: capitalization,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.dark,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle:
                const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
            prefixIcon: Icon(icon, size: 18, color: AppColors.textSecondary),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: border(),
            enabledBorder: border(),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryPill(String key, String label) {
    final isSelected = _selectedSkillCategoryKey == key;
    return InkWell(
      onTap: () => setState(() => _selectedSkillCategoryKey = key),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }
}