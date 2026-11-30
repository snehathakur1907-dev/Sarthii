import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/place_request_service.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';
import '../../../widgets/status_message_layout.dart';

/// N02 "Ask (caretaker) for a place" (Figma `1:725`). The caretaker's name
/// comes from the service (FD31). Without a linked caretaker it says so
/// instead of offering a request; a request already waiting is shown as
/// pending; N03 opens only after the service confirms the request.
class PlaceRequestScreen extends StatefulWidget {
  const PlaceRequestScreen({super.key});

  @override
  State<PlaceRequestScreen> createState() => _PlaceRequestScreenState();
}

class _PlaceRequestScreenState extends State<PlaceRequestScreen> {
  Future<PlaceRequestStatus>? _status;
  bool _sending = false;
  bool _unavailable = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _status ??= _load();
  }

  String get _travellerId => context.read<SessionState>().account?.id ?? '';

  Future<PlaceRequestStatus> _load() =>
      context.read<PlaceRequestService>().status(_travellerId);

  void _reload() {
    final status = _load();
    setState(() {
      _status = status;
    });
  }

  Future<void> _send(String? targetLinkId) async {
    if (_sending) return;
    setState(() {
      _sending = true;
      _unavailable = false;
    });
    final result = await context.read<PlaceRequestService>().sendRequest(
      _travellerId,
      targetLinkId: targetLinkId,
      requestText: AppLocalizations.of(context).placeRequestBackendText,
    );
    if (!mounted) return;
    switch (result) {
      case PlaceRequestSent():
        // Replaces N02 so Back cannot send the request again.
        context.pushReplacement(
          AppRoutePaths.travellerPlaceRequestSent,
          extra: result,
        );
      case PlaceRequestAlreadyPending() || PlaceRequestNoCaretaker():
        _sending = false;
        _reload();
      case PlaceRequestUnavailable():
        setState(() {
          _sending = false;
          _unavailable = true;
        });
    }
  }

  Future<void> _cancelPending(String requestId) async {
    if (_sending) return;
    setState(() => _sending = true);
    await context.read<PlaceRequestService>().cancelRequest(
      travellerId: _travellerId,
      requestId: requestId,
    );
    if (!mounted) return;
    _sending = false;
    _reload();
  }

  void _leave() => context.canPop()
      ? context.pop()
      : context.go(AppRoutePaths.home(UserRole.traveller));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final back = SarthiButton(
      key: const Key('place-request-back'),
      label: l10n.backAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: _leave,
    );

    return FutureBuilder<PlaceRequestStatus>(
      future: _status,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return SarthiScreenLayout(
            title: l10n.newPlaceTitle,
            content: Semantics(
              liveRegion: true,
              child: Text(l10n.loadingMessage, style: AppTypography.body),
            ),
            actions: [back],
          );
        }
        if (snapshot.hasError) {
          return StatusMessageLayout(
            title: l10n.newPlaceTitle,
            message: l10n.loadFailed,
            actions: [
              SarthiButton(
                key: const Key('place-request-retry'),
                label: l10n.tryAgainAction,
                icon: Icons.replay,
                onPressed: _reload,
              ),
              back,
            ],
          );
        }
        return switch (snapshot.data!) {
          NoCaretakerLinked() => StatusMessageLayout(
            title: l10n.noCaretakerTitle,
            artwork: AppArtwork.caretaker,
            message: l10n.noCaretakerMessage,
            actions: [back],
          ),
          RequestPending(:final caretakerName, :final requestId) =>
            StatusMessageLayout(
              title: l10n.placeRequestPendingTitle,
              artwork: AppArtwork.caretaker,
              message: l10n.placeRequestPendingMessage(caretakerName),
              actions: [
                if (requestId != null)
                  SarthiButton(
                    key: const Key('place-request-cancel-pending'),
                    label: l10n.cancelAction,
                    icon: Icons.close,
                    variant: SarthiButtonVariant.secondary,
                    onPressed: _sending
                        ? null
                        : () => _cancelPending(requestId),
                  ),
                back,
              ],
            ),
          ReadyToRequest(:final caretakerName, :final linkId) =>
            StatusMessageLayout(
              title: l10n.placeRequestTitle(caretakerName),
              artwork: AppArtwork.caretaker,
              message: l10n.placeRequestMessage(caretakerName),
              footer: _unavailable
                  ? InlineNotice(
                      key: const Key('place-request-unavailable'),
                      message: l10n.placeRequestUnavailable,
                    )
                  : null,
              actions: [
                SarthiButton(
                  key: const Key('place-request-send'),
                  label: l10n.sendRequestAction,
                  icon: Icons.send,
                  onPressed: _sending ? null : () => _send(linkId),
                ),
                SarthiButton(
                  key: const Key('place-request-cancel'),
                  label: l10n.cancelAction,
                  icon: Icons.close,
                  variant: SarthiButtonVariant.secondary,
                  onPressed: _leave,
                ),
              ],
            ),
          ChooseRequestCaretaker(:final targets) => SarthiScreenLayout(
            title: l10n.linkedCaretakersTitle,
            content: Text(
              l10n.chooseRequestCaretakerMessage,
              style: AppTypography.body,
            ),
            actions: [
              for (final target in targets)
                SarthiButton(
                  key: ValueKey('request-caretaker-${target.caretakerId}'),
                  label: target.caretakerName,
                  icon: Icons.person_outline,
                  onPressed: _sending ? null : () => _send(target.linkId),
                ),
              back,
            ],
          ),
        };
      },
    );
  }
}
