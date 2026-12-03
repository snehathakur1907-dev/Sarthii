import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/caretaker_alert.dart';
import '../../../models/place_flow_data.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/alert_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/caretaker_navigation.dart';
import '../../../utils/alert_labels.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// C09 alert details (Figma `1:2255`, "Anish needs help"): the traveller's
/// own words and last step when the alert has them, when it was sent and
/// whether it is New or Seen. Mark as seen (Figma "Acknowledge alert")
/// opens C10 only after the alert service confirms. Call is not ready
/// until 3H.
class AlertDetailScreen extends StatefulWidget {
  const AlertDetailScreen({super.key, required this.alertId});

  final String alertId;

  @override
  State<AlertDetailScreen> createState() => _AlertDetailScreenState();
}

class _AlertDetailScreenState extends State<AlertDetailScreen> {
  Future<CaretakerAlert?>? _alert;
  var _marking = false;
  String? _notice;

  // The router reuses this screen when only the id in the link changes.
  @override
  void didUpdateWidget(covariant AlertDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.alertId != widget.alertId) _alert = _load()..ignore();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _alert ??= _load();
  }

  Future<CaretakerAlert?> _load() async {
    final scope = context.read<SessionState>().caretakerScope;
    if (scope == null) return null;
    final alerts = await context.read<AlertService>().alerts(
      caretakerId: scope.caretakerId,
      travellerId: scope.traveller.id,
    );
    for (final alert in alerts) {
      if (alert.id == widget.alertId) return alert;
    }
    return null;
  }

  void _reload() {
    final alert = _load()..ignore();
    setState(() {
      _alert = alert;
    });
  }

  Future<void> _markSeen() async {
    if (_marking) return;
    final l10n = AppLocalizations.of(context);
    final scope = context.read<SessionState>().caretakerScope;
    if (scope == null) return;
    setState(() {
      _marking = true;
      _notice = null;
    });
    final result = await context.read<AlertService>().acknowledge(
      caretakerId: scope.caretakerId,
      alertId: widget.alertId,
    );
    if (!mounted) return;
    if (result is AlertAcknowledged) {
      context.go(
        AppRoutePaths.caretakerAlertSeen,
        extra: AlertSeenOutcome(scope.traveller.name, widget.alertId),
      );
      return;
    }
    final notice = switch (result) {
      AlertAlreadyAcknowledged() => l10n.alertAlreadySeen,
      AlertNotFound() => l10n.alertNotAvailable,
      AlertAckDenied() => l10n.placeChangeDenied(scope.traveller.name),
      _ => l10n.changeFailed,
    };
    // Show the alert as the service now has it.
    final reloaded = result is AlertAlreadyAcknowledged
        ? (_load()..ignore())
        : null;
    setState(() {
      _marking = false;
      _notice = notice;
      if (reloaded != null) _alert = reloaded;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final name = context.select<SessionState, String>(
      (s) => s.selectedTraveller?.name ?? '',
    );
    final back = SarthiButton(
      key: const Key('alert-back'),
      label: l10n.backAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: () => context.canPop()
          ? context.pop()
          : context.go(AppRoutePaths.caretakerAlerts),
    );

    return FutureBuilder<CaretakerAlert?>(
      future: _alert,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SarthiScreenLayout(
            title: l10n.alertsAction,
            content: Semantics(
              liveRegion: true,
              child: Text(l10n.loadingMessage, style: AppTypography.body),
            ),
            actions: [back],
          );
        }
        if (snapshot.error is AlertsAccessDeniedException) {
          return SarthiScreenLayout(
            title: l10n.alertsAction,
            content: InlineNotice(
              key: const Key('alert-denied'),
              message: l10n.notLinkedCannotShow(name),
            ),
            actions: [
              SarthiButton(
                key: const Key('alert-dashboard'),
                label: l10n.backToDashboardAction,
                icon: Icons.home_outlined,
                onPressed: () => backToDashboardAfterLinkLost(context),
              ),
            ],
          );
        }
        if (snapshot.hasError) {
          return SarthiScreenLayout(
            title: l10n.alertsAction,
            content: InlineNotice(
              key: const Key('alert-load-failed'),
              message: l10n.loadFailed,
            ),
            actions: [
              SarthiButton(
                key: const Key('alert-retry'),
                label: l10n.tryAgainAction,
                icon: Icons.replay,
                onPressed: _reload,
              ),
              back,
            ],
          );
        }
        final alert = snapshot.data;
        if (alert == null) {
          return SarthiScreenLayout(
            title: l10n.alertsAction,
            content: Text(
              l10n.alertNotAvailable,
              key: const Key('alert-missing'),
              style: AppTypography.body,
            ),
            actions: [back],
          );
        }

        final now = DateTime.now();
        return SarthiScreenLayout(
          title: alertTitle(l10n, alert.kind, name),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const IllustrationPanel(
                artwork: AppArtwork.help,
                decorative: true,
              ),
              const SizedBox(height: AppSpacing.section),
              if (alert.note case final note?) ...[
                Text(
                  l10n.alertNote(note),
                  key: const Key('alert-note'),
                  style: AppTypography.personName,
                ),
                const SizedBox(height: AppSpacing.small),
              ],
              if (alert.lastStep case final step?) ...[
                Text(l10n.alertLastStep(step), style: AppTypography.body),
                const SizedBox(height: AppSpacing.small),
              ],
              Text(
                l10n.alertSent(alertWhen(l10n, locale, alert, now)),
                style: AppTypography.body,
              ),
              const SizedBox(height: AppSpacing.small),
              Text(
                alertStatus(l10n, alert),
                key: const Key('alert-status'),
                style: AppTypography.personName,
              ),
              if (_notice case final notice?) ...[
                const SizedBox(height: AppSpacing.medium),
                InlineNotice(key: const Key('alert-notice'), message: notice),
              ],
            ],
          ),
          actions: [
            SarthiButton(
              key: const Key('alert-call'),
              label: l10n.callTravellerAction(name),
              icon: Icons.phone_outlined,
              onPressed: () => context.push(
                AppRoutePaths.caretakerCallForAlert(widget.alertId),
              ),
            ),
            if (alert.isOpen)
              SarthiButton(
                key: const Key('alert-mark-seen'),
                label: l10n.markSeenAction,
                icon: Icons.done,
                variant: SarthiButtonVariant.secondary,
                onPressed: _marking ? null : _markSeen,
              ),
            back,
          ],
        );
      },
    );
  }
}
