import '../l10n/strings.dart';
/// One stop in a day of the itinerary.
class Activity {
  final String id;
  final String name;
  final String category; // e.g. Landmark, Food, Museum
  final String time; // "09:00"
  final double durationHours;
  final double cost; // estimated cost in USD
  final String description;
  final String tip;

  /// Language the texts above are written in ('en', 'tr', 'ru').
  /// Empty = unknown (old trips).
  final String lang;

  /// Saved translations: {'ru': {'name': ..., 'category': ..., 'description': ..., 'tip': ...}}
  final Map<String, Map<String, String>> i18n;

  const Activity({
    required this.id,
    required this.name,
    required this.category,
    required this.time,
    required this.durationHours,
    required this.cost,
    this.description = '',
    this.tip = '',
    this.lang = '',
    this.i18n = const {},
  });

  // ---- Texts in the current app language (used by the screens) ----

  String _text(String key, String original) {
    if (lang == L10n.code) return original;
    final v = i18n[L10n.code]?[key];
    return (v == null || v.isEmpty) ? original : v;
  }

  /// Titles are always shown in English (only the category, description
  /// and tip follow the app language). Old trips with Russian titles get
  /// their English title from a saved translation ('nameEn').
  String get displayName {
    if (!_hasCyrillic(name)) return name;
    for (final m in i18n.values) {
      final en = m['nameEn'];
      if (en != null && en.isNotEmpty) return en;
    }
    return name;
  }

  static bool _hasCyrillic(String s) => RegExp(r'[\u0400-\u04FF]').hasMatch(s);

  bool get _needsEnglishName =>
      _hasCyrillic(name) &&
      !i18n.values.any((m) => (m['nameEn'] ?? '').isNotEmpty);
  String get displayDescription => _text('description', description);
  String get displayTip => _text('tip', tip);

  /// Fixed categories (Landmark, Food...) are translated by the app itself.
  String get displayCategory {
    final fromApp = t(category);
    if (fromApp != category) return fromApp; // fixed category, app knows it
    return _text('category', category);
  }

  /// True if this activity still needs a translation for [code].
  bool needsTranslation(String code) =>
      (lang != code && !i18n.containsKey(code)) || _needsEnglishName;

  /// Same activity with one more saved translation.
  Activity withTranslation(String code, Map<String, String> texts) => Activity(
        id: id,
        name: name,
        category: category,
        time: time,
        durationHours: durationHours,
        cost: cost,
        description: description,
        tip: tip,
        lang: lang,
        i18n: {...i18n, code: texts},
      );

  /// "Morning", "Afternoon" or "Evening", based on the start time.
  String get partOfDay {
    final hour = int.tryParse(time.split(':').first) ?? 12;
    if (hour < 12) return t('Morning');
    if (hour < 18) return t('Afternoon');
    return t('Evening');
  }

  /// "2 h" or "1.5 h"
  String get durationLabel {
    final d = durationHours;
    final n = d == d.roundToDouble() ? '${d.toInt()}' : '$d';
    return '$n ${t('h')}';
  }

  /// Turns the activity into a Map so it can be saved in Firestore.
  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'time': time,
        'durationHours': durationHours,
        'cost': cost,
        'description': description,
        'tip': tip,
        'lang': lang,
        if (i18n.isNotEmpty) 'i18n': i18n,
      };

  /// Builds an activity from a Firestore Map.
  factory Activity.fromMap(Map<String, dynamic> m) => Activity(
        id: (m['id'] ?? '').toString(),
        name: (m['name'] ?? '').toString(),
        category: (m['category'] ?? '').toString(),
        time: (m['time'] ?? '12:00').toString(),
        durationHours: (m['durationHours'] as num?)?.toDouble() ?? 1,
        cost: (m['cost'] as num?)?.toDouble() ?? 0,
        description: (m['description'] ?? '').toString(),
        tip: (m['tip'] ?? '').toString(),
        lang: (m['lang'] ?? '').toString(),
        i18n: {
          for (final e in ((m['i18n'] as Map?) ?? const {}).entries)
            e.key.toString(): {
              for (final f in (e.value as Map).entries)
                f.key.toString(): f.value.toString(),
            },
        },
      );
}
