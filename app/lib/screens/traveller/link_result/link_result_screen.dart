import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/account_link_service.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_radii.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/link_labels.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';
import '../../../widgets/status_message_layout.dart';

/// L07 "Accounts linked" (Figma `76:2720`) after the service approved the
/// link, or "Request declined" after it declined it. Back and the button
/// both return to the profile. Figma's demo "Traveller profile / Caretaker
/// profile" switch is one Back to profile.
class LinkResultScreen extends StatelessWidget {
  const LinkResultScreen.linked({super.key, required LinkApproved this.result});

  const LinkResultScreen.declined({
    super.key,
    required LinkDeclined this.result,
  });

  final LinkDecisionResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void profile() => context.go(AppRoutePaths.travellerProfile);
    final back = SarthiButton(
      key: const Key('link-result-profile'),
      label: l10n.backToProfileAction,
      icon: Icons.person_outline,
      onPressed: profile,
    );

    final Widget page = switch (result) {
      LinkApproved(:final link) => SarthiScreenLayout(
        title: l10n.linkedTitle,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.linkedMessage(linkCaretakerName(l10n, link)),
              style: AppTypography.body,
            ),
            const SizedBox(height: AppSpacing.medium),
            MergeSemantics(
              child: Container(
                key: const Key('linked-pair'),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.listenBackground,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.linkedPair(
                        linkTravellerName(l10n, link),
                        linkCaretakerName(l10n, link),
                      ),
                      style: AppTypography.accountName,
                    ),
                    const SizedBox(height: AppSpacing.small),
                    Text(
                      l10n.linkedApprovedBy,
                      style: AppTypography.fieldValue,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        actions: [back],
      ),
      LinkDeclined(:final link) => StatusMessageLayout(
        title: l10n.requestDeclinedTitle,
        artwork: AppArtwork.traveller,
        message: l10n.requestDeclinedMessage(linkCaretakerName(l10n, link)),
        actions: [back],
      ),
      _ => const SizedBox.shrink(),
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) profile();
      },
      child: page,
    );
  }
}
