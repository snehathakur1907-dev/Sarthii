import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Inter is the Latin design face; Noto Sans Devanagari covers Nepali glyphs.
abstract final class AppTypography {
  static const _latin = 'Inter';
  static const _nepali = 'Noto Sans Devanagari';

  static const heading = TextStyle(
    fontFamily: _latin,
    fontFamilyFallback: [_nepali],
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 1.35,
    color: AppColors.brand,
  );

  static const body = TextStyle(
    fontFamily: _latin,
    fontFamilyFallback: [_nepali],
    fontSize: 24,
    fontWeight: FontWeight.w400,
    height: 1.35,
    color: AppColors.textPrimary,
  );

  static const button = TextStyle(
    fontFamily: _latin,
    fontFamilyFallback: [_nepali],
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.35,
    color: AppColors.textPrimary,
  );

  static const fieldLabel = TextStyle(
    fontFamily: _latin,
    fontFamilyFallback: [_nepali],
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.brand,
  );

  static const fieldValue = TextStyle(
    fontFamily: _latin,
    fontFamilyFallback: [_nepali],
    fontSize: 20,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  /// Header wordmark "Sarthi" (Figma: Inter Bold 26, burgundy).
  static const wordmark = TextStyle(
    fontFamily: _latin,
    fontFamilyFallback: [_nepali],
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: AppColors.brand,
  );

  /// Language pill text (Figma: Noto Sans Devanagari Bold 20).
  static const languagePill = TextStyle(
    fontFamily: _nepali,
    fontFamilyFallback: [_latin],
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.surface,
  );

  /// Journey "STEP n OF m" label; bold burgundy per FD13.
  static const stepLabel = TextStyle(
    fontFamily: _latin,
    fontFamilyFallback: [_nepali],
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.35,
    color: AppColors.brand,
  );

  /// Linked-person name (Figma: Bold 22, burgundy).
  static const personName = TextStyle(
    fontFamily: _latin,
    fontFamilyFallback: [_nepali],
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: AppColors.brand,
  );

  /// Account card title on the profile (Figma L01: Bold 25, burgundy).
  static const accountName = TextStyle(
    fontFamily: _latin,
    fontFamilyFallback: [_nepali],
    fontSize: 25,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: AppColors.brand,
  );

  /// Section heading inside a screen (Figma L01: Bold 26, burgundy).
  static const sectionHeading = TextStyle(
    fontFamily: _latin,
    fontFamilyFallback: [_nepali],
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: AppColors.brand,
  );

  /// One-time code (Figma `76:2679`: Bold 38, burgundy), spaced for
  /// reading aloud.
  static const codeDisplay = TextStyle(
    fontFamily: _latin,
    fontFamilyFallback: [_nepali],
    fontSize: 38,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: 2,
    color: AppColors.brand,
  );

  static const textTheme = TextTheme(
    displaySmall: heading,
    headlineMedium: heading,
    titleLarge: heading,
    bodyLarge: body,
    bodyMedium: fieldValue,
    labelLarge: button,
    labelMedium: fieldLabel,
  );
}
