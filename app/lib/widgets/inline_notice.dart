import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Calm message under a form (for example "try again later"), with an icon so
/// colour is not the only signal, announced to screen readers.
class InlineNotice extends StatelessWidget {
  const InlineNotice({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.brand),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: Text(
              message,
              style: AppTypography.fieldValue.copyWith(color: AppColors.brand),
            ),
          ),
        ],
      ),
    );
  }
}
