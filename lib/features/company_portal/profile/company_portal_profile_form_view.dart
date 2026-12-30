import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/skeleton/company_portal_skeletons.dart';
import '../home/company_portal_home_view.dart';
import 'company_portal_profile_controller.dart';

class CompanyPortalProfileFormView extends StatefulWidget {
  final Map<String, dynamic>? profile;
  final bool isInitialSetup;
  final String? initialPhone;
  final String? initialName;

  const CompanyPortalProfileFormView({
    super.key,
    this.profile,
    this.isInitialSetup = false,
    this.initialPhone,
    this.initialName,
  });

  @override
  State<CompanyPortalProfileFormView> createState() =>
      _CompanyPortalProfileFormViewState();
}

class _CompanyPortalProfileFormViewState
    extends State<CompanyPortalProfileFormView> {
  final _formKey = GlobalKey<FormState>();
  late final CompanyPortalProfileController controller;

  static const _gap = SizedBox(height: 10);

  @override
  void initState() {
    super.initState();
    controller = Get.put(CompanyPortalProfileController());
    controller.prefill(
      profile: widget.profile,
      initialName: widget.initialName,
      initialPhone: widget.initialPhone,
    );
  }

  ThemeData _compactTheme(BuildContext context) {
    final base = AppTheme.companyTheme(context);
    return base.copyWith(
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.profile != null;
    final media = MediaQuery.of(context);
    final s = (media.size.width / 390).clamp(0.85, 1.1);

    return MediaQuery(
      // Scales text with screen width and keeps the user's font setting.
      data: media.copyWith(
        textScaler: TextScaler.linear(media.textScaler.scale(1) * s),
      ),
      child: Theme(
        data: _compactTheme(context),
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            toolbarHeight: 50,
            backgroundColor: Colors.white,
            foregroundColor: AppColors.dark,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            title: Text(
              isEdit ? 'Edit Company Details' : 'Company Details',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: AppColors.dark,
              ),
            ),
            actions: [
              if (widget.isInitialSetup)
                TextButton(
                  onPressed: () =>
                      Get.offAll(() => const CompanyPortalHomeView()),
                  child: const Text(
                    'Skip',
                    style: TextStyle(
                      color: AppColors.companyPrimaryDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
            ],
          ),
          body: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                  child: Obx(() => _form(isEdit)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _form(bool isEdit) {
    final err = controller.error.value;
    final saving = controller.saving.value;
    final businessType = controller.businessType.value;
    final teamSize = controller.teamSizeRange.value;

    return Form(
      key: _formKey,
      child: LayoutBuilder(
        builder: (context, box) {
          final narrow = box.maxWidth < 380;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEdit
                    ? 'Update Company Credentials'
                    : 'Complete Company Profile',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.dark,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'Verified company profiles can publish tenders and review subcontractor bids.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 12),
              if (err != null) _errorBox(err),
              _card('Basic Information', [
                TextFormField(
                  controller: controller.nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Company Name *',
                    hintText: 'e.g. Apex Builders Pvt Ltd',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Company name is required'
                      : null,
                ),
                _gap,
                _pair(
                  narrow,
                  TextFormField(
                    controller: controller.contactEmailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Official Email *',
                      hintText: 'projects@company.com',
                    ),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Valid email required'
                        : null,
                  ),
                  TextFormField(
                    controller: controller.contactPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Contact Phone *',
                      hintText: '9876543210',
                    ),
                    validator: (v) => (v == null || v.trim().length < 10)
                        ? 'Valid 10-digit phone required'
                        : null,
                  ),
                ),
                _gap,
                TextFormField(
                  controller: controller.alternatePhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Alternate Phone',
                    hintText: 'Optional landline or backup phone',
                  ),
                ),
              ]),
              _card('Legal & Tax Registration', [
                TextFormField(
                  controller: controller.registrationNumberCtrl,
                  decoration: const InputDecoration(
                    labelText: 'CIN / Registration No.',
                    hintText: 'U45200PB2021PTC053912',
                  ),
                ),
                _gap,
                _pair(
                  narrow,
                  TextFormField(
                    controller: controller.gstNumberCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'GST Number',
                      hintText: '29AABCA1234F1Z5',
                    ),
                  ),
                  TextFormField(
                    controller: controller.panNumberCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'PAN Number',
                      hintText: 'AABCA1234F',
                    ),
                  ),
                ),
              ]),
              _card('Office Address', [
                TextFormField(
                  controller: controller.addressCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Street / Office Address',
                    hintText: 'Plot 14, Industrial Area',
                  ),
                ),
                _gap,
                ..._address(),
              ]),
              _card('Operations & Profile', [
                _pair(
                  narrow,
                  _dropdown(
                    label: 'Business Type',
                    value:
                        CompanyPortalProfileController.businessTypes.contains(
                          businessType,
                        )
                        ? businessType
                        : null,
                    items: CompanyPortalProfileController.businessTypes,
                    onChanged: (v) => controller.businessType.value = v,
                  ),
                  _dropdown(
                    label: 'Team Size',
                    value:
                        CompanyPortalProfileController.teamSizes.contains(
                          teamSize,
                        )
                        ? teamSize
                        : null,
                    items: CompanyPortalProfileController.teamSizes,
                    onChanged: (v) => controller.teamSizeRange.value = v,
                  ),
                ),
                _gap,
                TextFormField(
                  controller: controller.yearEstablishedCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Year Established',
                    hintText: '2016',
                  ),
                ),
                _gap,
                TextFormField(
                  controller: controller.specializationsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Specializations (comma separated)',
                    hintText: 'Commercial Buildings, Civil Infra, Industrial',
                  ),
                ),
                _gap,
                TextFormField(
                  controller: controller.operationalAreasCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Operational Cities (comma separated)',
                    hintText: 'Bengaluru, Chennai, Hyderabad',
                  ),
                ),
                _gap,
                TextFormField(
                  controller: controller.descriptionCtrl,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'About Company',
                    alignLabelWithHint: true,
                    hintText:
                        'Brief summary of active projects and construction capabilities...',
                  ),
                ),
              ]),
              const SizedBox(height: 4),
              SizedBox(
                height: 44,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.companyPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  onPressed: saving
                      ? null
                      : () => controller.submit(
                          formKey: _formKey,
                          isInitialSetup: widget.isInitialSetup,
                        ),
                  child: saving
                      ? const CompanySkeletonButtonContent(width: 140)
                      : Text(
                          isEdit
                              ? 'Save Company Details'
                              : 'Save & Enter Portal',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Side by side on normal screens, stacked on narrow ones.
  Widget _pair(bool narrow, Widget first, Widget second) {
    if (narrow) {
      return Column(children: [first, _gap, second]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 8),
        Expanded(child: second),
      ],
    );
  }

  List<Widget> _address() {
    final city = TextFormField(
      controller: controller.cityCtrl,
      decoration: const InputDecoration(
        labelText: 'City',
        hintText: 'Bengaluru',
      ),
    );
    final state = TextFormField(
      controller: controller.stateCtrl,
      decoration: const InputDecoration(
        labelText: 'State',
        hintText: 'Karnataka',
      ),
    );
    final pincode = TextFormField(
      controller: controller.pincodeCtrl,
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(
        labelText: 'Pincode',
        hintText: '560001',
      ),
    );

    // City on its own line, state and pincode side by side.
    return [
      city,
      _gap,
      _pair(false, state, pincode),
    ];
  }

  Widget _dropdown({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      menuMaxHeight: 300,
      borderRadius: BorderRadius.circular(12),
      dropdownColor: Colors.white,
      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
      style: const TextStyle(fontSize: 13, color: AppColors.dark),
      decoration: InputDecoration(labelText: label),
      items: items
          .map(
            (e) => DropdownMenuItem(
              value: e,
              child: Text(e, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _errorBox(String message) {
    return Container(
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.error),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(String title, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}