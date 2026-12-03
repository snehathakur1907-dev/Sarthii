import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/caretaker_alert.dart';
import '../../../models/linked_caretaker.dart';
import '../../../models/user_role.dart';
import '../../../providers/journey_state.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/alert_service.dart';
import '../../../services/assistance.dart';
import '../../../services/caretaker_link_service.dart';
import '../../../services/offline_journey_service.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/call_caretaker_button.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// One assistance screen for every situation (3H.1): H01 "Stay in a safe
/// place" (Figma `1:1230`) for feeling lost, and the same layout for a missed
/// stop (J05), not finding the place (J06) and asking for help (H02). Calm
/// guidance without directions, the emergency note, then Send help request
/// (only with a linked caretaker) and Back to my step. The journey is not
/// paused, moved on or rerouted. While sharing is off, the current step goes
/// with the request only if the traveller ticks "Also send my current step".
class AssistScreen extends StatefulWidget {
  const AssistScreen({super.key, required this.kind});

  final AssistKind kind;

  @override
  State<AssistScreen> createState() => _AssistScreenState();
}

class _AssistScreenState extends State<AssistScreen> {
  Future<List<LinkedCaretaker>>? _caretakers;
  var _includeStep = false;
  var _sending = false;
  String? _notice;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _caretakers ??= _load();
  }

  Future<List<LinkedCaretaker>> _load() => context
      .read<CaretakerLinkService>()
      .linkedCaretakers(context.read<SessionState>().account?.id ?? '');

  AlertKind get _alertKind => switch (widget.kind) {
    AssistKind.lost => AlertKind.lost,
    AssistKind.missedStop => AlertKind.missedStop,
    AssistKind.cannotFind => AlertKind.cannotFind,
    AssistKind.needHelp => AlertKind.helpRequested,
  };

  Future<void> _send() async {
    if (_sending) return;
    final l10n = AppLocalizations.of(context);
    final journey = context.read<JourneyState>();
    final travellerId = context.read<SessionState>().account?.id;
    if (travellerId == null) return;
    final plan = journey.plan;

    // Practice: show what would happen; nothing is sent.
    if (journey.inProgress && plan!.isPractice) {
      context.pushReplacement(AppRoutePaths.travellerHelpSent, extra: true);
      return;
    }

    setState(() {
      _sending = true;
      _notice = null;
    });
    final withStep = journey.inProgress && (journey.sharing || _includeStep);
    final result = await requestHelp(
      links: context.read<CaretakerLinkService>(),
      alerts: context.read<AlertService>(),
      travellerId: travellerId,
      kind: _alertKind,
      lastStep: withStep ? plan!.route.steps[journey.step].instruction : null,
    );
    if (!mounted) return;
    switch (result) {
      case HelpRequestSent():
        // Replaces this screen so Back cannot send it twice.
        context.pushReplacement(AppRoutePaths.travellerHelpSent, extra: false);
      case HelpRequestNoCaretaker():
        final caretakers = _load()..ignore();
        setState(() {
          _sending = false;
          _caretakers = caretakers;
        });
      case HelpRequestFailed():
        setState(() {
          _sending = false;
          _notice = l10n.helpSendFailed;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final journey = context.watch<JourneyState>();
    final practice = journey.inProgress && journey.plan!.isPractice;
    final offline = journey.syncStatus == JourneySyncStatus.offline;
    final (title, message) = switch (widget.kind) {
      AssistKind.lost => (l10n.assistLostTitle, l10n.assistLostMessage),
      AssistKind.missedStop => (
        l10n.assistMissedTitle,
        l10n.assistMissedMessage,
      ),
      AssistKind.cannotFind => (
        l10n.assistCannotFindTitle,
        l10n.assistCannotFindMessage,
      ),
      AssistKind.needHelp => (l10n.assistHelpTitle, l10n.assistHelpMessage),
    };
    final back = SarthiButton(
      key: const Key('assist-back'),
      label: journey.inProgress ? l10n.backToStepAction : l10n.backAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: () => journey.inProgress
          ? context.go(AppRoutePaths.travellerJourney)
          : context.canPop()
          ? context.pop()
          : context.go(AppRoutePaths.home(UserRole.traveller)),
    );

    return FutureBuilder<List<LinkedCaretaker>>(
      future: _caretakers,
      builder: (context, snapshot) {
        final loaded = snapshot.connectionState == ConnectionState.done;
        final linked = snapshot.data?.isNotEmpty ?? false;
        final canSend = practice || (!offline && loaded && linked);
        return SarthiScreenLayout(
          title: title,
          autoHelp: false,
          listenText: '$title. $message ${l10n.emergencyNote}',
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
                artwork: AppArtwork.help,
                decorative: true,
              ),
              const SizedBox(height: AppSpacing.section),
              Text(
                message,
                key: const Key('assist-message'),
                style: AppTypography.body,
              ),
              const SizedBox(height: AppSpacing.medium),
              InlineNotice(
                key: const Key('emergency-note'),
                message: l10n.emergencyNote,
              ),
              if (offline && !practice) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(
                  key: const Key('offline-help-unavailable'),
                  message: l10n.offlineHelpUnavailable,
                ),
              ],
              if (loaded && !linked && !practice && !offline) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(
                  key: const Key('assist-no-caretaker'),
                  message: l10n.helpNoCaretaker,
                ),
              ],
              if (canSend && !practice) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(
                  key: const Key('alert-contact-consent'),
                  message: l10n.alertContactConsentNote,
                ),
              ],
              if (canSend && journey.inProgress && !practice) ...[
                const SizedBox(height: AppSpacing.medium),
                if (journey.sharing)
                  Text(
                    l10n.stepIncludedNote,
                    key: const Key('step-included'),
                    style: AppTypography.fieldValue,
                  )
                else ...[
                  // Sharing is off: the step goes only with explicit consent.
                  CheckboxListTile(
                    key: const Key('include-step'),
                    value: _includeStep,
                    onChanged: (value) =>
                        setState(() => _includeStep = value ?? false),
                    title: Text(
                      l10n.includeStepLabel,
                      style: AppTypography.body,
                    ),
                    subtitle: Text(
                      l10n.includeStepHint,
                      style: AppTypography.fieldValue,
                    ),
                    activeColor: AppColors.brand,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ],
              ],
              if (_notice case final notice?) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(key: const Key('assist-notice'), message: notice),
              ],
            ],
          ),
          actions: [
            if (canSend)
              SarthiButton(
                key: const Key('assist-send'),
                label: l10n.sendHelpAction,
                icon: Icons.support_agent,
                onPressed: _sending ? null : _send,
              ),
            if (loaded && linked) const CallCaretakerButton(),
            back,
          ],
        );
      },
    );
  }
}
