import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_config.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../features/bloc/worker_blocs.dart';
import '../../notifications/notifications_screen.dart';

class CompanyAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onProfileTap;
  final String? logoUrl;
  final String? companyName;
  final bool showBackButton;
  final bool showNotifications;
  final bool showProfileAvatar;
  final VoidCallback? onBackPressed;

  /// null = normal white app bar.
  /// 0.0 to 1.0 = used on a gradient (0 = white text, 1 = normal dark text).
  final double? gradientProgress;

  const CompanyAppBar({
    super.key,
    this.onProfileTap,
    this.logoUrl,
    this.companyName,
    this.showBackButton = false,
    this.showNotifications = true,
    this.showProfileAvatar = true,
    this.onBackPressed,
    this.gradientProgress,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60);

  String? _resolveImageUrl(String? url) {
    if (url == null) return null;
    final trimmed = url.trim();
    if (trimmed.isEmpty || trimmed == 'null' || trimmed == 'undefined') {
      return null;
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final uri = Uri.tryParse(ApiConfig.baseUrl);
    if (uri != null) {
      final origin = '${uri.scheme}://${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
      return trimmed.startsWith('/') ? '$origin$trimmed' : '$origin/$trimmed';
    }
    return trimmed;
  }

  Widget _buildFallbackAvatar() {
    final letter = (companyName != null && companyName!.trim().isNotEmpty)
        ? companyName!.trim()[0].toUpperCase()
        : null;
    return Center(
      child: letter != null
          ? Text(
              letter,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            )
          : const Icon(
              Icons.business_rounded,
              size: 20,
              color: Colors.white,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resolvedLogoUrl = _resolveImageUrl(logoUrl);

    final onGradient = gradientProgress != null;
    final t = gradientProgress ?? 1.0;
    final textColor = Color.lerp(Colors.white, AppColors.dark, t)!;
    final accentColor = Color.lerp(Colors.white, AppColors.companyPrimary, t)!;
    final subtitleColor = Color.lerp(Colors.white, AppColors.textSecondary, t)!;

    return AppBar(
      toolbarHeight: 60,
      // The gradient layout paints the background when used on a gradient
      backgroundColor: onGradient ? Colors.transparent : AppColors.card,
      systemOverlayStyle: onGradient
          ? SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              // Android
              statusBarIconBrightness: t < 0.5 ? Brightness.light : Brightness.dark,
              // iOS
              statusBarBrightness: t < 0.5 ? Brightness.dark : Brightness.light,
            )
          : null,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleSpacing: showBackButton ? 0 : 16,
      leading: showBackButton
          ? IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor, size: 19),
              tooltip: 'Back',
              onPressed: onBackPressed ?? () => Navigator.maybePop(context),
            )
          : null,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: 'Flow',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                    letterSpacing: -0.5,
                  ),
                ),
                TextSpan(
                  text: 'Hire',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Workforce Recruitment',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: subtitleColor,
            ),
          ),
        ],
      ),
      actions: [
        if (showNotifications)
          BlocBuilder<NotificationsCubit, LoadState<List<WorkerNotification>>>(
            builder: (context, state) {
              final hasUnread = state is Loaded<List<WorkerNotification>> &&
                  state.data.any((n) => !n.isRead);

              return InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Theme(
                        data: AppTheme.companyTheme(context),
                        child: const NotificationsScreen(isCompany: true),
                      ),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Icon(
                        Icons.notifications_none_rounded,
                        color: textColor,
                        size: 24,
                      ),
                    ),
                    if (hasUnread)
                      Positioned(
                        top: 7,
                        right: 7,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: accentColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Color.lerp(AppColors.companyPrimary, Colors.white, t)!,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        if (showProfileAvatar)
          Padding(
            padding: const EdgeInsets.only(left: 6, right: 16),
            child: Center(
              child: InkWell(
                onTap: onProfileTap,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.companyPrimary,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.companyPrimary.withValues(alpha: 0.25),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  // White ring so the avatar stays visible on the gradient
                  foregroundDecoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 1 - t),
                      width: 1.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: resolvedLogoUrl != null
                      ? Image.network(
                          resolvedLogoUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _buildFallbackAvatar(),
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return _buildFallbackAvatar();
                          },
                        )
                      : _buildFallbackAvatar(),
                ),
              ),
            ),
          ),
      ],
    );
  }
}