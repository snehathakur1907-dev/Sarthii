import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_radii.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// One-time code card (Figma `76:2677`, deferred from 3B, FD21): a label,
/// the code in large letters and a note. Screen readers hear the code one
/// character at a time ("S A R 4 8 2 7 3 1") so it can be read out.
class CodeDisplay extends StatelessWidget {
  const CodeDisplay({
    super.key,
    required this.label,
    required this.code,
    this.note,
  });

  final String label;
  final String code;
  final String? note;

  /// "SAR-7K3M-P9Q2" → "S A R, 7 K 3 M, P 9 Q 2".
  static String spoken(String code) =>
      code.split('-').map((part) => part.split('').join(' ')).join(', ');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      label: [l10n.codeSpoken(label, spoken(code)), ?note].join('\n'),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 26),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTypography.stepLabel),
            const SizedBox(height: AppSpacing.medium),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                code,
                key: const Key('code-display-code'),
                style: AppTypography.codeDisplay,
              ),
            ),
            if (note case final note?) ...[
              const SizedBox(height: AppSpacing.medium),
              Text(note, style: AppTypography.fieldValue),
            ],
          ],
        ),
      ),
    );
  }
}
