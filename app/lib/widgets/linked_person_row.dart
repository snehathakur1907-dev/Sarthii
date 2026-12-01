import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radii.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Card showing a linked traveller or caretaker and their status.
///
/// The name and status always come from data. With [onTap] the whole card is
/// one button; without it, it is plain information.
class LinkedPersonRow extends StatelessWidget {
  const LinkedPersonRow({
    super.key,
    required this.name,
    required this.status,
    this.onTap,
  });

  final String name;
  final String status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.card),
      side: const BorderSide(color: AppColors.line),
    );
    final content = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppSpacing.linkedPersonMinHeight,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(name, style: AppTypography.personName),
                  const SizedBox(height: 4),
                  Text(status, style: AppTypography.fieldValue),
                ],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: AppSpacing.small),
              const Icon(Icons.chevron_right, color: AppColors.brand, size: 32),
            ],
          ],
        ),
      ),
    );

    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: Material(
          color: AppColors.surface,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: onTap == null
              ? content
              : InkWell(onTap: onTap, child: content),
        ),
      ),
    );
  }
}
