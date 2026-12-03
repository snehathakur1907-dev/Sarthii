import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/caretaker_alert.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/alert_service.dart';
import '../../../services/alert_updates.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/caretaker_navigation.dart';
import '../../../utils/alert_labels.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/menu_row.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// Alerts for the chosen traveller, newest first (no list frame in Figma;
/// C06 "Alerts" leads here, and each row opens C09). Each row says "New" or
/// "Seen" in words. Only alerts from the alert service appear.
class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  Future<List<CaretakerAlert>>? _alerts;
  int? _alertRevision;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final travellerId =
        context.read<SessionState>().selectedTraveller?.id ?? '';
    final revision = context.watch<AlertUpdates>().revisionFor(travellerId);
    if (_alertRevision != revision) {
      _alertRevision = revision;
      _alerts = _load();
    }
  }

  Future<List<CaretakerAlert>> _load() {
    final scope = context.read<SessionState>().caretakerScope;
    if (scope == null) return Future.value(const []);
    return context.read<AlertService>().alerts(
      caretakerId: scope.caretakerId,
      travellerId: scope.traveller.id,
    );
  }

  void _reload() {
    final alerts = _load()..ignore();
    setState(() {
      _alerts = alerts;
    });
  }

  Future<void> _open(String alertId) async {
    await context.push(AppRoutePaths.caretakerAlert(alertId));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final now = DateTime.now();
    final name = context.select<SessionState, String>(
      (s) => s.selectedTraveller?.name ?? '',
    );
    final back = SarthiButton(
      key: const Key('alerts-back'),
      label: l10n.backAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: () => context.canPop()
          ? context.pop()
          : context.go(AppRoutePaths.home(UserRole.caretaker)),
    );

    return FutureBuilder<List<CaretakerAlert>>(
      future: _alerts,
      builder: (context, snapshot) {
        final Widget content;
        var actions = <Widget>[back];
        if (snapshot.connectionState != ConnectionState.done) {
          content = Semantics(
            liveRegion: true,
            child: Text(l10n.loadingMessage, style: AppTypography.body),
          );
        } else if (snapshot.error is AlertsAccessDeniedException) {
          content = InlineNotice(
            key: const Key('alerts-denied'),
            message: l10n.notLinkedCannotShow(name),
          );
          actions = [
            SarthiButton(
              key: const Key('alerts-dashboard'),
              label: l10n.backToDashboardAction,
              icon: Icons.home_outlined,
              onPressed: () => backToDashboardAfterLinkLost(context),
            ),
          ];
        } else if (snapshot.hasError) {
          content = InlineNotice(
            key: const Key('alerts-load-failed'),
            message: l10n.loadFailed,
          );
          actions = [
            SarthiButton(
              key: const Key('alerts-retry'),
              label: l10n.tryAgainAction,
              icon: Icons.replay,
              onPressed: _reload,
            ),
            back,
          ];
        } else {
          final alerts = snapshot.data ?? const <CaretakerAlert>[];
          content = alerts.isEmpty
              ? Text(
                  l10n.noAlerts(name),
                  key: const Key('no-alerts'),
                  style: AppTypography.body,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final alert in alerts) ...[
                      MenuRow(
                        key: ValueKey('alert-${alert.id}'),
                        icon: alertIcon(alert.kind),
                        label: alertTitle(l10n, alert.kind, name),
                        detail: l10n.alertWhenStatus(
                          alertWhen(l10n, locale, alert, now),
                          alertStatus(l10n, alert),
                        ),
                        onTap: () => _open(alert.id),
                      ),
                      const SizedBox(height: AppSpacing.medium),
                    ],
                  ],
                );
        }
        return SarthiScreenLayout(
          title: l10n.alertsAction,
          content: content,
          actions: actions,
        );
      },
    );
  }
}
