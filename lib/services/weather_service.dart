import 'dart:convert';
import 'package:http/http.dart' as http;
import '../data/weather_cache.dart';
import '../models/trip.dart';

/// Real weather from Open-Meteo (free, no API key).
/// Forecast only exists for about the next 16 days,
/// so trips further away get no weather yet.
class WeatherService {
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  // Remember results while the app is open (no need to ask twice)
  final Map<String, List<DayWeather>> _cache = {};

  /// Weather for each day of the trip. Empty list if not available.
  /// Without internet, the last weather saved on the phone is used.
  Future<List<DayWeather>> forTrip(Trip trip) async {
    final start = trip.startDate;
    if (start == null || trip.days.isEmpty) return [];

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final end = start.add(Duration(days: trip.days.length - 1));
    // Open-Meteo forecast: today .. today + 15 days
    if (end.isBefore(todayDate) ||
        start.isAfter(todayDate.add(Duration(days: 15)))) {
      return [];
    }

    final key = '${trip.id}-${_d(start)}';
    if (_cache.containsKey(key)) return _cache[key]!;

    try {
      // 1) City name -> coordinates
      final geo = await http.get(Uri.parse(
          'https://geocoding-api.open-meteo.com/v1/search'
          '?name=${Uri.encodeComponent(trip.city)}&count=1&language=en'))
          .timeout(const Duration(seconds: 10));
      if (geo.statusCode != 200) return await WeatherCache.load(key);
      final results = (jsonDecode(geo.body)['results'] as List?) ?? [];
      if (results.isEmpty) return [];
      final lat = results.first['latitude'];
      final lon = results.first['longitude'];

      // 2) Daily forecast for the trip days
      final from = start.isBefore(todayDate) ? todayDate : start;
      final lastAllowed = todayDate.add(Duration(days: 15));
      final to = end.isAfter(lastAllowed) ? lastAllowed : end;
      final res = await http.get(Uri.parse(
          'https://api.open-meteo.com/v1/forecast'
          '?latitude=$lat&longitude=$lon'
          '&daily=temperature_2m_max,weather_code&timezone=auto'
          '&start_date=${_d(from)}&end_date=${_d(to)}'))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return await WeatherCache.load(key);

      final daily = jsonDecode(res.body)['daily'] as Map<String, dynamic>;
      final dates = (daily['time'] as List).cast<String>();
      final temps = daily['temperature_2m_max'] as List;
      final codes = daily['weather_code'] as List;

      final out = <DayWeather>[];
      for (var i = 0; i < dates.length; i++) {
        final date = DateTime.parse(dates[i]);
        out.add(DayWeather(
          _weekdays[date.weekday - 1],
          (temps[i] as num?)?.round() ?? 0,
          _condition((codes[i] as num?)?.toInt() ?? 0),
        ));
      }
      _cache[key] = out;
      await WeatherCache.save(key, out);
      return out;
    } catch (_) {
      return WeatherCache.load(key); // no internet / too slow
    }
  }

  String _d(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// WMO weather codes -> simple words
  String _condition(int code) {
    if (code == 0) return 'Sunny';
    if (code <= 2) return 'Partly cloudy';
    if (code == 3) return 'Cloudy';
    if (code <= 48) return 'Fog';
    if (code <= 57) return 'Drizzle';
    if (code <= 67) return 'Rain';
    if (code <= 77) return 'Snow';
    if (code <= 82) return 'Showers';
    if (code <= 86) return 'Snow';
    return 'Storm';
  }
}
