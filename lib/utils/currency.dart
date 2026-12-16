/// Currency conversion. All prices are saved in USD and converted for showing.
/// Rates come from ExchangeRate-API once a day (see SettingsStore).
/// Without internet, the last saved rates (or the backup rates below) are used.
class Currency {
  Currency._();

  /// Selected currency, set by SettingsStore.
  static String code = 'USD';

  static const List<String> codes = ['USD', 'EUR', 'TRY', 'AZN'];

  /// 1 USD = ... Backup values, replaced by live rates when online.
  static final Map<String, double> _rates = {
    'USD': 1.0,
    'EUR': 0.86,
    'TRY': 46.0,
    'AZN': 1.70,
  };

  /// When the live rates were last updated (null = backup rates).
  static DateTime? updatedAt;

  static void setRates(Map<String, double> rates, DateTime at) {
    for (final c in codes) {
      final r = rates[c];
      if (r != null && r > 0) _rates[c] = r;
    }
    updatedAt = at;
  }

  /// "1 USD = 46.12 TRY"
  static String rateText(String c) =>
      '1 USD = ${(_rates[c] ?? 1).toStringAsFixed(2)} $c';

  static const Map<String, String> _symbols = {
    'USD': '\$',
    'EUR': '€',
    'TRY': '₺',
    'AZN': '₼',
  };

  static String get symbol => _symbols[code] ?? '\$';

  /// "USD ($)" for the Account screen
  static String label(String c) => '$c (${_symbols[c]})';

  /// Converts a USD amount to the selected currency and formats it.
  /// money(25) -> "$25", "€21.5", "₺1,050", "₼42.5"
  static String format(double usd) {
    final v = usd * (_rates[code] ?? 1);
    String number;
    if (v >= 100 || v == v.roundToDouble()) {
      number = _thousands(v.round());
    } else {
      number = v.toStringAsFixed(1);
    }
    return '$symbol$number';
  }

  /// Converts back from the selected currency to USD (for forms).
  static double toUsd(double amount) => amount / (_rates[code] ?? 1);

  static String _thousands(int n) {
    final s = n.abs().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return n < 0 ? '-$b' : b.toString();
  }
}
