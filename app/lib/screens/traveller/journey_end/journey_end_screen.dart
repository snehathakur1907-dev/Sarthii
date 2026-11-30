import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../providers/journey_state.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/backend_session_service.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// "End this trip?" (Figma `1:1496`): confirmation before an unfinished
/// trip ends, safe choice first (Keep travelling). Also used before signing
/// out during a trip and before choosing another route.
class JourneyEndScreen extends StatelessWidget {
  const JourneyEndScreen({super.key, this.next = EndTripNext.ended});

  final EndTripNext next;

  void _keep(BuildContext context) => context.canPop()
      ? context.pop()
      : context.go(AppRoutePaths.travellerJourney);

  void _end(BuildContext context) {
    final journey = context.read<JourneyState>();
    final placeId = journey.plan?.place.id;
    final practice = journey.plan?.isPractice ?? false;
    journey.endJourney();
    switch (next) {
      case EndTripNext.ended:
        context.go(AppRoutePaths.travellerJourney);
      case EndTripNext.chooseRoute:
        journey.finish();
        context.go(
          placeId == null || practice
              ? AppRoutePaths.home(UserRole.traveller)
              : AppRoutePaths.travellerDestination(placeId),
        );
      case EndTripNext.signOut:
        journey.finish();
        context.read<BackendSessionService>().signOut().ignore();
        context.read<SessionState>().signOut();
        context.go(AppRoutePaths.travellerSignIn);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final journey = context.watch<JourneyState>();
    final plan = journey.plan;
    final shared = plan != null && !plan.isPractice && journey.sharing;
    return StatusMessageLayout(
      title: l10n.endTripTitle,
      artwork: AppArtwork.help,
      message: switch (next) {
        EndTripNext.signOut => l10n.endTripSignOutMessage,
        _ => shared ? l10n.endTripMessageShared : l10n.endTripMessage,
      },
      actions: [
        SarthiButton(
          key: const Key('keep-travelling'),
          label: l10n.keepTravellingAction,
          icon: Icons.undo,
          onPressed: () => _keep(context),
        ),
        SarthiButton(
          key: const Key('confirm-end-trip'),
          label: next == EndTripNext.signOut
              ? l10n.endAndSignOutAction
              : l10n.yesEndTripAction,
          icon: Icons.stop_circle_outlined,
          variant: SarthiButtonVariant.secondary,
          onPressed: journey.inProgress ? () => _end(context) : null,
        ),
      ],
    );
  }
}
