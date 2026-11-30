import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

enum SarthiButtonVariant { primary, secondary, route, listen, help }

/// Full-width action button with an icon before its label (FD17).
///
/// The label wraps rather than truncating, and the minimum height is 68 dp,
/// so the button grows with large system text.
class SarthiButton extends StatelessWidget {
  const SarthiButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.variant = SarthiButtonVariant.primary,
    this.detail,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final SarthiButtonVariant variant;

  /// Extra line under the label; used by route buttons.
  final String? detail;

  static const iconSize = 28.0;
  static const iconGap = 10.0;
  static const horizontalPadding = 16.0;

  /// Background and text colours for each variant. Gold never has white text.
  static ({Color background, Color foreground}) colorsFor(
    SarthiButtonVariant variant,
  ) => switch (variant) {
    SarthiButtonVariant.primary => (
      background: AppColors.primary,
      foreground: AppColors.textPrimary,
    ),
    SarthiButtonVariant.secondary => (
      background: AppColors.surface,
      foreground: AppColors.brand,
    ),
    SarthiButtonVariant.route => (
      background: AppColors.info,
      foreground: AppColors.surface,
    ),
    SarthiButtonVariant.listen => (
      background: AppColors.listenBackground,
      foreground: AppColors.listenText,
    ),
    SarthiButtonVariant.help => (
      background: AppColors.brand,
      foreground: AppColors.surface,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final colors = colorsFor(variant);
    final style = ButtonStyle(
      backgroundColor: WidgetStatePropertyAll(colors.background),
      foregroundColor: WidgetStatePropertyAll(colors.foreground),
      iconColor: WidgetStatePropertyAll(colors.foreground),
      minimumSize: const WidgetStatePropertyAll(
        Size(0, AppSpacing.mainButtonHeight),
      ),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: AppSpacing.medium,
        ),
      ),
      textStyle: WidgetStatePropertyAll(
        AppTypography.button.copyWith(color: colors.foreground),
      ),
    );

    final labelText = Text(
      label,
      textAlign: TextAlign.center,
      style: AppTypography.button.copyWith(color: colors.foreground),
    );
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Decorative: the visible label is the semantics label.
        Icon(icon, size: iconSize),
        const SizedBox(width: iconGap),
        Flexible(
          child: detail == null
              ? labelText
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    labelText,
                    Text(
                      detail!,
                      textAlign: TextAlign.center,
                      style: AppTypography.body.copyWith(
                        color: colors.foreground,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );

    final button = variant == SarthiButtonVariant.secondary
        ? OutlinedButton(onPressed: onPressed, style: style, child: child)
        : FilledButton(onPressed: onPressed, style: style, child: child);
    return SizedBox(width: double.infinity, child: button);
  }
}
