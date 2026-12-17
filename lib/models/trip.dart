import '../l10n/strings.dart';
import 'activity.dart';

/// Weather for one day.
class DayWeather {
  final String day; // "Thu"
  final int tempC;
  final String condition; // "Sunny"

  const DayWeather(this.day, this.tempC, this.condition);

  Map<String, dynamic> toMap() =>
      {'day': day, 'tempC': tempC, 'condition': condition};

  factory DayWeather.fromMap(Map<String, dynamic> m) => DayWeather(
        (m['day'] ?? '').toString(),
        (m['tempC'] as num?)?.toInt() ?? 0,
        (m['condition'] ?? '').toString(),
      );
}

/// One day of a trip with its list of activities.
class TripDay {
  final String label; // "Thu 12 Nov"
  final List<Activity> activities;

  TripDay({required this.label, required this.activities});

  double get total => activities.fold(0, (sum, a) => sum + a.cost);

  Map<String, dynamic> toMap() => {
        'label': label,
        'activities': activities.map((a) => a.toMap()).toList(),
      };

  factory TripDay.fromMap(Map<String, dynamic> m) => TripDay(
        label: (m['label'] ?? '').toString(),
        activities: [
          for (final a in (m['activities'] as List? ?? []))
            Activity.fromMap(Map<String, dynamic>.from(a as Map)),
        ],
      );
}

/// A saved trip. Saved in Firestore at users/{userId}/trips/{tripId}.
class Trip {
  final String id;
  final String city;
  final String country;
  final String dateRange; // "12–15 Nov"
  final String pace; // Relaxed / Balanced / Packed
  final List<TripDay> days;
  final List<DayWeather> weather;
  final DateTime createdAt;

  /// First day of the trip (used for the weather forecast).
  /// Can be null for old trips.
  final DateTime? startDate;

  /// City name translations: {'ru': 'Стамбул'}
  final Map<String, String> cityI18n;

  /// Name the user gave the trip (Rename). Empty = use the city name.
  String title = '';

  /// Name shown on screen: the user's name for the trip, or the city.
  String get displayTitle => title.isNotEmpty ? title : displayCity;

  Trip({
    required this.id,
    required this.city,
    required this.country,
    required this.dateRange,
    required this.pace,
    required this.days,
    this.weather = const [],
    DateTime? createdAt,
    this.startDate,
    Map<String, String>? cityI18n,
  })  : createdAt = createdAt ?? DateTime.now(),
        cityI18n = cityI18n ?? {};

  /// City in the current app language
  String get displayCity {
    final fromApp = t(city); // e.g. Istanbul -> Стамбул
    if (fromApp != city) return fromApp;
    return cityI18n[L10n.code] ?? city;
  }

  /// True if some activity has no text in [code] yet.
  bool needsTranslation(String code) => days.any(
      (d) => d.activities.any((a) => a.needsTranslation(code)));

  double get totalCost => days.fold(0, (sum, d) => sum + d.total);

  int get dayCount => days.length;

  /// Map for Firestore. The id is the document id, so it is not stored inside.
  Map<String, dynamic> toMap() => {
        'city': city,
        'country': country,
        'dateRange': dateRange,
        'pace': pace,
        'days': days.map((d) => d.toMap()).toList(),
        'weather': weather.map((w) => w.toMap()).toList(),
        'createdAt': createdAt.millisecondsSinceEpoch,
        if (startDate != null) 'startDate': startDate!.millisecondsSinceEpoch,
        if (cityI18n.isNotEmpty) 'cityI18n': cityI18n,
        'title': title,
      };

  factory Trip.fromMap(String id, Map<String, dynamic> m) => Trip(
        id: id,
        city: (m['city'] ?? '').toString(),
        country: (m['country'] ?? '').toString(),
        dateRange: (m['dateRange'] ?? '').toString(),
        pace: (m['pace'] ?? 'Balanced').toString(),
        days: [
          for (final d in (m['days'] as List? ?? []))
            TripDay.fromMap(Map<String, dynamic>.from(d as Map)),
        ],
        weather: [
          for (final w in (m['weather'] as List? ?? []))
            DayWeather.fromMap(Map<String, dynamic>.from(w as Map)),
        ],
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            (m['createdAt'] as num?)?.toInt() ?? 0),
        startDate: m['startDate'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                (m['startDate'] as num).toInt()),
        cityI18n: {
          for (final e in ((m['cityI18n'] as Map?) ?? const {}).entries)
            e.key.toString(): e.value.toString(),
        },
      )..title = (m['title'] ?? '').toString();
}
