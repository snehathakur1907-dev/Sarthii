import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routes/app_route_names.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/status_message_layout.dart';

/// Shown for an unknown link. Home goes to the entry point, which leads to
/// Welcome or, when signed in, to the person's home.
class PageNotFoundScreen extends StatelessWidget {
  const PageNotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StatusMessageLayout(
      title: l10n.pageUnavailable,
      artwork: AppArtwork.help,
      message: l10n.pageUnavailableMessage,
      actions: [
        SarthiButton(
          key: const Key('page-not-found-home'),
          label: l10n.homeAction,
          icon: Icons.home_outlined,
          onPressed: () => context.go(AppRoutePaths.root),
        ),
      ],
    );
  }
}
