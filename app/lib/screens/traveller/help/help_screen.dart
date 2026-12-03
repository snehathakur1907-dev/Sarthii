import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/linked_caretaker.dart';
import '../../../models/user_role.dart';
import '../../../providers/journey_state.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/caretaker_link_service.dart';
import '../../../services/offline_journey_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/call_caretaker_button.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// H02 "Help is here" (Figma `1:1269`), opened by HELP on any traveller
/// screen. It names the linked caretaker (from the link store), says Sarthi
/// is not an emergency service, and offers Call (3H.2), Send help request,
/// I feel lost and Back. A journey in progress is left exactly as it was.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final travellerId = context.select<SessionState, String>(
      (s) => s.account?.id ?? '',
    );
    final journey = context.watch<JourneyState>();
    final practice = journey.inProgress && journey.plan!.isPractice;
    final offline = journey.syncStatus == JourneySyncStatus.offline;
    final back = SarthiButton(
      key: const Key('help-back'),
      label: journey.inProgress ? l10n.backToStepAction : l10n.backAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: () => context.canPop()
          ? context.pop()
          : context.go(AppRoutePaths.home(UserRole.traveller)),
    );

    return FutureBuilder<List<LinkedCaretaker>>(
      future: context.read<CaretakerLinkService>().linkedCaretakers(
        travellerId,
      ),
      builder: (context, snapshot) {
        final caretakers = snapshot.data ?? const <LinkedCaretaker>[];
        final loading = snapshot.connectionState != ConnectionState.done;
        final canAsk = (!offline && caretakers.isNotEmpty) || practice;
        final message = offline && !practice
            ? l10n.offlineHelpUnavailable
            : loading
            ? l10n.loadingMessage
            : caretakers.length == 1
            ? l10n.helpOneCaretaker(caretakers.single.name)
            : caretakers.length > 1
            ? l10n.helpManyCaretakers
            : l10n.helpNoCaretaker;
        return SarthiScreenLayout(
          title: l10n.helpTitle,
          autoHelp: false,
          listenText: '${l10n.helpTitle}. $message ${l10n.emergencyNote}',
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (practice) ...[
                InlineNotice(
                  key: const Key('practice-banner'),
                  message: l10n.practiceHelpNote,
                ),
                const SizedBox(height: AppSpacing.medium),
              ],
              const IllustrationPanel(
                artwork: AppArtwork.caretaker,
                decorative: true,
              ),
              const SizedBox(height: AppSpacing.section),
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  key: const Key('help-message'),
                  style: AppTypography.body,
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              InlineNotice(
                key: const Key('emergency-note'),
                message: l10n.emergencyNote,
              ),
            ],
          ),
          actions: [
            if (caretakers.isNotEmpty)
              const CallCaretakerButton(variant: SarthiButtonVariant.primary),
            if (canAsk)
              SarthiButton(
                key: const Key('help-send'),
                label: l10n.sendHelpAction,
                icon: Icons.support_agent,
                variant: caretakers.isNotEmpty
                    ? SarthiButtonVariant.secondary
                    : SarthiButtonVariant.primary,
                onPressed: () => context.push(
                  AppRoutePaths.travellerAssist(AssistKind.needHelp),
                ),
              ),
            SarthiButton(
              key: const Key('help-lost'),
              label: l10n.feelLostAction,
              icon: Icons.explore_off_outlined,
              variant: canAsk
                  ? SarthiButtonVariant.secondary
                  : SarthiButtonVariant.primary,
              onPressed: () =>
                  context.push(AppRoutePaths.travellerAssist(AssistKind.lost)),
            ),
            back,
          ],
        );
      },
    );
  }
}
