import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/linked_caretaker.dart';
import '../../../providers/journey_state.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/caretaker_link_service.dart';
import '../../../services/offline_journey_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// "Share your journey" (Figma E04 `1:1720`, with E05 `1:1760` and E06
/// `1:1796` as the status line): what linked caretakers can and cannot see,
/// and one button to turn this journey's sharing on or off. Turning it off
/// hides the current journey at once, without ending it or unlinking.
class JourneySharingScreen extends StatefulWidget {
  const JourneySharingScreen({super.key});

  @override
  State<JourneySharingScreen> createState() => _JourneySharingScreenState();
}

class _JourneySharingScreenState extends State<JourneySharingScreen> {
  Future<List<LinkedCaretaker>>? _caretakers;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _caretakers ??= context.read<CaretakerLinkService>().linkedCaretakers(
      context.read<SessionState>().account?.id ?? '',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final journey = context.watch<JourneyState>();
    final plan = journey.plan;
    final back = SarthiButton(
      key: const Key('sharing-back'),
      label: l10n.backToTripAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: () => context.canPop()
          ? context.pop()
          : context.go(AppRoutePaths.travellerJourney),
    );

    return FutureBuilder<List<LinkedCaretaker>>(
      future: _caretakers,
      builder: (context, snapshot) {
        final linked = snapshot.data?.isNotEmpty ?? false;
        final practice = plan?.isPractice ?? false;
        final offline = journey.syncStatus == JourneySyncStatus.offline;
        final canShare = plan != null && !practice && linked;
        return SarthiScreenLayout(
          title: l10n.sharingTitle,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (practice) ...[
                InlineNotice(
                  key: const Key('practice-banner'),
                  message: l10n.practiceBanner,
                ),
                const SizedBox(height: AppSpacing.medium),
              ],
              if (offline && !practice) ...[
                InlineNotice(
                  key: const Key('offline-sharing-notice'),
                  message: l10n.offlineHelpUnavailable,
                ),
                const SizedBox(height: AppSpacing.medium),
              ],
              const IllustrationPanel(
                artwork: AppArtwork.caretaker,
                decorative: true,
              ),
              const SizedBox(height: AppSpacing.section),
              Text(l10n.sharingExplain, style: AppTypography.body),
              const SizedBox(height: AppSpacing.medium),
              Semantics(
                liveRegion: true,
                child: Text(
                  practice
                      ? l10n.sharingPractice
                      : !linked
                      ? l10n.sharingNoCaretaker
                      : journey.sharing && !offline
                      ? l10n.sharingOnStatus
                      : journey.sharing
                      ? l10n.journeySyncOffline
                      : l10n.sharingOffStatus,
                  key: const Key('sharing-status'),
                  style: AppTypography.personName,
                ),
              ),
            ],
          ),
          actions: [
            if (canShare)
              SarthiButton(
                key: const Key('toggle-sharing'),
                label: journey.sharing
                    ? l10n.turnSharingOffAction
                    : l10n.turnSharingOnAction,
                icon: journey.sharing ? Icons.visibility_off : Icons.visibility,
                onPressed: () => journey.setSharing(!journey.sharing),
              ),
            back,
          ],
        );
      },
    );
  }
}
