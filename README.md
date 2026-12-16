# PathFolio: Travel Planner

A Flutter app that builds a personalized day-by-day travel plan from the traveler's interests, dates, pace and budget. Plans are made with Gemini (through Firebase AI Logic) and saved to the user's account in Cloud Firestore.

**First version:** plans are available for **Istanbul** only.

## Group Details
- Course: CS310 Mobile Application Development
- Group number: 16

| Member | Student ID |
|---|---|
| Jamal Hashimzada | 36091 |
| Goyush Garayev | 36132 |
| Miras Zeingabul | 36112 |
| Mehdi Gamarli | 36029 |

## Run the app

**Flutter version used:** Flutter 3.47.7 (stable), Dart 3.13.5

```bash
git clone https://github.com/goyush-garayev/CS310-Pathfolio.git
cd CS310-Pathfolio
flutter pub get
flutter run
```

Run it on an Android emulator or an iOS simulator (portrait). It also runs in Chrome: `flutter run -d chrome`.

## Data source setup (Firebase)

The app is already connected to our Firebase project (`pathfolio-9ddfa`), so **no extra setup is needed to run it**.

- `lib/firebase_options.dart` holds the Firebase settings for Android and Web. These are public client settings, not secret keys; the data is protected by Firestore security rules.
- No private API keys or service account files are in this repository.

What we use in Firebase:

| Service | Used for |
|---|---|
| Authentication | Email/password login and sign up (also guest and Google login) |
| Cloud Firestore | Each user's trips: `users/{userId}/trips/{tripId}` |
| AI Logic (Gemini Developer API) | Making trip plans, regenerating a day, translating a trip |

Firestore security rules (each user can only read and write their own data):

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

**If you use your own Firebase project instead:** turn on Email/Password (and Anonymous) sign-in, create a Firestore database with the rules above, turn on AI Logic with the Gemini Developer API, then run `flutterfire configure` to replace `lib/firebase_options.dart`.

**Note about Gemini:** the free Gemini tier has a daily limit per model. The app automatically tries backup models, and shows a clear message if all of them are over the limit (the limit resets every day).

## Other data sources (REST APIs, no keys needed)
- **Open-Meteo**: weather forecast for trip days (`lib/services/weather_service.dart`)
- **ExchangeRate-API (open access)**: daily currency rates (`lib/data/settings_store.dart`)

Both use the `http` package with status code checks and timeouts.

## Saved on the phone (Shared Preferences)
Theme (light / dark / system), currency, language, and the last exchange rates.

## Project structure
```
lib/
  main.dart            app start, Firebase setup, Provider, routes
  models/              Trip, TripDay, Activity, DayWeather, City, PlanRequest (toMap / fromMap)
  services/            AuthService, GeminiService, WeatherService, ConnectivityService
  data/                TripStore (Firestore + Provider), SettingsStore, PlanDraft, fixed content
  l10n/                English, Turkish and Russian texts
  screens/             auth, main (Home, Trips, Account), plan, trip
  widgets/             reusable widgets
  utils/               colors, text styles, spacing, theme, routes, validators, currency
```

## Test
```bash
flutter analyze
flutter test
```
