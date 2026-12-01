import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/journey_snapshot.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/journey_monitor_service.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/caretaker_navigation.dart';
import '../../../utils/journey_labels.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/journey_update_line.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// C08 "Journey progress" (Figma `1:2221`) for the chosen traveller: the
/// latest journey snapshot with each step labelled Completed, Now, Next or
/// Then (word and icon, not colour alone), when it was last updated, and a
/// notice if that is old. Check again reloads it. Figma's sample steps are
/// not used; Call is not ready until 3H.
class JourneyProgressScreen extends StatefulWidget {
  const JourneyProgressScreen({super.key});

  @override
  State<JourneyProgressScreen> createState() => _JourneyProgressScreenState();
}

class _JourneyProgressScreenState extends State<JourneyProgressScreen> {
  Future<JourneySnapshot?>? _journey;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _journey ??= _load();
  }

  Future<JourneySnapshot?> _load() {
    final scope = context.read<SessionState>().caretakerScope;
    if (scope == null) return Future.value();
    return context.read<JourneyMonitorService>().currentJourney(
      caretakerId: scope.caretakerId,
      travellerId: scope.traveller.id,
    );
  }

  void _reload() {
    final journey = _load()..ignore();
    setState(() {
      _journey = journey;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = context.select<SessionState, String>(
      (s) => s.selectedTraveller?.name ?? '',
    );
    final back = SarthiButton(
      key: const Key('journey-back'),
      label: l10n.backAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: () => context.canPop()
          ? context.pop()
          : context.go(AppRoutePaths.home(UserRole.caretaker)),
    );
    final call = SarthiButton(
      key: const Key('journey-call'),
      label: l10n.callTravellerAction(name),
      icon: Icons.phone_outlined,
      onPressed: () => context.push(AppRoutePaths.caretakerCall),
    );
    final checkAgain = SarthiButton(
      key: const Key('journey-check-again'),
      label: l10n.checkAgainAction,
      icon: Icons.refresh,
      variant: SarthiButtonVariant.secondary,
      onPressed: _reload,
    );

    return FutureBuilder<JourneySnapshot?>(
      future: _journey,
      builder: (context, snapshot) {
        final Widget content;
        var actions = <Widget>[call, back];
        if (snapshot.connectionState != ConnectionState.done) {
          content = Semantics(
            liveRegion: true,
            child: Text(l10n.loadingMessage, style: AppTypography.body),
          );
        } else if (snapshot.error is JourneyAccessDeniedException) {
          content = InlineNotice(
            key: const Key('journey-denied'),
            message: l10n.notLinkedCannotShow(name),
          );
          actions = [
            SarthiButton(
              key: const Key('journey-dashboard'),
              label: l10n.backToDashboardAction,
              icon: Icons.home_outlined,
              onPressed: () => backToDashboardAfterLinkLost(context),
            ),
          ];
        } else if (snapshot.hasError) {
          content = InlineNotice(
            key: const Key('journey-load-failed'),
            message: l10n.loadFailed,
          );
          actions = [
            SarthiButton(
              key: const Key('journey-retry'),
              label: l10n.tryAgainAction,
              icon: Icons.replay,
              onPressed: _reload,
            ),
            back,
          ];
        } else if (snapshot.data case final journey?) {
          content = _Progress(journey: journey, name: name);
          actions = [call, checkAgain, back];
        } else {
          content = Text(
            l10n.notOnJourney(name),
            key: const Key('journey-none'),
            style: AppTypography.body,
          );
          actions = [checkAgain, back];
        }
        return SarthiScreenLayout(
          title: l10n.journeyProgressTitle,
          content: content,
          actions: actions,
        );
      },
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.journey, required this.name});

  final JourneySnapshot journey;
  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // After arrival every step is complete.
    final current = journey.status == JourneyStatus.arrived
        ? journey.steps.length
        : journey.currentStep;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          journeyHeadline(l10n, journey, name),
          key: const Key('journey-headline'),
          style: AppTypography.personName,
        ),
        const SizedBox(height: AppSpacing.small),
        Text(
          journeyRoute(l10n, journey.fromName, journey.toName),
          key: const Key('journey-route'),
          style: AppTypography.body,
        ),
        const SizedBox(height: AppSpacing.small),
        JourneyUpdateLine(journey: journey),
        const SizedBox(height: AppSpacing.small),
        Text(
          l10n.journeyConfirmedNote(name),
          key: const Key('journey-confirmed-note'),
          style: AppTypography.fieldValue,
        ),
        const SizedBox(height: AppSpacing.section),
        for (var i = 0; i < journey.steps.length; i++)
          _StepRow(
            key: ValueKey('journey-step-$i'),
            state: stepState(i, current),
            text: journey.steps[i],
          ),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({super.key, required this.state, required this.text});

  final JourneyStepState state;
  final String text;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (icon, label) = switch (state) {
      JourneyStepState.done => (Icons.check_circle_outline, l10n.stepDone),
      JourneyStepState.now => (Icons.arrow_circle_right, l10n.stepNow),
      JourneyStepState.next => (Icons.radio_button_unchecked, l10n.stepNext),
      JourneyStepState.later => (Icons.more_horiz, l10n.stepLater),
    };
    final isNow = state == JourneyStepState.now;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.medium),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.brand, size: 28),
            const SizedBox(width: AppSpacing.small),
            Expanded(
              child: Text(
                l10n.stepLine(label, text),
                // The current step is bold as well as labelled "Now".
                style: isNow ? AppTypography.personName : AppTypography.body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
