import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants/app_colors.dart';
import '../../features/company_portal/auth/company_portal_login_view.dart';
import 'company_login_screen.dart';
import 'login_screen.dart';

class ChooseRoleScreen extends StatefulWidget {
  const ChooseRoleScreen({super.key});

  @override
  State<ChooseRoleScreen> createState() => _ChooseRoleScreenState();
}

class _ChooseRoleScreenState extends State<ChooseRoleScreen> {
  int? _pressedIndex;

  void _onRoleSelected(int index) {
    final Widget destination = switch (index) {
      0 => const LoginScreen(),
      1 => const CompanyLoginScreen(),
      _ => const CompanyPortalLoginView(),
    };
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 250),
      ),
    );
  }

  /// 1.0 on a 390 x 800 phone or larger, down to 0.8 on small ones.
  double _scale(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return math.min(size.width / 390, size.height / 800).clamp(0.8, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final s = _scale(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFFBFBFC),
        body: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/choose_role_bg.png',
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Center(
                        heightFactor: 1,
                        child: ConstrainedBox(
                          // Keeps cards from stretching on tablets
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 24 * s,
                              vertical: 18 * s,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildLogo(s),
                                SizedBox(height: 22 * s),
                                Text(
                                  'Choose your role',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 30 * s,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF071D3E),
                                    letterSpacing: -0.6,
                                  ),
                                ),
                                SizedBox(height: 8 * s),
                                Text(
                                  'Select how you want to get started today',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 15 * s,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF6B788E),
                                    height: 1.35,
                                  ),
                                ),
                                SizedBox(height: 22 * s),
                                _buildRoleCard(
                                  index: 0,
                                  scale: s,
                                  title: 'Job Seeker',
                                  description:
                                      'Your next job is just a tap away. Explore verified site work & trusted employers.',
                                  imageAsset: 'assets/role_job_seeker.png',
                                  cardBgColor: const Color(0xFFF0F7FE),
                                  cardBorderColor: const Color(0xFFD2E5FC),
                                  waveColor: const Color(0xFFA2D1FD),
                                  buttonBgColor: const Color(0xFFD8E9FE),
                                  arrowColor: AppColors.primary,
                                  onTap: () => _onRoleSelected(0),
                                ),
                                SizedBox(height: 14 * s),
                                _buildRoleCard(
                                  index: 1,
                                  scale: s,
                                  title: 'Sub Contractor',
                                  description:
                                      'Your next skilled crew is ready. Hire verified tradesmen & manage site hiring.',
                                  imageAsset: 'assets/role_company.png',
                                  cardBgColor: AppColors.companySurface,
                                  cardBorderColor: AppColors.companyBorder,
                                  waveColor: AppColors.companyWave,
                                  buttonBgColor: AppColors.companyButtonBg,
                                  arrowColor: AppColors.companyPrimary,
                                  onTap: () => _onRoleSelected(1),
                                ),
                                SizedBox(height: 14 * s),
                                _buildRoleCard(
                                  index: 2,
                                  scale: s,
                                  title: 'Company',
                                  description:
                                      'Manage projects, site teams, tenders, hiring & accounts in one portal.',
                                  imageAsset: 'assets/Company.png',
                                  cardBgColor: AppColors.companySurface,
                                  cardBorderColor: AppColors.companyBorder,
                                  waveColor: AppColors.companyWave,
                                  buttonBgColor: AppColors.companyButtonBg,
                                  arrowColor: AppColors.companyPrimaryDark,
                                  onTap: () => _onRoleSelected(2),
                                ),
                                SizedBox(height: 24 * s),
                                Text(
                                  'FlowHire • Your next job, your next crew, all in one place.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13 * s,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF64748B),
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogo(double s) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          const TextSpan(
            children: [
              TextSpan(
                text: 'Flow',
                style: TextStyle(color: Color(0xFF071D3E)),
              ),
              TextSpan(
                text: 'Hire',
                style: TextStyle(color: Color(0xFFF5A623)),
              ),
            ],
          ),
          style: GoogleFonts.plusJakartaSans(
            fontSize: 32 * s,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Workforce Recruitment',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13.5 * s,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF6B788E),
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  Widget _buildRoleCard({
    required int index,
    required double scale,
    required String title,
    required String description,
    required String imageAsset,
    required Color cardBgColor,
    required Color cardBorderColor,
    required Color waveColor,
    required Color buttonBgColor,
    required Color arrowColor,
    required VoidCallback onTap,
  }) {
    final isPressed = _pressedIndex == index;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressedIndex = index),
      onTapUp: (_) => setState(() => _pressedIndex = null),
      onTapCancel: () => setState(() => _pressedIndex = null),
      onTap: onTap,
      child: AnimatedScale(
        scale: isPressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeInOut,
        child: Container(
          width: double.infinity,
          constraints: BoxConstraints(minHeight: 118 * scale),
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: cardBorderColor, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: cardBorderColor.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22.5),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  right: 0,
                  bottom: 0,
                  width: 170 * scale,
                  height: 80 * scale,
                  child: CustomPaint(
                    painter: _CardCornerWavePainter(color: waveColor),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14 * scale,
                    vertical: 12 * scale,
                  ),
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: 88 * scale,
                        child: Image.asset(
                          imageAsset,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                      SizedBox(width: 10 * scale),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 19.5 * scale,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF071D3E),
                                letterSpacing: -0.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              description,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5 * scale,
                                fontWeight: FontWeight.w400,
                                color: const Color(0xFF6B788E),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8 * scale),
                      Container(
                        width: 42 * scale,
                        height: 42 * scale,
                        decoration: BoxDecoration(
                          color: buttonBgColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          color: arrowColor,
                          size: 22 * scale,
                        ),
                      ),
                    ],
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

/// Paints the smooth organic wave in the bottom-right corner of the role card
class _CardCornerWavePainter extends CustomPainter {
  final Color color;

  const _CardCornerWavePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(
        size.width * 0.55,
        size.height * 0.1,
        size.width,
        size.height * 0.45,
      )
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CardCornerWavePainter oldDelegate) =>
      oldDelegate.color != color;
}