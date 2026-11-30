import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../mock/practice_journey.dart';
import '../../../models/user_role.dart';
import '../../../providers/journey_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// Practice mode entry (no Figma frame; FD39): explains that the steps are
/// made up and must not be followed for real, and that practice is not saved
/// or sent to a caretaker, then starts the made-up practice journey.
class PracticeIntroScreen extends StatelessWidget {
  const PracticeIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // One trip at a time, practice or real.
    final busy = context.watch<JourneyState>().inProgress;
    return SarthiScreenLayout(
      title: l10n.practiceAction,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineNotice(
            key: const Key('practice-banner'),
            message: l10n.practiceBanner,
          ),
          const SizedBox(height: AppSpacing.medium),
          const IllustrationPanel(artwork: AppArtwork.walk, decorative: true),
          const SizedBox(height: AppSpacing.section),
          Text(l10n.practiceIntro, style: AppTypography.body),
          const SizedBox(height: AppSpacing.medium),
          Text(l10n.practiceNoRecord, style: AppTypography.body),
          if (busy) ...[
            const SizedBox(height: AppSpacing.medium),
            InlineNotice(
              key: const Key('trip-in-progress'),
              message: l10n.tripInProgressNotice,
            ),
          ],
        ],
      ),
      actions: [
        if (busy)
          SarthiButton(
            key: const Key('go-to-my-trip'),
            label: l10n.goToMyTripAction,
            icon: Icons.directions_walk,
            onPressed: () => context.push(AppRoutePaths.travellerJourney),
          )
        else
          SarthiButton(
            key: const Key('start-practice'),
            label: l10n.startPracticeAction,
            icon: Icons.play_arrow,
            onPressed: () {
              if (context.read<JourneyState>().start(practiceJourney(l10n))) {
                context.push(AppRoutePaths.travellerJourney);
              }
            },
          ),
        SarthiButton(
          key: const Key('practice-back'),
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutePaths.home(UserRole.traveller)),
        ),
      ],
    );
  }
}
