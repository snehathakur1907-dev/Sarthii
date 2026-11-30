// Flutter re-exports the characters package, so no new dependency.
import 'package:flutter/widgets.dart' show StringCharacters;

import '../models/saved_place.dart';

enum PlaceDraftIssue { nameMissing, nameTooLong }

/// Checks a caretaker's place draft before it is saved. "Other" places
/// need a name because there is no default label to fall back on.
abstract final class PlaceDraftValidator {
  static PlaceDraftIssue? check(PlaceDraft draft) {
    final name = draft.trimmedName;
    if (name == null) {
      return draft.kind == PlaceKind.other ? PlaceDraftIssue.nameMissing : null;
    }
    if (name.characters.length > PlaceDraft.maxNameLength) {
      return PlaceDraftIssue.nameTooLong;
    }
    return null;
  }
}
