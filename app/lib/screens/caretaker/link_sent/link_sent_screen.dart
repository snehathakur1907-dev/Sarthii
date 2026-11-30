import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/account_link_service.dart';
import '../../../utils/link_labels.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// L05 "Request sent" (Figma `76:2700`), only after the service created
/// the request. It says the code gives no access until the traveller
/// approves. Figma's "See traveller approval demo" is not used: the
/// traveller answers from their own account (FD36).
class LinkSentScreen extends StatelessWidget {
  const LinkSentScreen({super.key, required this.result});

  final LinkRequestSent result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Always the profile, where the request is now listed as waiting.
    void back() => context.go(AppRoutePaths.caretakerProfile);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: StatusMessageLayout(
        title: l10n.linkRequestSentTitle,
        artwork: AppArtwork.traveller,
        message: l10n.linkRequestSentMessage(
          linkTravellerName(l10n, result.link),
        ),
        actions: [
          SarthiButton(
            key: const Key('link-sent-back'),
            label: l10n.backToProfileAction,
            icon: Icons.person_outline,
            onPressed: back,
          ),
        ],
      ),
    );
  }
}
