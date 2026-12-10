import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import 'app_text_theme.dart';

/// Single source of truth for the app's ThemeData. main.dart just calls
/// `AppTheme.build(context)` — add new component themes (chips, dialogs,
/// etc.) here as the app grows instead of styling widgets inline.
class AppTheme {
  AppTheme._();

  static ThemeData? _cachedDefaultTheme;
  static double? _lastDefaultWidth;

  static ThemeData? _cachedCompanyTheme;
  static double? _lastCompanyWidth;

  static ThemeData build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (_cachedDefaultTheme != null && _lastDefaultWidth == width) {
      return _cachedDefaultTheme!;
    }
    _lastDefaultWidth = width;

    final textTheme = AppTextTheme.build(context, Theme.of(context).textTheme);

    _cachedDefaultTheme = ThemeData(
      useMaterial3: true,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.background,
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.dark,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.dark,
        foregroundColor: Colors.white,
        elevation: 0,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: Colors.white),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
    return _cachedDefaultTheme!;
  }

  /// Theme configured for the Company flow with warm amber/yellow palette
  static ThemeData companyTheme(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (_cachedCompanyTheme != null && _lastCompanyWidth == width) {
      return _cachedCompanyTheme!;
    }
    _lastCompanyWidth = width;

    final textTheme = AppTextTheme.build(context, Theme.of(context).textTheme);

    _cachedCompanyTheme = ThemeData(
      useMaterial3: true,
      primaryColor: AppColors.companyPrimary,
      scaffoldBackgroundColor: AppColors.background,
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.companyPrimary,
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.companyPrimary,
        primary: AppColors.companyPrimary,
        secondary: AppColors.dark,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.dark,
        foregroundColor: Colors.white,
        elevation: 0,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: Colors.white),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.companyPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.companyPrimary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
    return _cachedCompanyTheme!;
  }
}
