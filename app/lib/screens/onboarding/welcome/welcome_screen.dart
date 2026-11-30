import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_assets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routes/app_route_names.dart';
import '../../../theme/app_spacing.dart';
import '../../../widgets/sarthi_button.dart';

/// S01 — launch screen (Figma `1:160`): the Sarthi logo centred on the peach
/// background. Figma makes the whole frame the tap target; the app adds a
/// visible Start button instead so the action is discoverable and announced
/// (AGENTS.md §7). Nothing advances automatically.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenHorizontal,
                  vertical: AppSpacing.large,
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: Image.asset(
                          AppAssets.logo,
                          width: AppSpacing.welcomeLogo,
                          height: AppSpacing.welcomeLogo,
                          semanticLabel: l10n.logoSemantics,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.large),
                    SarthiButton(
                      key: const Key('welcome-start'),
                      label: l10n.welcomeStartAction,
                      icon: Icons.arrow_forward,
                      onPressed: () => context.push(AppRoutePaths.roleChoice),
                    ),
                    // Debug builds only (FD19): the component gallery.
                    if (kDebugMode)
                      TextButton.icon(
                        key: const Key('open-component-gallery'),
                        onPressed: () =>
                            context.push(AppRoutePaths.componentGallery),
                        icon: const Icon(Icons.widgets_outlined),
                        label: Text(l10n.galleryOpenAction),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
