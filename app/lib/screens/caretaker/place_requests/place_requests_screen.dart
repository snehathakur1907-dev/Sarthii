import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/incoming_requests.dart';
import '../../../services/linked_traveller_service.dart';
import '../../../services/place_request_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/menu_row.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// "Place requests" (no Figma frame; menu-row list like C12): open
/// requests from every traveller linked to the signed-in caretaker. Only
/// real requests sent from N02 appear; none are invented.
class PlaceRequestsScreen extends StatefulWidget {
  const PlaceRequestsScreen({super.key});

  @override
  State<PlaceRequestsScreen> createState() => _PlaceRequestsScreenState();
}

class _PlaceRequestsScreenState extends State<PlaceRequestsScreen> {
  Future<List<NamedPlaceRequest>>? _requests;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _requests ??= _load();
  }

  Future<List<NamedPlaceRequest>> _load() {
    final account = context.read<SessionState>().account;
    if (account == null) return Future.value(const []);
    return loadIncomingRequests(
      caretakerId: account.id,
      links: context.read<LinkedTravellerService>(),
      requests: context.read<PlaceRequestService>(),
    );
  }

  void _retry() {
    final requests = _load()..ignore();
    setState(() {
      _requests = requests;
    });
  }

  Future<void> _open(String requestId) async {
    await context.push(AppRoutePaths.caretakerRequest(requestId));
    if (mounted) _retry();
  }

  void _back() => context.canPop()
      ? context.pop()
      : context.go(AppRoutePaths.home(UserRole.caretaker));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final back = SarthiButton(
      key: const Key('requests-back'),
      label: l10n.backAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: _back,
    );

    return FutureBuilder<List<NamedPlaceRequest>>(
      future: _requests,
      builder: (context, snapshot) {
        final Widget content;
        var actions = <Widget>[back];
        if (snapshot.connectionState != ConnectionState.done) {
          content = Semantics(
            liveRegion: true,
            child: Text(l10n.loadingMessage, style: AppTypography.body),
          );
        } else if (snapshot.hasError) {
          content = InlineNotice(
            key: const Key('requests-load-failed'),
            message: l10n.loadFailed,
          );
          actions = [
            SarthiButton(
              key: const Key('requests-retry'),
              label: l10n.tryAgainAction,
              icon: Icons.replay,
              onPressed: _retry,
            ),
            back,
          ];
        } else {
          final requests = snapshot.data ?? const <NamedPlaceRequest>[];
          content = requests.isEmpty
              ? Text(
                  l10n.noPlaceRequests,
                  key: const Key('no-requests'),
                  style: AppTypography.body,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (:request, :traveller) in requests) ...[
                      MenuRow(
                        key: ValueKey('request-${request.id}'),
                        icon: Icons.add_location_alt_outlined,
                        label: traveller.name,
                        detail: l10n.placeRequestRowDetail,
                        onTap: () => _open(request.id),
                      ),
                      const SizedBox(height: AppSpacing.medium),
                    ],
                  ],
                );
        }
        return SarthiScreenLayout(
          title: l10n.placeRequestsAction,
          content: content,
          actions: actions,
        );
      },
    );
  }
}
