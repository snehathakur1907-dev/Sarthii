import 'package:flutter/foundation.dart';

/// Realtime alert invalidations. Alert details are always re-read through the
/// authorized REST API; socket payloads never become an authorization cache.
class AlertUpdates extends ChangeNotifier {
  final Map<String, int> _revisions = {};

  int revisionFor(String travellerId) => _revisions[travellerId] ?? 0;

  void changed(String travellerId) {
    _revisions[travellerId] = revisionFor(travellerId) + 1;
    notifyListeners();
  }
}
