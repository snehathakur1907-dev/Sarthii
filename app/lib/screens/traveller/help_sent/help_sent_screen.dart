import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../providers/journey_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../widgets/call_caretaker_button.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// H06 "Help request sent" (Figma `1:1421`), only after the alert service
/// accepted the request (or, in practice, as a labelled simulation). It
/// says the caretaker can see it in Sarthi, not that anyone was notified.
/// Back returns to the same journey step.
class HelpSentScreen extends StatelessWidget {
  const HelpSentScreen({super.key, required this.practice});

  final bool practice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final inJourney = context.watch<JourneyState>().inProgress;
    void back() => context.go(
      inJourney
          ? AppRoutePaths.travellerJourney
          : AppRoutePaths.home(UserRole.traveller),
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: StatusMessageLayout(
        title: l10n.helpSentTitle,
        artwork: AppArtwork.done,
        autoHelp: false,
        message: practice ? l10n.practiceHelpSentMessage : l10n.helpSentMessage,
        footer: practice
            ? InlineNotice(
                key: const Key('practice-banner'),
                message: l10n.practiceBanner,
              )
            : InlineNotice(
                key: const Key('emergency-note'),
                message: l10n.emergencyNote,
              ),
        actions: [
          if (!practice) const CallCaretakerButton(),
          SarthiButton(
            key: const Key('help-sent-back'),
            label: inJourney ? l10n.backToStepAction : l10n.backHomeAction,
            icon: Icons.arrow_back,
            onPressed: back,
          ),
        ],
      ),
    );
  }
}
