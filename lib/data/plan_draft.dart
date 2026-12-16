import 'package:flutter/foundation.dart';
import '../models/plan_request.dart';

/// Remembers what the user picked while planning (shared with Provider).
/// Preferences screen -> sets [preferences]
/// Trip details screen -> sets [request]
/// Generating screen -> reads [request] and sends it to Gemini
class PlanDraft extends ChangeNotifier {
  Set<String> preferences = {};
  PlanRequest? request;

  /// City typed in Home search or tapped on a city card.
  String? suggestedDestination;

  void setPreferences(Set<String> prefs) {
    preferences = {...prefs};
    notifyListeners();
  }

  void setRequest(PlanRequest r) {
    request = r;
    notifyListeners();
  }

  void startNew({String? destination}) {
    suggestedDestination = destination;
    request = null;
    notifyListeners();
  }
}
