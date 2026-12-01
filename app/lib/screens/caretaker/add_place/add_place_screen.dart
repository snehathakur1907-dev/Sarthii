import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../constants/app_artwork.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../models/place_flow_data.dart';
import '../../../models/saved_place.dart';
import '../../../routes/app_route_names.dart';
import '../../../theme/app_spacing.dart';
import '../../../utils/place_draft_validator.dart';
import '../../../widgets/illustration_panel.dart';
import '../../../widgets/place_draft_fields.dart';
import '../../../widgets/sarthi_button.dart';
import '../../../widgets/sarthi_screen_layout.dart';

/// C13 "Add a place" (Figma `1:2406`): picture and name, then C14 to
/// check before saving. Figma's "Fill sample Library" is replaced by the
/// real form (as FD27 did for registration); map location and the familiar
/// route are deferred. With [requestId] the new place answers that
/// traveller's request once it is saved.
class AddPlaceScreen extends StatefulWidget {
  const AddPlaceScreen({super.key, this.requestId});

  final String? requestId;

  @override
  State<AddPlaceScreen> createState() => _AddPlaceScreenState();
}

class _AddPlaceScreenState extends State<AddPlaceScreen> {
  final _name = TextEditingController();
  var _kind = PlaceKind.other;
  PlaceDraftIssue? _issue;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _continue() {
    final draft = PlaceDraft(kind: _kind, name: _name.text);
    final issue = PlaceDraftValidator.check(draft);
    setState(() => _issue = issue);
    if (issue != null) return;
    context.push(
      AppRoutePaths.caretakerCheckPlace,
      extra: NewPlaceCheck(draft: draft, requestId: widget.requestId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SarthiScreenLayout(
      title: l10n.addPlaceAction,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const IllustrationPanel(artwork: AppArtwork.place, decorative: true),
          const SizedBox(height: AppSpacing.section),
          PlaceDraftFields(
            kind: _kind,
            onKindChanged: (kind) => setState(() {
              _kind = kind;
              _issue = null;
            }),
            nameController: _name,
            issue: _issue,
            onSubmitted: (_) => _continue(),
          ),
        ],
      ),
      actions: [
        SarthiButton(
          key: const Key('add-place-continue'),
          label: l10n.continueAction,
          icon: Icons.arrow_forward,
          onPressed: _continue,
        ),
        SarthiButton(
          key: const Key('add-place-cancel'),
          label: l10n.cancelAction,
          icon: Icons.close,
          variant: SarthiButtonVariant.secondary,
          onPressed: () => context.pop(),
        ),
      ],
    );
  }
}
