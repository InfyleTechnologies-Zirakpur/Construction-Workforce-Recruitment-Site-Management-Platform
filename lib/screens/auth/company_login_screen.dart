import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/config/demo_auto_login_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/api_error_parser.dart';
import '../../core/utils/responsive.dart';
import '../../features/repositories/company_repository.dart';
import 'choose_role_screen.dart';
import 'company_otp_screen.dart';
import 'company_register_screen.dart';

class CompanyLoginScreen extends StatefulWidget {
  const CompanyLoginScreen({super.key});

  @override
  State<CompanyLoginScreen> createState() => _CompanyLoginScreenState();
}

class _CompanyLoginScreenState extends State<CompanyLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController();
  final _repo = CompanyRepository();

  bool _loading = false;
  String? _error;
  String? _lastAutoLoginPhone;

  @override
  void initState() {
    super.initState();
    _phoneCtrl.addListener(_onPhoneChangedForDemoAutoLogin);
  }

  void _onPhoneChangedForDemoAutoLogin() {
    final normalized = DemoAutoLoginConfig.normalizePhone(_phoneCtrl.text);
    if (!DemoAutoLoginConfig.isSubcontractorDemo(normalized)) {
      _lastAutoLoginPhone = null;
      return;
    }
    if (_lastAutoLoginPhone != normalized && !_loading) {
      _lastAutoLoginPhone = normalized;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_loading) _sendOtp();
      });
    }
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  String _normalizedPhone() {
    var digits = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      digits = digits.substring(2);
    } else if (digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    return digits;
  }

  Future<void> _sendOtp() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });

    final phone = _normalizedPhone();
    try {
      final res = await _repo.sendSubcontractorLoginOtp(phone: phone);
      final waitSec = (res['resendAvailableInSeconds'] as num?)?.toInt() ?? 60;
      final autoOtp = res['otp']?.toString().trim() ?? '';
      final initialAutoOtp = autoOtp.length == 6 &&
              (res['autoLogin'] == true ||
                  DemoAutoLoginConfig.isSubcontractorDemo(phone))
          ? autoOtp
          : null;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message']?.toString() ?? 'OTP sent to +91 $phone'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CompanyOtpScreen(
            phone: phone,
            resendSeconds: waitSec,
            initialAutoOtp: initialAutoOtp,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiErrorParser.extractMessage(
            e,
            fallback:
                'Unable to send OTP. Verify your registered mobile number.',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputBorder _border(Color color, [double width = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final isNetworkError = _error != null &&
        ['internet', 'connection', 'server', 'network', 'timed out']
            .any((k) => _error!.toLowerCase().contains(k));

    return Theme(
      data: AppTheme.companyTheme(context),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: context.h(290),
              child: ShaderMask(
                shaderCallback: (rect) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black, Colors.black, Colors.transparent],
                  stops: [0.0, 0.75, 1.0],
                ).createShader(rect),
                blendMode: BlendMode.dstIn,
                child: Opacity(
                  opacity: 0.85,
                  child: Image.asset(
                    'assets/company_bg.jpg',
                    fit: BoxFit.cover,
                    alignment: Alignment.topRight,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.w(16),
                      vertical: context.h(8),
                    ),
                    child: Row(
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () {
                            FocusScope.of(context).unfocus();
                            if (Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            } else {
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(
                                  builder: (_) => const ChooseRoleScreen(),
                                ),
                                (_) => false,
                              );
                            }
                          },
                          child: const Padding(
                            padding: EdgeInsets.all(6.0),
                            child: Icon(Icons.arrow_back,
                                color: Color(0xFF1E2A38), size: 24),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Flexible(
                          child: Text(
                            'Sub Contractor Login',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E2A38),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.symmetric(horizontal: context.w(24)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: context.h(16)),
                          Image.asset(
                            'assets/logo_company.png',
                            width: context.w(62),
                            height: context.w(62),
                            fit: BoxFit.contain,
                          ),
                          SizedBox(height: context.h(22)),
                          Text(
                            'Hire workers faster',
                            style: TextStyle(
                              fontSize: context.sp(28),
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF111827),
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: context.h(8)),
                          Text(
                            'Sign in with your registered mobile number to manage jobs, applications and tenders.',
                            style: TextStyle(
                              fontSize: context.sp(16),
                              color: const Color(0xFF6B7280),
                              height: 1.4,
                            ),
                          ),
                          SizedBox(height: context.h(28)),
                          Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TextFormField(
                                  controller: _phoneCtrl,
                                  enabled: !_loading,
                                  keyboardType: TextInputType.phone,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _sendOtp(),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(10),
                                  ],
                                  style: const TextStyle(
                                    fontSize: 17,
                                    color: Color(0xFF1E2A38),
                                    fontWeight: FontWeight.w600,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'Mobile Number (10 digits)',
                                    hintStyle: const TextStyle(
                                      color: Color(0xFF9CA3AF),
                                      fontSize: 15,
                                    ),
                                    prefixIcon: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.phone_android_rounded,
                                              color: Color(0xFF6B7280),
                                              size: 20),
                                          SizedBox(width: 6),
                                          Text(
                                            '+91',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF1E2A38),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    filled: true,
                                    fillColor: Colors.white,
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 15),
                                    border: _border(const Color(0xFFE5E7EB)),
                                    enabledBorder:
                                        _border(const Color(0xFFE5E7EB)),
                                    focusedBorder: _border(
                                        AppColors.companyPrimary, 1.5),
                                  ),
                                  validator: (_) {
                                    final digits = _normalizedPhone();
                                    if (digits.isEmpty) {
                                      return 'Mobile number is required';
                                    }
                                    if (!RegExp(r'^[6-9]\d{9}$')
                                        .hasMatch(digits)) {
                                      return 'Enter a valid 10-digit Indian mobile number';
                                    }
                                    return null;
                                  },
                                ),
                                SizedBox(height: context.h(18)),
                                if (_error != null) ...[
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEE2E2),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: const Color(0xFFEF4444)
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          isNetworkError
                                              ? Icons.wifi_off_rounded
                                              : Icons.error_outline_rounded,
                                          color: const Color(0xFFDC2626),
                                          size: 18,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            _error!,
                                            style: const TextStyle(
                                              color: Color(0xFF991B1B),
                                              fontSize: 15,
                                              fontWeight: FontWeight.w500,
                                              height: 1.3,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: context.h(16)),
                                ],
                                SizedBox(
                                  width: double.infinity,
                                  height: context.h(52),
                                  child: ElevatedButton(
                                    onPressed: _loading ? null : _sendOtp,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.companyPrimary,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: _loading
                                        ? const SizedBox(
                                            height: 22,
                                            width: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text(
                                            'Send OTP',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 18,
                                              color: Colors.white,
                                            ),
                                          ),
                                  ),
                                ),
                                SizedBox(height: context.h(18)),
                                Center(
                                  child: TextButton(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const CompanyRegisterScreen(),
                                      ),
                                    ),
                                    child: const Text.rich(
                                      TextSpan(
                                        text:
                                            "Don't have a sub contractor account? ",
                                        style: TextStyle(
                                          color: Color(0xFF6B7280),
                                          fontSize: 16,
                                        ),
                                        children: [
                                          TextSpan(
                                            text: 'Sign Up',
                                            style: TextStyle(
                                              color: AppColors.companyPrimary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                                SizedBox(height: context.h(12)),
                                Center(
                                  child: TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text(
                                      'Back to seeker login',
                                      style: TextStyle(
                                        color: AppColors.companyPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 17,
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(height: context.h(24)),
                              ],
                            ),
                          ),
                        ],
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
}