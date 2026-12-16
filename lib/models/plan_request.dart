/// Everything the user chose while planning a trip.
/// Filled on the Preferences and Trip details screens,
/// then sent to Gemini on the Generating screen.
class PlanRequest {
  final Set<String> preferences;
  final String destination;
  final DateTime startDate;
  final DateTime endDate;
  final String pace;
  final String budget;
  final double maxPricePerActivity;
  final double maxDistanceKm;
  final Set<String> landmarks;

  const PlanRequest({
    required this.preferences,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.pace,
    required this.budget,
    required this.maxPricePerActivity,
    required this.maxDistanceKm,
    required this.landmarks,
  });

  /// Number of days, counting both the first and the last day.
  int get dayCount => endDate.difference(startDate).inDays + 1;
}
