import 'package:flutter_test/flutter_test.dart';
import 'package:pathfolio/data/settings_store.dart';
import 'package:pathfolio/data/weather_cache.dart';
import 'package:pathfolio/models/trip.dart';
import 'package:shared_preferences/shared_preferences.dart';

// These tests use a mock phone storage. No Firebase and no internet.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Saved weather can be loaded again', () async {
    SharedPreferences.setMockInitialValues({});
    await WeatherCache.save('t1', const [DayWeather('Thu', 12, 'Sunny')]);

    final loaded = await WeatherCache.load('t1');

    expect(loaded.length, 1);
    expect(loaded.first.day, 'Thu');
    expect(loaded.first.tempC, 12);
    expect(loaded.first.condition, 'Sunny');
  });

  test('Missing or broken saved weather gives an empty list', () async {
    SharedPreferences.setMockInitialValues({'weather_t1': 'not json'});

    expect(await WeatherCache.load('t1'), isEmpty);
    expect(await WeatherCache.load('t2'), isEmpty);
  });

  test('Clearing removes the weather but keeps the settings', () async {
    SharedPreferences.setMockInitialValues({'theme': 'Dark'});
    await WeatherCache.save('t1', const [DayWeather('Thu', 12, 'Sunny')]);

    await WeatherCache.clear();

    expect(await WeatherCache.load('t1'), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme'), 'Dark');
  });

  test('Broken saved settings fall back to the defaults', () async {
    SharedPreferences.setMockInitialValues({
      'currency': 'XYZ',
      'theme': 'Pink',
      'rates': 'not json',
      'ratesAt': 1,
      'lastTab': 9,
    });

    final settings = await SettingsStore.load();

    expect(settings.currency, 'USD');
    expect(settings.language, 'English');
    expect(settings.theme, 'Light');
    expect(settings.lastTab, 0);
    settings.dispose();
  });

  test('Last tab is still there after a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final first = await SettingsStore.load();
    await first.setLastTab(1);
    first.dispose();

    final second = await SettingsStore.load();

    expect(second.lastTab, 1);
    second.dispose();
  });
}
