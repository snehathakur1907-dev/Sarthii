import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../models/saved_place.dart';
import '../../../models/user_role.dart';
import '../../../providers/session_state.dart';
import '../../../routes/app_route_names.dart';
import '../../../services/places_service.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_typography.dart';
import '../../../utils/caretaker_navigation.dart';
import '../../../utils/place_labels.dart';
import '../../../widgets/inline_notice.dart';
import '../../../widgets/menu_row.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// C12 "Saved places" (Figma `1:2367`) for the chosen traveller: one menu
/// row per place (tap to edit, X01), Add a place (C13) and Back. Figma's
/// sample rows ("Home · Kalanki") are not used; places come from the
/// shared places service, which checks the link on every call.
class SavedPlacesScreen extends StatefulWidget {
  const SavedPlacesScreen({super.key});

  @override
  State<SavedPlacesScreen> createState() => _SavedPlacesScreenState();
}

class _SavedPlacesScreenState extends State<SavedPlacesScreen> {
  Future<List<SavedPlace>>? _places;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _places ??= _load();
  }

  Future<List<SavedPlace>> _load() {
    final scope = context.read<SessionState>().caretakerScope;
    if (scope == null) return Future.value(const []);
    return context.read<PlacesService>().placesForCaretaker(
      caretakerId: scope.caretakerId,
      travellerId: scope.traveller.id,
    );
  }

  void _retry() {
    final places = _load()..ignore();
    setState(() {
      _places = places;
    });
  }

  /// After a change screen returns here, show the latest list.
  Future<void> _open(String location) async {
    await context.push(location);
    if (mounted) _retry();
  }

  void _back() => context.canPop()
      ? context.pop()
      : context.go(AppRoutePaths.home(UserRole.caretaker));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = context.select<SessionState, String>(
      (s) => s.selectedTraveller?.name ?? '',
    );
    final back = SarthiButton(
      key: const Key('places-back'),
      label: l10n.backAction,
      icon: Icons.arrow_back,
      variant: SarthiButtonVariant.secondary,
      onPressed: _back,
    );

    return FutureBuilder<List<SavedPlace>>(
      future: _places,
      builder: (context, snapshot) {
        final Widget body;
        var actions = <Widget>[back];
        if (snapshot.connectionState != ConnectionState.done) {
          body = Semantics(
            liveRegion: true,
            child: Text(l10n.loadingMessage, style: AppTypography.body),
          );
        } else if (snapshot.error is PlacesAccessDeniedException) {
          body = InlineNotice(
            key: const Key('places-denied'),
            message: l10n.placesAccessDenied(name),
          );
          actions = [
            SarthiButton(
              key: const Key('places-dashboard'),
              label: l10n.backToDashboardAction,
              icon: Icons.home_outlined,
              onPressed: () => backToDashboardAfterLinkLost(context),
            ),
          ];
        } else if (snapshot.hasError) {
          body = InlineNotice(
            key: const Key('places-load-failed'),
            message: l10n.loadFailed,
          );
          actions = [
            SarthiButton(
              key: const Key('places-retry'),
              label: l10n.tryAgainAction,
              icon: Icons.replay,
              onPressed: _retry,
            ),
            back,
          ];
        } else {
          final places = snapshot.data ?? const <SavedPlace>[];
          body = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (places.isEmpty)
                Text(
                  l10n.noPlacesForTraveller(name),
                  key: const Key('no-places'),
                  style: AppTypography.body,
                ),
              for (final place in places) ...[
                Builder(
                  builder: (context) {
                    final label = placeLabel(l10n, place);
                    final category = placeKindLabel(l10n, place.kind);
                    return MenuRow(
                      key: ValueKey('place-${place.id}'),
                      icon: placeIcon(place.kind),
                      label: label,
                      detail: label == category ? null : category,
                      onTap: () =>
                          _open(AppRoutePaths.caretakerEditPlace(place.id)),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.medium),
              ],
            ],
          );
          actions = [
            SarthiButton(
              key: const Key('add-place'),
              label: l10n.addPlaceAction,
              icon: Icons.add_location_alt_outlined,
              onPressed: () => _open(AppRoutePaths.caretakerNewPlace),
            ),
            back,
          ];
        }

        return SarthiScreenLayout(
          title: l10n.savedPlacesAction,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.toolsForTraveller(name),
                key: const Key('places-for'),
                style: AppTypography.body,
              ),
              const SizedBox(height: AppSpacing.section),
              body,
            ],
          ),
          actions: actions,
        );
      },
    );
  }
}
