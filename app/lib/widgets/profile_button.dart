import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Round white profile button for the header (Figma `76:2730`, 56 dp).
/// The person picture is a temporary Material icon (FD20); [label] is the
/// screen-reader name.
class ProfileButton extends StatelessWidget {
  const ProfileButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  static const size = AppSpacing.secondaryButtonHeight;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const SizedBox.square(
            dimension: size,
            child: Icon(Icons.person_outline, size: 36, color: AppColors.brand),
          ),
        ),
      ),
    );
  }
}
