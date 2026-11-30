import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/app_assets.dart';
import '../l10n/generated/app_localizations.dart';
import '../providers/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_radii.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/text_measure.dart';

/// Logo, "Sarthi" wordmark and the EN / नेपाली language pill (FD14).
///
/// When the pill cannot fit beside the wordmark it moves to its own
/// full-width line instead of shrinking or clipping (FD18). An optional
/// [trailing] control (the D01 profile button, FD32) sits after the pill
/// and moves with it.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.trailing, this.trailingWidth = 0});

  final Widget? trailing;

  /// Width [trailing] needs, used to decide whether everything fits on one
  /// line.
  final double trailingWidth;

  static const pillIcon = Icons.translate;
  static const _pillIconSize = 24.0;
  static const _pillPadding = 20.0;
  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final appState = context.watch<AppState>();

    final brand = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          AppAssets.logo,
          width: AppSpacing.logoTile,
          height: AppSpacing.logoTile,
          semanticLabel: l10n.logoSemantics,
        ),
        const SizedBox(width: _gap),
        Flexible(
          child: Text(l10n.headerWordmark, style: AppTypography.wordmark),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final brandWidth =
                AppSpacing.logoTile +
                _gap +
                measureTextWidth(
                  context,
                  l10n.headerWordmark,
                  AppTypography.wordmark,
                );
            final pillWidth =
                _pillPadding * 2 +
                _pillIconSize +
                AppSpacing.small +
                measureTextWidth(
                  context,
                  l10n.languageSwitchLabel,
                  AppTypography.languagePill,
                );
            final extra = trailing == null ? 0.0 : _gap + trailingWidth;
            final fits =
                brandWidth + _gap + pillWidth + extra <= constraints.maxWidth;

            if (fits) {
              return Row(
                children: [
                  Expanded(child: brand),
                  const SizedBox(width: _gap),
                  _LanguagePill(appState: appState),
                  if (trailing case final trailing?) ...[
                    const SizedBox(width: _gap),
                    trailing,
                  ],
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: brand,
                ),
                const SizedBox(height: AppSpacing.medium),
                if (trailing case final trailing?)
                  Row(
                    children: [
                      Expanded(child: _LanguagePill(appState: appState)),
                      const SizedBox(width: _gap),
                      trailing,
                    ],
                  )
                else
                  _LanguagePill(appState: appState),
              ],
            );
          },
        ),
        if (appState.languageSaveFailed) ...[
          const SizedBox(height: AppSpacing.medium),
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.languageSaveFailed,
              style: AppTypography.fieldValue,
            ),
          ),
        ],
      ],
    );
  }
}

class _LanguagePill extends StatelessWidget {
  const _LanguagePill({required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isEnglish = appState.languageCode == 'en';
    return FilledButton(
      key: const Key('language-pill'),
      onPressed: () => appState.setLanguagePreference(isEnglish ? 'ne' : 'en'),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.info,
        foregroundColor: AppColors.surface,
        minimumSize: const Size(0, AppSpacing.secondaryButtonHeight),
        padding: const EdgeInsets.symmetric(
          horizontal: BrandHeader._pillPadding,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
        textStyle: AppTypography.languagePill,
      ),
      // Screen readers hear the purpose and current language, not the
      // two-language visible text.
      child: Semantics(
        label: l10n.languageSwitchSemantics,
        value: isEnglish ? l10n.englishOption : l10n.nepaliOption,
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(BrandHeader.pillIcon, size: BrandHeader._pillIconSize),
              const SizedBox(width: AppSpacing.small),
              Flexible(
                child: Text(
                  l10n.languageSwitchLabel,
                  style: AppTypography.languagePill,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
