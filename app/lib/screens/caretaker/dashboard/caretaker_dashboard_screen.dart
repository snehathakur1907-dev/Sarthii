import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/caretaker_alert.dart';
import '../../../models/journey_snapshot.dart';
import '../../../models/linked_traveller.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/alert_service.dart';
import '../../../services/alert_updates.dart';
import '../../../services/journey_monitor_service.dart';
import '../../../services/linked_traveller_service.dart';
import '../../../services/traveller_selection.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/journey_labels.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/journey_update_line.dart';
import '../../../widgets/linked_person_row.dart';
import '../../../widgets/profile_button.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// C06 caretaker dashboard (Figma `1:2140`) for the signed-in caretaker.
///
/// With one linked traveller it shows "`name`'s journey"; with several it
/// first asks which traveller to support; with none it says so. The status
/// card shows the latest journey snapshot (or that there is no journey),
/// marks an old snapshot as possibly out of date, and says when a new alert
/// exists. View progress opens C08, Alerts the alert list, Saved places
/// C12 and More C07. The header's profile
/// button (Figma `76:2733`) opens L02.
class CaretakerDashboardScreen extends StatefulWidget {
  const CaretakerDashboardScreen({super.key});

  @override
  State<CaretakerDashboardScreen> createState() =>
      _CaretakerDashboardScreenState();
}

class _CaretakerDashboardScreenState extends State<CaretakerDashboardScreen> {
  Future<List<LinkedTraveller>>? _travellers;
  int? _linkCheck;

  Future<List<LinkedTraveller>> _load() => loadLinkedTravellers(
    context.read<SessionState>(),
    context.read<LinkedTravellerService>(),
  );

  /// Bumped when C06 is shown again, so the status card reloads too.
  int _resumed = 0;

  /// After any screen opened from C06, check links and status again (FD37),
  /// so a link removed meanwhile is never shown from old data.
  Future<void> _open(String location) async {
    await context.push(location);
    if (!mounted) return;
    final travellers = _load()..ignore();
    setState(() {
      _travellers = travellers;
      _resumed++;
    });
  }

  void _retry() {
    final travellers = _load()..ignore();
    // Block body: an arrow would return the Future to setState.
    setState(() {
      _travellers = travellers;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final chosen = context.select<SessionState, LinkedTraveller?>(
      (session) => session.selectedTraveller,
    );
    // Load on first build, and again whenever a screen reported a lost
    // link (FD35), so a removed traveller is never shown from old data.
    final linkCheck = context.select<SessionState, int>((s) => s.linkCheck);
    if (linkCheck != _linkCheck) {
      _linkCheck = linkCheck;
      _travellers = _load();
    }

    return FutureBuilder<List<LinkedTraveller>>(
      future: _travellers,
      builder: (context, snapshot) {
        final loaded =
            snapshot.connectionState == ConnectionState.done &&
            !snapshot.hasError;
        final travellers = loaded
            ? snapshot.data ?? const <LinkedTraveller>[]
            : const <LinkedTraveller>[];
        final current = loaded ? chosen : null;

        final String title;
        final Widget content;
        final List<Widget> actions;
        if (snapshot.connectionState != ConnectionState.done) {
          title = l10n.caretakerHomeTitle;
          content = Semantics(
            liveRegion: true,
            child: Text(l10n.loadingMessage, style: AppTypography.body),
          );
          actions = const [];
        } else if (snapshot.hasError) {
          title = l10n.caretakerHomeTitle;
          content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InlineNotice(
                key: const Key('travellers-load-failed'),
                message: l10n.loadFailed,
              ),
            ],
          );
          actions = [
            SarthiButton(
              key: const Key('travellers-retry'),
              label: l10n.tryAgainAction,
              icon: Icons.replay,
              onPressed: _retry,
            ),
          ];
        } else if (travellers.isEmpty) {
          title = l10n.caretakerHomeTitle;
          content = Text(
            l10n.noLinkedTravellers,
            key: const Key('no-linked-travellers'),
            style: AppTypography.body,
          );
          actions = [_linkTraveller(l10n, SarthiButtonVariant.primary)];
        } else if (current == null) {
          title = l10n.chooseTravellerTitle;
          content = _TravellerChoices(travellers: travellers);
          actions = [_linkTraveller(l10n, SarthiButtonVariant.secondary)];
        } else {
          title = l10n.travellerJourneyTitle(current.name);
          content = _JourneyStatus(
            key: ValueKey('${current.id}-$_resumed'),
            traveller: current,
          );
          actions = _journeyActions(l10n, canChange: travellers.length > 1);
        }

        return SarthiScreenLayout(
          title: title,
          headerTrailing: ProfileButton(
            key: const Key('open-profile'),
            label: l10n.profileTitle,
            onTap: () => _open(AppRoutePaths.caretakerProfile),
          ),
          headerTrailingWidth: ProfileButton.size,
          content: content,
          actions: actions,
        );
      },
    );
  }

  Widget _linkTraveller(AppLocalizations l10n, SarthiButtonVariant variant) =>
      SarthiButton(
        key: const Key('link-traveller'),
        label: l10n.linkTravellerAction,
        icon: Icons.person_add_alt,
        variant: variant,
        onPressed: () => _open(AppRoutePaths.caretakerLink),
      );

  List<Widget> _journeyActions(
    AppLocalizations l10n, {
    required bool canChange,
  }) => [
    SarthiButton(
      key: const Key('view-progress'),
      label: l10n.viewProgressAction,
      icon: Icons.route_outlined,
      onPressed: () => _open(AppRoutePaths.caretakerJourney),
    ),
    // Figma's "Alerts · 1 new": a new alert is announced in the status
    // card instead, in words, only when the alert service reports one.
    SarthiButton(
      key: const Key('alerts'),
      label: l10n.alertsAction,
      icon: Icons.notifications_none,
      variant: SarthiButtonVariant.secondary,
      onPressed: () => _open(AppRoutePaths.caretakerAlerts),
    ),
    SarthiButton(
      key: const Key('saved-places'),
      label: l10n.savedPlacesAction,
      icon: Icons.place_outlined,
      variant: SarthiButtonVariant.secondary,
      onPressed: () => _open(AppRoutePaths.caretakerPlaces),
    ),
    SarthiButton(
      key: const Key('more'),
      label: l10n.moreAction,
      icon: Icons.more_horiz,
      variant: SarthiButtonVariant.secondary,
      onPressed: () => _open(AppRoutePaths.caretakerTools),
    ),
    if (canChange)
      SarthiButton(
        key: const Key('change-traveller'),
        label: l10n.changeTravellerAction,
        icon: Icons.swap_horiz,
        variant: SarthiButtonVariant.secondary,
        onPressed: () => context.read<SessionState>().selectTraveller(null),
      ),
  ];
}

class _TravellerChoices extends StatelessWidget {
  const _TravellerChoices({required this.travellers});

  final List<LinkedTraveller> travellers;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.chooseTravellerMessage, style: AppTypography.body),
        for (final traveller in travellers) ...[
          const SizedBox(height: AppSpacing.medium),
          LinkedPersonRow(
            key: ValueKey('traveller-${traveller.id}'),
            name: traveller.name,
            status: l10n.linkedStatus,
            onTap: () =>
                context.read<SessionState>().selectTraveller(traveller),
          ),
        ],
      ],
    );
  }
}

/// The chosen traveller's journey status and whether a new alert exists,
/// read from the journey and alert services (each checks the link).
class _JourneyStatus extends StatefulWidget {
  const _JourneyStatus({super.key, required this.traveller});

  final LinkedTraveller traveller;

  @override
  State<_JourneyStatus> createState() => _JourneyStatusState();
}

class _JourneyStatusState extends State<_JourneyStatus> {
  Future<JourneySnapshot?>? _journey;
  Future<List<CaretakerAlert>>? _alerts;
  int? _alertRevision;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _journey ??= _loadJourney();
    final revision = context.watch<AlertUpdates>().revisionFor(
      widget.traveller.id,
    );
    if (_alertRevision != revision) {
      _alertRevision = revision;
      _alerts = _loadAlerts();
    }
  }

  Future<JourneySnapshot?> _loadJourney() {
    final caretakerId = context.read<SessionState>().account?.id ?? '';
    return context.read<JourneyMonitorService>().currentJourney(
      caretakerId: caretakerId,
      travellerId: widget.traveller.id,
    );
  }

  Future<List<CaretakerAlert>> _loadAlerts() {
    final caretakerId = context.read<SessionState>().account?.id ?? '';
    return context.read<AlertService>().alerts(
      caretakerId: caretakerId,
      travellerId: widget.traveller.id,
    );
  }

  void _retryJourney() {
    final journey = _loadJourney()..ignore();
    setState(() {
      _journey = journey;
    });
  }

  void _retryAlerts() {
    final alerts = _loadAlerts()..ignore();
    setState(() {
      _alerts = alerts;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = widget.traveller.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Figma shows the bus; a traveller picture avoids implying how they
        // travel (FD33).
        const IllustrationPanel(
          artwork: AppArtwork.traveller,
          decorative: true,
        ),
        const SizedBox(height: AppSpacing.medium),
        FutureBuilder<JourneySnapshot?>(
          future: _journey,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return Semantics(
                liveRegion: true,
                child: Text(l10n.loadingMessage, style: AppTypography.body),
              );
            }
            final error = snapshot.error;
            if (error is JourneyAccessDeniedException ||
                error is AlertsAccessDeniedException) {
              return InlineNotice(
                key: const Key('journey-status-denied'),
                message: l10n.notLinkedCannotShow(name),
              );
            }
            if (snapshot.hasError) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InlineNotice(
                    key: const Key('journey-status-failed'),
                    message: l10n.loadFailed,
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  SarthiButton(
                    key: const Key('journey-status-retry'),
                    label: l10n.tryAgainAction,
                    icon: Icons.replay,
                    variant: SarthiButtonVariant.secondary,
                    onPressed: _retryJourney,
                  ),
                ],
              );
            }
            final journey = snapshot.data;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (journey == null)
                  Text(
                    l10n.notOnJourney(name),
                    key: const Key('not-on-journey'),
                    style: AppTypography.body,
                  )
                else ...[
                  Text(
                    journeyHeadline(l10n, journey, name),
                    key: const Key('journey-to'),
                    style: AppTypography.personName,
                  ),
                  if (!journey.status.isFinal &&
                      journey.currentStep < journey.steps.length) ...[
                    const SizedBox(height: AppSpacing.small),
                    Text(
                      l10n.currentStepLine(journey.steps[journey.currentStep]),
                      style: AppTypography.body,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.small),
                  JourneyUpdateLine(journey: journey),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.medium),
        FutureBuilder<List<CaretakerAlert>>(
          future: _alerts,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return Semantics(
                liveRegion: true,
                child: Text(
                  l10n.alertsLoading,
                  key: const Key('alerts-status-loading'),
                  style: AppTypography.fieldValue,
                ),
              );
            }
            if (snapshot.error is AlertsAccessDeniedException) {
              return InlineNotice(
                key: const Key('alerts-status-denied'),
                message: l10n.notLinkedCannotShow(name),
              );
            }
            if (snapshot.hasError) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InlineNotice(
                    key: const Key('alerts-status-failed'),
                    message: l10n.alertsUnavailableJourneyStillShown,
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  SarthiButton(
                    key: const Key('alerts-status-retry'),
                    label: l10n.tryAgainAction,
                    icon: Icons.replay,
                    variant: SarthiButtonVariant.secondary,
                    onPressed: _retryAlerts,
                  ),
                ],
              );
            }
            final newAlert = (snapshot.data ?? const <CaretakerAlert>[]).any(
              (alert) => alert.isOpen,
            );
            return newAlert
                ? InlineNotice(
                    key: const Key('new-alert'),
                    message: l10n.newAlertNotice,
                  )
                : const SizedBox.shrink();
          },
        ),
      ],
    );
  }
}
