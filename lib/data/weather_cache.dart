import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/trip.dart';

/// Keeps the last weather of each trip on the phone (Shared Preferences),
/// so it can still be shown without internet.
class WeatherCache {
  WeatherCache._();

  static const _prefix = 'weather_';

  static Future<void> save(String key, List<DayWeather> days) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        '$_prefix$key', jsonEncode([for (final d in days) d.toMap()]));
  }

  /// Returns an empty list if nothing is saved or the saved text is broken.
  static Future<List<DayWeather>> load(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString('$_prefix$key');
    if (text == null) return [];
    try {
      return [
        for (final d in jsonDecode(text) as List)
          DayWeather.fromMap(Map<String, dynamic>.from(d as Map)),
      ];
    } catch (_) {
      return [];
    }
  }

  /// Removes all saved weather. Called on log out, so the next user on this
  /// phone gets nothing from the previous user.
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith(_prefix)).toList();
    for (final k in keys) {
      await prefs.remove(k);
    }
  }
}
