import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radii.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static ThemeData get light {
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.card),
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadii.card),
      borderSide: const BorderSide(color: AppColors.line),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      colorScheme: const ColorScheme.light(
        primary: AppColors.brand,
        onPrimary: AppColors.surface,
        secondary: AppColors.primary,
        onSecondary: AppColors.textPrimary,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
      ),
      scaffoldBackgroundColor: AppColors.background,
      textTheme: AppTypography.textTheme,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textPrimary,
          minimumSize: const Size(0, AppSpacing.mainButtonHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          shape: rounded,
          textStyle: AppTypography.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.brand,
          minimumSize: const Size(0, AppSpacing.mainButtonHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          shape: rounded,
          side: const BorderSide(color: AppColors.line),
          textStyle: AppTypography.button.copyWith(color: AppColors.brand),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: rounded.copyWith(
          side: const BorderSide(color: AppColors.line, width: 1.5),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        constraints: const BoxConstraints(minHeight: AppSpacing.inputHeight),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: AppSpacing.medium,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.brand, width: 2),
        ),
        labelStyle: AppTypography.fieldLabel,
        hintStyle: AppTypography.fieldValue,
      ),
    );
  }
}
