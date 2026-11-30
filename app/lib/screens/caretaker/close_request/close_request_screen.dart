import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/place_flow_data.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/place_request_service.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// "Close this request?" — explicit confirmation, safe choice first. It
/// says plainly that no message is sent to the traveller. Only a confirmed
/// close opens "Request closed".
class CloseRequestScreen extends StatefulWidget {
  const CloseRequestScreen({super.key, required this.target});

  final RequestToClose target;

  @override
  State<CloseRequestScreen> createState() => _CloseRequestScreenState();
}

class _CloseRequestScreenState extends State<CloseRequestScreen> {
  var _closing = false;
  String? _notice;

  Future<void> _close() async {
    if (_closing) return;
    final l10n = AppLocalizations.of(context);
    final account = context.read<SessionState>().account;
    if (account == null) return;
    setState(() {
      _closing = true;
      _notice = null;
    });
    final result = await context.read<PlaceRequestService>().resolveRequest(
      caretakerId: account.id,
      requestId: widget.target.requestId,
      outcome: PlaceRequestOutcome.closed,
    );
    if (!mounted) return;
    if (result is PlaceRequestResolved) {
      context.go(
        AppRoutePaths.caretakerRequestClosed,
        extra: RequestClosedOutcome(widget.target.travellerName),
      );
      return;
    }
    setState(() {
      _closing = false;
      _notice = switch (result) {
        PlaceRequestNotOpen() => l10n.requestNotOpen,
        PlaceRequestDenied() => l10n.requestDenied,
        _ => l10n.changeFailed,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StatusMessageLayout(
      title: l10n.closeRequestTitle,
      message: l10n.closeRequestMessage(widget.target.travellerName),
      footer: _notice == null
          ? null
          : InlineNotice(
              key: const Key('close-request-notice'),
              message: _notice!,
            ),
      actions: [
        SarthiButton(
          key: const Key('keep-request'),
          label: l10n.keepRequestAction,
          icon: Icons.undo,
          onPressed: _closing ? null : () => context.pop(),
        ),
        SarthiButton(
          key: const Key('confirm-close-request'),
          label: l10n.closeRequestAction,
          icon: Icons.close,
          variant: SarthiButtonVariant.secondary,
          onPressed: _closing ? null : _close,
        ),
      ],
    );
  }
}
