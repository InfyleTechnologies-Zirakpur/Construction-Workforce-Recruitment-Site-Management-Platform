import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/api/api_client.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/notification_service.dart';
import '../../core/utils/api_error_parser.dart';
import '../../core/utils/responsive.dart';
import '../../features/repositories/company_repository.dart';
import '../company/company_home_screen.dart';
import '../company/company_profile_form_screen.dart';

class CompanyOtpScreen extends StatefulWidget {
  /// Normalized 10-digit phone (without +91)
  final String phone;
  final int resendSeconds;
  final String? initialAutoOtp;

  const CompanyOtpScreen({
    super.key,
    required this.phone,
    this.resendSeconds = 60,
    this.initialAutoOtp,
  });

  @override
  State<CompanyOtpScreen> createState() => _CompanyOtpScreenState();
}

class _CompanyOtpScreenState extends State<CompanyOtpScreen> {
  static const int _otpLength = 6;

  final _otpController = TextEditingController();
  final _focusNode = FocusNode();
  final _repo = CompanyRepository();

  Timer? _timer;
  int _secondsLeft = 0;
  bool _isVerifying = false;
  bool _isResending = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _startTimer(widget.resendSeconds);
    _focusNode.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final autoOtp = widget.initialAutoOtp?.trim() ?? '';
      if (autoOtp.length == _otpLength && !_isVerifying) {
        _otpController.text = autoOtp;
        _handleVerify();
      } else {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _startTimer(int seconds) {
    _timer?.cancel();
    setState(() => _secondsLeft = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  Future<void> _handleResend() async {
    if (_secondsLeft > 0 || _isResending || _isVerifying) return;
    setState(() {
      _isResending = true;
      _errorText = null;
    });
    _otpController.clear();
    try {
      final res = await _repo.resendSubcontractorOtp(
        phone: widget.phone,
        purpose: 'login',
      );
      final wait = (res['resendAvailableInSeconds'] as num?)?.toInt() ?? 60;
      _startTimer(wait);
      if (!mounted) return;
      _focusNode.requestFocus();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message']?.toString() ?? 'Login OTP resent'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorText = ApiErrorParser.extractMessage(
            e,
            fallback: 'Failed to resend OTP. Please try again shortly.',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  Future<void> _handleVerify() async {
    if (_isVerifying) return;
    final otp = _otpController.text.trim();
    if (otp.isEmpty) {
      setState(() => _errorText = 'Please enter the 6-digit verification code');
      return;
    }
    if (otp.length != _otpLength) {
      setState(() => _errorText = 'Enter all 6 digits of the verification code');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _errorText = null;
      _isVerifying = true;
    });

    try {
      final data = await _repo.verifySubcontractorLoginOtp(
        phone: widget.phone,
        otp: otp,
      );

      final accessToken = data['accessToken']?.toString();
      if (accessToken == null || accessToken.isEmpty) {
        throw Exception('Login failed: No access token received from server.');
      }

      ApiClient.setAuthToken(accessToken);

      const enc = FlutterSecureStorage(
        aOptions: AndroidOptions(encryptedSharedPreferences: true),
      );
      const plain = FlutterSecureStorage();

      Future<void> save(String key, String value) async {
        await enc.write(key: key, value: value);
        await plain.write(key: key, value: value);
      }

      await save('accessToken', accessToken);
      if (data['refreshToken'] != null) {
        await save('refreshToken', data['refreshToken'].toString());
      }

      final user = data['user'] ?? data['subcontractor'] ?? data;
      final subcontractor = data['subcontractor'];
      final serverRole = (user is Map && user['role'] != null)
          ? user['role'].toString()
          : 'subcontractor';
      final roleToSave =
          (serverRole == 'subcontractor' || serverRole == 'company')
              ? serverRole
              : 'subcontractor';

      await save('role', roleToSave);
      await save('phone', widget.phone);

      String compName = '';
      if (subcontractor is Map) {
        compName =
            (subcontractor['companyName'] ?? subcontractor['name'] ?? '')
                .toString();
      }
      if (user is Map) {
        if (user['isBlocked'] == true) {
          throw Exception(
            'This subcontractor account has been blocked. Please contact support.',
          );
        }
        if (user['id'] != null) await save('userId', user['id'].toString());
        if (user['email'] != null && user['email'].toString().isNotEmpty) {
          await save('email', user['email'].toString());
        }
        if (compName.isEmpty) {
          compName = (user['companyName'] ??
                  user['businessName'] ??
                  user['name'] ??
                  user['fullName'] ??
                  '')
              .toString();
        }
      }
      if (compName.isNotEmpty) await save('companyName', compName);

      bool profileComplete = data['isProfileComplete'] == true ||
          (subcontractor is Map && subcontractor['id'] != null) ||
          (user is Map &&
              (user['profileCompleted'] == true ||
                  user['isProfileComplete'] == true));

      if (!profileComplete) {
        try {
          final uid = user is Map ? user['id']?.toString() : null;
          final existing = await _repo.getCompanyByUserId(uid);
          if (existing != null && existing['id'] != null) {
            profileComplete = true;
            final n = existing['name']?.toString() ?? compName;
            if (n.isNotEmpty) await save('companyName', n);
          }
        } catch (_) {}
      }

      await save('profileCompleted', profileComplete.toString());
      await save('isProfileComplete', profileComplete.toString());

      NotificationService.instance.syncDeviceToken();

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => profileComplete
              ? const CompanyHomeScreen()
              : CompanyProfileFormScreen(
                  isInitialSetup: true,
                  initialEmail: user is Map ? user['email']?.toString() : null,
                  initialName: compName,
                ),
        ),
        (_) => false,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorText = ApiErrorParser.extractMessage(
            e,
            fallback: 'Invalid or expired OTP. Please verify and try again.',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF10141B),
      resizeToAvoidBottomInset: true,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 60;
          final fullHeight = MediaQuery.sizeOf(context).height;
          final headerHeight = isKeyboardOpen
              ? 110.0
              : (fullHeight * 0.36).clamp(240.0, 360.0);

          return SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    _buildHeader(headerHeight, isKeyboardOpen),
                    Expanded(child: _buildCard()),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(double height, bool isKeyboardOpen) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeInOut,
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/company_bg.jpg', fit: BoxFit.cover),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.65),
                  Colors.black.withValues(alpha: 0.25),
                  Colors.black.withValues(alpha: 0.75),
                ],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.w(24),
                vertical: context.h(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Image.asset(
                        'assets/logo_company.png',
                        width: isKeyboardOpen ? context.w(36) : context.w(48),
                        height: isKeyboardOpen ? context.w(36) : context.w(48),
                        fit: BoxFit.contain,
                      ),
                      IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  if (!isKeyboardOpen) ...[
                    const Spacer(),
                    RichText(
                      text: TextSpan(
                        text: 'Verify your \n',
                        style: TextStyle(
                          fontSize: context.sp(26),
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.15,
                          letterSpacing: -0.5,
                        ),
                        children: const [
                          TextSpan(
                            text: 'mobile number.',
                            style: TextStyle(color: AppColors.companyPrimary),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: context.h(6)),
                    Text(
                      'A secure 6-digit code has been sent to +91 ${widget.phone}',
                      style: TextStyle(
                        fontSize: context.sp(14),
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                    SizedBox(height: context.h(12)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        context.w(24),
        context.h(24),
        context.w(24),
        context.h(20) + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // CONTACT BADGE
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.phone_android_rounded,
                  color: AppColors.companyPrimary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Verification Code Sent To Mobile',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '+91 ${widget.phone}',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E2A38),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _isVerifying ? null : () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text(
                    'Edit',
                    style: TextStyle(
                      color: AppColors.companyPrimaryDark,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: context.h(24)),

          _buildOtpBoxes(),
          SizedBox(height: context.h(12)),

          if (_errorText != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.error_outline_rounded,
                    color: Color(0xFFDC2626),
                    size: 16,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _errorText!,
                    style: const TextStyle(
                      color: Color(0xFFDC2626),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: context.h(12)),
          ],

          // RESEND ROW
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  _secondsLeft > 0
                      ? 'Resend OTP in ${_secondsLeft}s'
                      : "Didn't receive the code?",
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              TextButton(
                onPressed: (_secondsLeft == 0 && !_isResending && !_isVerifying)
                    ? _handleResend
                    : null,
                child: Text(
                  'Resend OTP',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: (_secondsLeft == 0 && !_isResending)
                        ? AppColors.companyPrimaryDark
                        : const Color(0xFF94A3B8),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: context.h(20)),

          // VERIFY BUTTON
          SizedBox(
            width: double.infinity,
            height: context.h(52),
            child: ElevatedButton(
              onPressed: _isVerifying ? null : _handleVerify,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.companyPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isVerifying
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.2,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Verify & Sign In',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtpBoxes() {
    final text = _otpController.text;
    final hasFocus = _focusNode.hasFocus;

    return GestureDetector(
      onTap: () => _focusNode.requestFocus(),
      behavior: HitTestBehavior.opaque,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Hidden real text field
          Opacity(
            opacity: 0,
            child: TextField(
              controller: _otpController,
              focusNode: _focusNode,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(_otpLength),
              ],
              onChanged: (val) {
                setState(() => _errorText = null);
                if (val.length == _otpLength) _handleVerify();
              },
            ),
          ),

          // Responsive boxes: width adapts to available space
          Builder(
            builder: (context) {
              const gap = 8.0;
              // Card has context.w(24) horizontal padding on each side.
              final availableWidth =
                  MediaQuery.sizeOf(context).width - context.w(24) * 2;
              final boxW =
                  ((availableWidth - gap * (_otpLength - 1)) / _otpLength)
                      .clamp(38.0, 56.0);
              final boxH = boxW * 1.15;

              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_otpLength, (index) {
                  final digit = index < text.length ? text[index] : '';
                  final isCurrent = index == text.length && hasFocus;
                  final filled = digit.isNotEmpty;

                  return Padding(
                    padding: EdgeInsets.only(
                      right: index == _otpLength - 1 ? 0 : gap,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      width: boxW,
                      height: boxH,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: filled
                            ? AppColors.companyPrimary.withValues(alpha: 0.08)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isCurrent
                              ? AppColors.companyPrimary
                              : (_errorText != null
                                  ? const Color(0xFFE53935)
                                  : (filled
                                      ? AppColors.companyPrimary
                                      : const Color(0xFFCBD5E1))),
                          width: isCurrent || filled ? 1.8 : 1.2,
                        ),
                      ),
                      child: Text(
                        digit,
                        style: TextStyle(
                          fontSize: boxW * 0.46,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1E2A38),
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ],
      ),
    );
  }
}