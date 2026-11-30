import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routes/app_route_names.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../widgets/code_display.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/labelled_text_field.dart';
import '../../../widgets/linked_person_row.dart';
import '../../../widgets/menu_row.dart';
import '../../../widgets/picture_card.dart';
import '../../../widgets/picture_card_grid.dart';
import '../../../widgets/role_selection_cards.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';
import '../../../widgets/step_indicator.dart';

/// Debug-only gallery of every shared component for the 3B device check
/// (FD19). Registered only when `kDebugMode` is true; removed before 3I.
class ComponentGalleryScreen extends StatefulWidget {
  const ComponentGalleryScreen({super.key});

  @override
  State<ComponentGalleryScreen> createState() => _ComponentGalleryScreenState();
}

class _ComponentGalleryScreenState extends State<ComponentGalleryScreen> {
  String? _lastAction;

  void _record(String action) => setState(() => _lastAction = action);

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutePaths.root);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SarthiScreenLayout(
      title: l10n.galleryTitle,
      onListen: () => _record(l10n.listenAction),
      onHelp: () => _record(l10n.helpAction),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              _lastAction == null
                  ? l10n.galleryNoAction
                  : l10n.galleryLastAction(_lastAction!),
              key: const Key('gallery-last-action'),
              style: AppTypography.body,
            ),
          ),
          _Section(
            title: l10n.galleryButtons,
            children: [
              SarthiButton(
                label: l10n.galleryPrimarySample,
                icon: Icons.play_arrow,
                onPressed: () => _record(l10n.galleryPrimarySample),
              ),
              SarthiButton(
                label: l10n.backAction,
                icon: Icons.arrow_back,
                variant: SarthiButtonVariant.secondary,
                onPressed: () => _record(l10n.backAction),
              ),
              SarthiButton(
                label: l10n.galleryRouteSample,
                detail: l10n.galleryRouteDetail,
                icon: Icons.directions_bus,
                variant: SarthiButtonVariant.route,
                onPressed: () => _record(l10n.galleryRouteSample),
              ),
            ],
          ),
          _Section(
            title: l10n.galleryFields,
            children: [
              LabelledTextField(
                label: l10n.galleryFieldLabel,
                keyboardType: TextInputType.emailAddress,
              ),
              LabelledTextField(
                label: l10n.galleryPasswordLabel,
                isPassword: true,
              ),
              LabelledTextField(
                label: l10n.galleryFieldLabel,
                errorText: l10n.galleryErrorSample,
              ),
            ],
          ),
          _Section(
            title: l10n.gallerySteps,
            children: const [
              StepIndicator(current: 1, total: 4),
              StepIndicator(current: 4, total: 4),
            ],
          ),
          _Section(
            title: l10n.galleryPeople,
            children: [
              LinkedPersonRow(
                name: l10n.gallerySampleName,
                status: l10n.gallerySampleStatus,
                onTap: () => _record(l10n.gallerySampleName),
              ),
              LinkedPersonRow(
                name: l10n.gallerySampleName,
                status: l10n.gallerySampleStatus,
              ),
            ],
          ),
          _Section(
            title: l10n.galleryMenuRows,
            children: [
              MenuRow(
                icon: Icons.history,
                label: l10n.journeyHistoryAction,
                onTap: () => _record(l10n.journeyHistoryAction),
              ),
              MenuRow(
                icon: Icons.person_outline,
                label: l10n.gallerySampleName,
                detail: l10n.gallerySampleStatus,
                onTap: () => _record(l10n.gallerySampleName),
              ),
            ],
          ),
          _Section(
            title: l10n.linkCodeLabel,
            children: [
              // Debug gallery only: a fixed sample, never a working code.
              CodeDisplay(
                label: l10n.linkCodeLabel,
                code: 'SAR-123456',
                note: l10n.linkCodeWorksUntil('09:10'),
              ),
            ],
          ),
          _Section(
            title: l10n.galleryRoles,
            children: [
              RoleSelectionCards(
                onTraveller: () => _record(l10n.roleTravellerCard),
                onCaretaker: () => _record(l10n.roleCaretakerCard),
              ),
            ],
          ),
          _Section(
            title: l10n.galleryDestinations,
            children: [
              PictureCardGrid(
                cards: [
                  for (final (artwork, label) in [
                    (AppArtwork.home, l10n.gallerySampleHome),
                    (AppArtwork.centre, l10n.gallerySampleCentre),
                    (AppArtwork.market, l10n.gallerySampleMarket),
                    (AppArtwork.place, l10n.newPlaceCard),
                  ])
                    PictureCard(
                      artwork: artwork,
                      label: label,
                      onTap: () => _record(label),
                    ),
                ],
              ),
            ],
          ),
          _Section(
            title: l10n.galleryIllustrations,
            children: [
              Text(l10n.galleryTemporaryNote, style: AppTypography.fieldValue),
              for (final artwork in AppArtwork.values)
                IllustrationPanel(artwork: artwork),
            ],
          ),
        ],
      ),
      actions: [
        SarthiButton(
          key: const Key('gallery-back'),
          label: l10n.backAction,
          icon: Icons.arrow_back,
          variant: SarthiButtonVariant.secondary,
          onPressed: _back,
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.large),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: AppTypography.personName),
          ),
          for (final child in children) ...[
            const SizedBox(height: AppSpacing.medium),
            child,
          ],
        ],
      ),
    );
  }
}
