import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../constants/app_assets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../providers/app_state.dart';
import '../../routes/app_route_names.dart';
import '../../theme/app_spacing.dart';

/// Temporary verification view until the designed, localized screens are built.
class FoundationScreen extends StatelessWidget {
  const FoundationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final appState = context.watch<AppState>();
    final isEnglish = appState.languageCode == 'en';
    final selectedName = isEnglish ? l10n.englishOption : l10n.nepaliOption;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenHorizontal,
              vertical: AppSpacing.large,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  AppAssets.logo,
                  width: 160,
                  height: 160,
                  semanticLabel: l10n.logoSemantics,
                ),
                const SizedBox(height: AppSpacing.large),
                Text(
                  l10n.sarthiBrand,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.medium),
                Text(
                  l10n.travelGuideTagline,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: AppSpacing.medium),
                Text(
                  l10n.applicationFoundation,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: AppSpacing.large),
                Text(
                  l10n.languageLabel,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: AppSpacing.small),
                Text(
                  l10n.selectedLanguage(selectedName),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.medium),
                _languageButton(
                  key: const Key('language-en'),
                  label: l10n.englishOption,
                  selected: isEnglish,
                  onPressed: () async {
                    await appState.setLanguagePreference('en');
                  },
                ),
                const SizedBox(height: AppSpacing.medium),
                _languageButton(
                  key: const Key('language-ne'),
                  label: l10n.nepaliOption,
                  selected: !isEnglish,
                  onPressed: () async {
                    await appState.setLanguagePreference('ne');
                  },
                ),
                if (appState.languageSaveFailed) ...[
                  const SizedBox(height: AppSpacing.medium),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.languageSaveFailed,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.large),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () =>
                        context.push(AppRoutePaths.navigationCheck),
                    icon: Icon(
                      Icons.arrow_forward,
                      semanticLabel: l10n.nextAction,
                    ),
                    label: Text(l10n.nextAction),
                  ),
                ),
                const SizedBox(height: AppSpacing.medium),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        context.pushNamed(AppRouteNames.navigationCheck),
                    icon: Icon(
                      Icons.route_outlined,
                      semanticLabel: l10n.routeIconLabel,
                    ),
                    label: Text(l10n.namedRouteAction),
                  ),
                ),
                // Temporary debug entries until 3C.3 makes Welcome the start.
                if (kDebugMode) ...[
                  const SizedBox(height: AppSpacing.medium),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('open-welcome'),
                      onPressed: () => context.push(AppRoutePaths.welcome),
                      icon: const Icon(Icons.waving_hand_outlined),
                      label: Text(l10n.openWelcomeAction),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('foundation-open-gallery'),
                      onPressed: () =>
                          context.push(AppRoutePaths.componentGallery),
                      icon: const Icon(Icons.widgets_outlined),
                      label: Text(l10n.galleryOpenAction),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _languageButton({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onPressed,
  }) {
    final icon = selected ? Icons.check_circle_outline : Icons.language;
    return SizedBox(
      width: double.infinity,
      child: MergeSemantics(
        child: Semantics(
          selected: selected,
          child: selected
              ? FilledButton.icon(
                  key: key,
                  onPressed: onPressed,
                  icon: Icon(icon),
                  label: Text(label),
                )
              : OutlinedButton.icon(
                  key: key,
                  onPressed: onPressed,
                  icon: Icon(icon),
                  label: Text(label),
                ),
        ),
      ),
    );
  }
}
