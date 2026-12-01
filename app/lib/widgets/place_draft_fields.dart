import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/saved_place.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/place_draft_validator.dart';
import 'labelled_text_field.dart';
import 'place_kind_picker.dart';

/// The fields of C13 "Add a place" and X01 "Edit": picture choice and
/// place name, then a note that map location and the familiar route come
/// later. Validation messages come from [issue].
class PlaceDraftFields extends StatelessWidget {
  const PlaceDraftFields({
    super.key,
    required this.kind,
    required this.onKindChanged,
    required this.nameController,
    this.issue,
    this.takenName,
    this.onSubmitted,
  });

  final PlaceKind kind;
  final ValueChanged<PlaceKind> onKindChanged;
  final TextEditingController nameController;
  final PlaceDraftIssue? issue;

  /// Set when the service said the traveller already has this name.
  final String? takenName;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = switch (issue) {
      PlaceDraftIssue.nameMissing => l10n.placeNameMissing,
      PlaceDraftIssue.nameTooLong => l10n.placeNameTooLong,
      null => takenName == null ? null : l10n.placeNameTaken(takenName!),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.placePictureLabel, style: AppTypography.personName),
        ),
        const SizedBox(height: AppSpacing.medium),
        PlaceKindPicker(selected: kind, onChanged: onKindChanged),
        const SizedBox(height: AppSpacing.section),
        LabelledTextField(
          key: const Key('place-name'),
          label: l10n.placeNameLabel,
          hint: l10n.placeNameHint,
          controller: nameController,
          errorText: error,
          textInputAction: TextInputAction.done,
          onSubmitted: onSubmitted,
        ),
        const SizedBox(height: AppSpacing.medium),
        Text(
          l10n.placeMapLater,
          key: const Key('place-map-later'),
          style: AppTypography.fieldValue,
        ),
      ],
    );
  }
}
