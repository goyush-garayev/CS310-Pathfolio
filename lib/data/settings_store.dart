import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_colors.dart';
import '../l10n/strings.dart';
import '../utils/currency.dart';

/// App settings from the Account tab: currency, language and theme.
/// Saved on the phone with shared_preferences, so they stay after closing.
class SettingsStore extends ChangeNotifier with WidgetsBindingObserver {
  static const _kCurrency = 'currency';
  static const _kLanguage = 'language';
  static const _kTheme = 'theme';
  static const _kRates = 'rates';
  static const _kRatesAt = 'ratesAt';
  static const _kLastTab = 'lastTab';

  static const themes = ['Light', 'Dark', 'System'];
  static const languages = ['English', 'Türkçe', 'Русский'];

  final SharedPreferences _prefs;

  String currency;
  String language;
  String theme;

  SettingsStore._(this._prefs, this.currency, this.language, this.theme) {
    WidgetsBinding.instance.addObserver(this);
    _apply(rebuild: false);
  }

  /// Loads saved settings before the app starts (called in main.dart).
  static Future<SettingsStore> load() async {
    final p = await SharedPreferences.getInstance();

    // Last saved exchange rates (so prices are right even offline)
    final saved = p.getString(_kRates);
    final savedAt = p.getInt(_kRatesAt);
    if (saved != null && savedAt != null) {
      try {
        final m = (jsonDecode(saved) as Map)
            .map((k, v) => MapEntry(k as String, (v as num).toDouble()));
        Currency.setRates(m, DateTime.fromMillisecondsSinceEpoch(savedAt));
      } catch (_) {
        // Broken saved rates: use the backup rates, don't stop the app
      }
    }

    // Missing or unknown saved values fall back to the default
    return SettingsStore._(
      p,
      Currency.codes.contains(p.getString(_kCurrency))
          ? p.getString(_kCurrency)!
          : 'USD',
      // old saved values (like Azərbaycan) fall back to English
      languages.contains(p.getString(_kLanguage))
          ? p.getString(_kLanguage)!
          : 'English',
      themes.contains(p.getString(_kTheme)) ? p.getString(_kTheme)! : 'Light',
    );
  }

  /// Gets today's exchange rates from ExchangeRate-API (free, no key).
  /// Runs at most once every 12 hours. Called from main.dart.
  Future<void> refreshRates() async {
    final last = Currency.updatedAt;
    if (last != null &&
        DateTime.now().difference(last) < const Duration(hours: 12)) {
      return;
    }
    try {
      final res = await http
          .get(Uri.parse('https://open.er-api.com/v6/latest/USD'))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['result'] != 'success') return;
      final all = data['rates'] as Map<String, dynamic>;
      final rates = <String, double>{
        for (final c in Currency.codes)
          if (all[c] != null) c: (all[c] as num).toDouble(),
      };
      final now = DateTime.now();
      Currency.setRates(rates, now);
      await _prefs.setString(_kRates, jsonEncode(rates));
      await _prefs.setInt(_kRatesAt, now.millisecondsSinceEpoch);
      _apply(); // show the new prices
    } catch (_) {
      // No internet: keep the saved / backup rates
    }
  }

  bool get isDark {
    if (theme == 'Dark') return true;
    if (theme == 'Light') return false;
    return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
  }

  Future<void> setCurrency(String v) async {
    currency = v;
    _apply();
    await _prefs.setString(_kCurrency, v);
  }

  Future<void> setLanguage(String v) async {
    language = v;
    _apply();
    await _prefs.setString(_kLanguage, v);
  }

  Future<void> setTheme(String v) async {
    theme = v;
    _apply();
    await _prefs.setString(_kTheme, v);
  }

  /// Last open tab: 0 Explore, 1 Trips, 2 Account.
  /// A missing or wrong saved value opens Explore.
  int get lastTab {
    final v = _prefs.getInt(_kLastTab) ?? 0;
    return v >= 0 && v <= 2 ? v : 0;
  }

  Future<void> setLastTab(int v) async {
    await _prefs.setInt(_kLastTab, v);
  }

  /// Phone switched between light and dark (matters for "System").
  @override
  void didChangePlatformBrightness() {
    if (theme == 'System') _apply();
  }

  void _apply({bool rebuild = true}) {
    AppColors.isDark = isDark;
    Currency.code = currency;
    L10n.code = L10n.codeFor(language);
    notifyListeners();
    if (rebuild) _rebuildAll();
  }

  /// Colors and prices are read while building, so every screen
  /// (also the ones under the current page) is told to build again.
  void _rebuildAll() {
    void mark(Element e) {
      e.markNeedsBuild();
      e.visitChildren(mark);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(mark);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
