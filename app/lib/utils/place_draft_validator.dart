// Flutter re-exports the characters package, so no new dependency.
import 'package:flutter/widgets.dart' show StringCharacters;

import '../models/saved_place.dart';

enum PlaceDraftIssue { nameMissing, nameTooLong }

/// Checks a caretaker's place draft before it is saved. Every destination
/// needs a short name so two markets or workplaces remain distinguishable.
abstract final class PlaceDraftValidator {
  static PlaceDraftIssue? check(PlaceDraft draft) {
    final name = draft.trimmedName;
    if (name == null) return PlaceDraftIssue.nameMissing;
    if (name.characters.length > PlaceDraft.maxNameLength) {
      return PlaceDraftIssue.nameTooLong;
    }
    return null;
  }
}
