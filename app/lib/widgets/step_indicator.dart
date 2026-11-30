import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/app_typography.dart';

/// Bold burgundy "STEP n OF m" label above a journey instruction (FD13).
///
/// Numbers follow the locale, so Nepali shows Devanagari digits.
class StepIndicator extends StatelessWidget {
  const StepIndicator({super.key, required this.current, required this.total})
    : assert(total >= 1, 'total must be at least 1'),
      assert(current >= 1 && current <= total, 'current must be 1..total');

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final format = NumberFormat.decimalPattern(locale);
    final currentText = format.format(current);
    final totalText = format.format(total);

    return Semantics(
      label: l10n.stepIndicatorSemantics(currentText, totalText),
      excludeSemantics: true,
      child: Text(
        l10n.stepIndicator(currentText, totalText),
        style: AppTypography.stepLabel,
      ),
    );
  }
}
