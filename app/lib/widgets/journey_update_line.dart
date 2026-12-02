import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/journey_snapshot.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/trip_format.dart';
import 'inline_notice.dart';

/// When a journey snapshot was last updated. A recent one shows "Last
/// update: Today · 08:12" with a clock; an old one (FD35) shows a notice
/// that it may be out of date, so stale data is never presented as live.
class JourneyUpdateLine extends StatelessWidget {
  const JourneyUpdateLine({super.key, required this.journey, this.now});

  final JourneySnapshot journey;

  /// For tests; defaults to the current time.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final current = now ?? DateTime.now();
    final localUpdate = journey.updatedAt.toLocal();
    final when = l10n.tripSummary(
      tripDay(l10n, locale, localUpdate, current),
      tripTime(locale, localUpdate),
    );
    if (journey.isStale(current)) {
      return InlineNotice(
        key: const Key('journey-stale'),
        message: l10n.journeyStale(when),
      );
    }
    return MergeSemantics(
      child: Row(
        key: const Key('journey-updated'),
        children: [
          const Icon(Icons.schedule, color: AppColors.brand),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: Text(l10n.lastUpdateAt(when), style: AppTypography.body),
          ),
        ],
      ),
    );
  }
}
