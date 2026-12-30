import 'dart:async';
import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import '../l10n/strings.dart';
import '../models/activity.dart';
import '../models/plan_request.dart';
import '../models/trip.dart';

/// Makes trip plans with Gemini through Firebase AI Logic.
/// Gemini answers in JSON (we give it a schema), and we turn it into a Trip.
class GeminiService {
  /// Change the model here if Google renames or retires it.
  /// Models to try, in order. Each model has its OWN free daily limit,
  /// so if one runs out (or Google retires it) the next one is used.
  static const List<String> planModels = [
    'gemini-3.6-flash', // best plans
    'gemini-3.5-flash-lite', // faster, bigger free limit
    'gemini-3.1-flash-lite',
  ];

  /// Translations are simple, so the cheaper models go first.
  static const List<String> translateModels = [
    'gemini-3.5-flash-lite',
    'gemini-3.1-flash-lite',
    'gemini-3.6-flash',
  ];

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  // What one activity looks like in Gemini's answer
  static final Schema _activitySchema = Schema.object(
    properties: {
      'name': Schema.string(description: 'Name of the place or activity'),
      'category': Schema.string(
          description: 'Exactly one of (in English): ${categories.join(', ')}'),
      'time': Schema.string(description: 'Start time in 24h format HH:MM'),
      'durationHours': Schema.number(description: 'How long it takes, in hours'),
      'cost': Schema.number(
          description: 'Estimated cost per person in USD. 0 if free'),
      'description': Schema.string(description: '1-2 simple sentences'),
      'tip': Schema.string(description: 'One short practical tip'),
    },
  );

  static final Schema _tripSchema = Schema.object(
    properties: {
      'city': Schema.string(description: 'City name in English'),
      'country': Schema.string(description: 'Country name in English'),
      'days': Schema.array(
        items: Schema.object(properties: {
          'activities': Schema.array(items: _activitySchema),
        }),
      ),
    },
  );

  static final Schema _daySchema = Schema.object(properties: {
    'activities': Schema.array(items: _activitySchema),
  });

  GenerativeModel _model(String name, Schema schema) =>
      FirebaseAI.googleAI().generativeModel(
        model: name,
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          responseSchema: schema,
          temperature: 0.7,
        ),
      );

  /// Builds a full trip. Throws an Exception with a simple message on error.
  /// Fixed categories. The app translates them itself (see l10n/strings.dart).
  static const categories = [
    'Landmark', 'Museum', 'Religious site', 'Food', 'Café', 'Street food',
    'Market', 'Shopping', 'Nature', 'Park', 'Viewpoint', 'Nightlife', 'Activity'
  ];

  /// Rules about language, used in every prompt.
  String _languageRules(String language) => '''
- "name" is ALWAYS in English: the usual English name of the place (e.g. Blue Mosque, Grand Bazaar). Keep real names of restaurants, cafés and shops as they are, in Latin letters.
- Write "description" and "tip" ONLY in ${_lang(language)}. Never mix languages.
- "category" must be one of the English categories listed, not translated.
- Keep the JSON keys in English and "time" in HH:MM format.
''';

  Future<Trip> generateTrip(PlanRequest r,
      {required String tripId, String language = 'English'}) async {
    final days = r.dayCount.clamp(1, 10);
    final perDay = switch (r.pace) {
      'Relaxed' => '2-3',
      'Packed' => '5-6',
      _ => '3-4',
    };

    final prompt = '''
You are a travel planner. Make a $days-day itinerary for ${r.destination}.
Traveler likes: ${r.preferences.isEmpty ? 'a mix of everything' : r.preferences.join(', ')}.
Pace: ${r.pace} ($perDay activities per day, including meals).
Budget level: ${r.budget}. Max price per activity: \$${r.maxPricePerActivity.round()} USD.
Keep stops in one day within about ${r.maxDistanceKm.round()} km of each other.
${r.landmarks.isEmpty ? '' : 'Must include these landmarks: ${r.landmarks.join(', ')}.'}
Rules:
- Return exactly $days items in "days", in order.
- Activities in a day are sorted by start time.
- Use real places that exist in ${r.destination}.
- Costs are estimates per person in USD.
${_languageRules(language)}''';

    final data = await _ask(_tripSchema, prompt);
    final rawDays = (data['days'] as List?) ?? [];
    if (rawDays.isEmpty) {
      throw Exception('Gemini returned an empty plan. Please try again.');
    }

    final tripDays = <TripDay>[];
    for (var i = 0; i < days; i++) {
      final date = r.startDate.add(Duration(days: i));
      final raw = i < rawDays.length
          ? Map<String, dynamic>.from(rawDays[i] as Map)
          : <String, dynamic>{};
      tripDays.add(TripDay(
        label: '${_weekdays[date.weekday - 1]} ${date.day} ${_months[date.month - 1]}',
        activities: _activities(
            raw['activities'], '$tripId-d$i', L10n.codeFor(language)),
      ));
    }

    final parts = r.destination.split(',');
    return Trip(
      id: tripId,
      city: (data['city'] as String?)?.trim().isNotEmpty == true
          ? data['city'] as String
          : parts.first.trim(),
      country: (data['country'] as String?) ??
          (parts.length > 1 ? parts.last.trim() : ''),
      dateRange: _dateRange(r.startDate, r.endDate),
      pace: r.pace,
      days: tripDays,
      startDate: r.startDate,
    );
  }

  /// New activities for one day of an existing trip ("Regenerate day").
  Future<List<Activity>> regenerateDay(Trip trip, int dayIndex,
      {String language = 'English'}) async {
    final current =
        trip.days[dayIndex].activities.map((a) => a.name).join(', ');
    final others = [
      for (var i = 0; i < trip.days.length; i++)
        if (i != dayIndex) ...trip.days[i].activities.map((a) => a.name)
    ].join(', ');

    final prompt = '''
You are a travel planner. Make a NEW plan for one day in ${trip.city}, ${trip.country}.
Pace: ${trip.pace}. Do not repeat these places: $current${others.isEmpty ? '' : ', $others'}.
Use real places, sort by start time, costs per person in USD.
${_languageRules(language)}''';
    final data = await _ask(_daySchema, prompt);
    return _activities(
        data['activities'],
        '${trip.id}-r${DateTime.now().millisecondsSinceEpoch}',
        L10n.codeFor(language));
  }

  /// Translates all activities of a trip into [code] ('en', 'tr', 'ru').
  /// Returns {activityId: {name, category, description, tip}} and the city.
  Future<({String city, Map<String, Map<String, String>> activities})>
      translateTrip(Trip trip, String code) async {
    final language = switch (code) {
      'tr' => 'Türkçe',
      'ru' => 'Русский',
      _ => 'English',
    };
    final items = [
      for (final d in trip.days)
        for (final a in d.activities)
          if (a.needsTranslation(code))
            {
              'id': a.id,
              'name': a.name,
              'category': a.category,
              'description': a.description,
              'tip': a.tip,
            }
    ];
    if (items.isEmpty) return (city: trip.city, activities: <String, Map<String, String>>{});

    final schema = Schema.object(properties: {
      'city': Schema.string(),
      'activities': Schema.array(
        items: Schema.object(properties: {
          'id': Schema.string(description: 'Same id as in the input'),
          'nameEn': Schema.string(),
          'category': Schema.string(),
          'description': Schema.string(),
          'tip': Schema.string(),
        }),
      ),
    });
    final prompt = '''
Translate this travel plan into ${_lang(language)}.
City: ${trip.city}
Activities (JSON): ${jsonEncode(items)}
Rules:
- Return every activity with the SAME "id".
- "nameEn": the English name of the place (usual English name, e.g. Голубая мечеть -> Blue Mosque). Keep real names of restaurants, cafés and shops as they are, in Latin letters.
- Translate "category", "description" and "tip" ONLY into ${_lang(language)}. Never mix languages.
- If a text is empty, return it empty.
- "city" is the city name in ${_lang(language)}.
''';
    final data = await _ask(schema, prompt, models: translateModels);
    final out = <String, Map<String, String>>{};
    for (final raw in (data['activities'] as List? ?? [])) {
      final m = Map<String, dynamic>.from(raw as Map);
      final id = (m['id'] ?? '').toString();
      if (id.isEmpty) continue;
      out[id] = {
        'nameEn': (m['nameEn'] ?? '').toString(),
        'category': (m['category'] ?? '').toString(),
        'description': (m['description'] ?? '').toString(),
        'tip': (m['tip'] ?? '').toString(),
      };
    }
    return (city: (data['city'] ?? trip.city).toString(), activities: out);
  }

  // ---------- helpers ----------

  /// Settings language -> language name for the prompt
  String _lang(String setting) => switch (setting) {
        'Türkçe' => 'Turkish',
        'Русский' => 'Russian',
        _ => 'simple English',
      };

  /// Sends the prompt. If a model is over its daily limit (or no longer
  /// exists), the next model in [models] is tried automatically.
  Future<Map<String, dynamic>> _ask(Schema schema, String prompt,
      {List<String> models = planModels}) async {
    var allOverLimit = true;
    Object? lastError;

    for (final name in models) {
      try {
        final res = await _model(name, schema)
            .generateContent([Content.text(prompt)])
            .timeout(const Duration(seconds: 60)); // never wait forever
        var text = (res.text ?? '').trim();
        // Just in case Gemini wraps the JSON in ``` marks
        if (text.startsWith('```')) {
          text = text
              .replaceFirst(RegExp(r'^```(json)?'), '')
              .replaceFirst(RegExp(r'```$'), '')
              .trim();
        }
        return Map<String, dynamic>.from(jsonDecode(text) as Map);
      } on FormatException {
        // Broken answer: try the next model too
        allOverLimit = false;
        lastError = 'format';
      } catch (e) {
        lastError = e;
        final msg = e.toString().toLowerCase();
        final overLimit = msg.contains('quota') ||
            msg.contains('rate limit') ||
            msg.contains('resource_exhausted') ||
            msg.contains('429');
        final modelGone = msg.contains('not found') || msg.contains('404');
        if (!overLimit) allOverLimit = false;
        if (!overLimit && !modelGone) break; // other error: don't retry
      }
    }

    // Short, simple messages instead of Google's long error text
    if (allOverLimit) {
      throw Exception(t('Daily AI limit reached. Please try again tomorrow.'));
    }
    if (lastError is TimeoutException) {
      throw Exception(
          t('This is taking too long. Check your internet and try again.'));
    }
    final msg = lastError.toString().toLowerCase();
    if (msg.contains('network') ||
        msg.contains('socket') ||
        msg.contains('failed host lookup') ||
        msg.contains('connection')) {
      throw Exception(t('No internet connection.'));
    }
    if (lastError == 'format') {
      throw Exception(t('Gemini sent an answer we could not read. Try again.'));
    }
    throw Exception(t('Something went wrong. Please try again.'));
  }

  List<Activity> _activities(Object? raw, String idPrefix, String lang) {
    final list = (raw as List?) ?? [];
    final out = <Activity>[];
    for (var j = 0; j < list.length; j++) {
      final m = Map<String, dynamic>.from(list[j] as Map);
      out.add(Activity.fromMap({...m, 'id': '$idPrefix-a$j', 'lang': lang}));
    }
    out.sort((a, b) => a.time.compareTo(b.time));
    return out;
  }

  String _dateRange(DateTime a, DateTime b) {
    if (a.month == b.month && a.year == b.year) {
      return '${a.day}–${b.day} ${_months[a.month - 1]}';
    }
    return '${a.day} ${_months[a.month - 1]} – ${b.day} ${_months[b.month - 1]}';
  }
}
