import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/place_flow_data.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/incoming_requests.dart';
import '../../../services/linked_traveller_service.dart';
import '../../../services/place_request_service.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';
import '../../../widgets/status_message_layout.dart';

/// One open place request (no Figma frame; status layout). Add a place
/// chooses that traveller and opens C13 for them; the request closes only
/// after the place is saved. Close request asks first.
class PlaceRequestDetailScreen extends StatefulWidget {
  const PlaceRequestDetailScreen({super.key, required this.requestId});

  final String requestId;

  @override
  State<PlaceRequestDetailScreen> createState() =>
      _PlaceRequestDetailScreenState();
}

class _PlaceRequestDetailScreenState extends State<PlaceRequestDetailScreen> {
  Future<NamedPlaceRequest?>? _request;

  // The router reuses this screen when only the id in the link changes.
  @override
  void didUpdateWidget(covariant PlaceRequestDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.requestId != widget.requestId) _request = _load()..ignore();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _request ??= _load();
  }

  Future<NamedPlaceRequest?> _load() async {
    final account = context.read<SessionState>().account;
    if (account == null) return null;
    final open = await loadIncomingRequests(
      caretakerId: account.id,
      links: context.read<LinkedTravellerService>(),
      requests: context.read<PlaceRequestService>(),
    );
    for (final item in open) {
      if (item.request.id == widget.requestId) return item;
    }
    return null;
  }

  void _retry() {
    final request = _load()..ignore();
    setState(() {
      _request = request;
    });
  }

  void _back() => context.canPop()
      ? context.pop()
      : context.go(AppRoutePaths.caretakerRequests);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final back = SarthiButton(
      key: const Key('request-back'),
      label: l10n.backAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: _back,
    );

    return FutureBuilder<NamedPlaceRequest?>(
      future: _request,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SarthiScreenLayout(
            title: l10n.placeRequestsAction,
            content: Semantics(
              liveRegion: true,
              child: Text(l10n.loadingMessage, style: AppTypography.body),
            ),
            actions: [back],
          );
        }
        if (snapshot.hasError) {
          return StatusMessageLayout(
            title: l10n.placeRequestsAction,
            message: l10n.loadFailed,
            actions: [
              SarthiButton(
                key: const Key('request-retry'),
                label: l10n.tryAgainAction,
                icon: Icons.replay,
                onPressed: _retry,
              ),
              back,
            ],
          );
        }
        final item = snapshot.data;
        if (item == null) {
          return StatusMessageLayout(
            key: const Key('request-not-open'),
            title: l10n.placeRequestsAction,
            message: l10n.requestNotOpen,
            actions: [back],
          );
        }
        final (:request, :traveller) = item;
        return StatusMessageLayout(
          title: l10n.placeRequestFromTitle(traveller.name),
          artwork: AppArtwork.place,
          message: l10n.placeRequestFromMessage(traveller.name),
          actions: [
            SarthiButton(
              key: const Key('request-add-place'),
              label: l10n.addPlaceAction,
              icon: Icons.add_location_alt_outlined,
              onPressed: () {
                // The traveller comes from this caretaker's own linked list.
                context.read<SessionState>().selectTraveller(traveller);
                context.push(
                  AppRoutePaths.caretakerNewPlaceForRequest(request.id),
                );
              },
            ),
            SarthiButton(
              key: const Key('request-close'),
              label: l10n.closeRequestAction,
              icon: Icons.close,
              variant: SarthiButtonVariant.secondary,
              onPressed: () => context.push(
                AppRoutePaths.caretakerCloseRequest(request.id),
                extra: RequestToClose(
                  requestId: request.id,
                  travellerName: traveller.name,
                ),
              ),
            ),
            back,
          ],
        );
      },
    );
  }
}
