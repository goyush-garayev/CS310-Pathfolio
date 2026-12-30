import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../l10n/strings.dart';
import '../models/activity.dart';
import '../models/trip.dart';

/// Keeps the user's trips in sync with Firestore.
///
/// Firestore path: users/{userId}/trips/{tripId}
/// Each trip is one document with its days and activities inside.
///
/// Screens get it with Provider (context.watch / context.read).
/// Every change is shown on screen right away, then saved to Firestore.
class TripStore extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  StreamSubscription<User?>? _authSub;

  List<Trip> _trips = [];
  bool _loading = true;
  String? _uid;
  String? error; // loading failed
  String? saveError; // the last change could not be saved

  TripStore() {
    // When the user logs in / out, load that user's trips
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onUser);
  }

  List<Trip> get trips => List.unmodifiable(_trips);
  bool get loading => _loading;

  /// The newest trip (shown on Home as "Continue your itinerary").
  Trip? get currentTrip => _trips.isEmpty ? null : _trips.first;

  Trip? findTrip(String id) {
    for (final t in _trips) {
      if (t.id == id) return t;
    }
    return null;
  }

  CollectionReference<Map<String, dynamic>>? get _col => _uid == null
      ? null
      : _db.collection('users').doc(_uid).collection('trips');

  void _onUser(User? user) {
    _sub?.cancel();
    _trips = [];
    _uid = user?.uid;
    error = null;
    saveError = null;
    if (user == null) {
      _loading = false;
      notifyListeners();
      return;
    }
    _loading = true;
    notifyListeners();
    _sub = _col!
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snap) {
      _trips = [for (final d in snap.docs) Trip.fromMap(d.id, d.data())];
      _loading = false;
      error = null;
      notifyListeners();
    }, onError: (Object e) {
      _loading = false;
      error = 'Could not load trips: $e';
      notifyListeners();
    });
  }

  /// New id for a trip, made by Firestore.
  String newTripId() => _col?.doc().id ?? 't${DateTime.now().millisecondsSinceEpoch}';

  // ---------------- Trips ----------------

  Future<void> addTrip(Trip trip) async {
    _trips.insert(0, trip);
    notifyListeners();
    await _save(trip);
  }

  Future<void> removeTrip(Trip trip) async {
    _trips.removeWhere((t) => t.id == trip.id);
    notifyListeners();
    try {
      await _col?.doc(trip.id).delete();
    } catch (_) {
      _saveFailed();
    }
  }

  /// Used by "Undo" after removing.
  Future<void> insertTrip(int index, Trip trip) async {
    _trips.insert(index.clamp(0, _trips.length), trip);
    notifyListeners();
    await _save(trip);
  }

  /// Deletes ALL trips of the signed-in user in Firestore.
  /// Returns null if it worked, or a message to show the user.
  Future<String?> deleteAllTrips() async {
    final col = _col;
    if (col == null) return null;
    var sent = false;
    try {
      final snapshot = await col.get().timeout(const Duration(seconds: 10));
      final batch = _db.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      sent = true;
      // Without internet Firestore waits, so we stop waiting after 10 seconds
      await batch.commit().timeout(const Duration(seconds: 10));
      _trips = [];
      notifyListeners();
      return null;
    } catch (e) {
      if (sent && e is TimeoutException) {
        // Already deleted on the phone, Firestore sends it later
        return t('Deleted on this phone. It will finish when you are online.');
      }
      return t('Could not delete your trips. Please try again.');
    }
  }

  /// Gives a trip a new name and saves it in Firestore.
  Future<void> renameTrip(String tripId, String newTitle) async {
    final trip = findTrip(tripId);
    if (trip == null) return;
    trip.title = newTitle.trim();
    await _changed(tripId);
  }

  /// Loads the trips again (used by the "Try again" button).
  void retry() => _onUser(FirebaseAuth.instance.currentUser);

  // ---------------- Activities ----------------
  // These use ids, so they still work after Firestore sends fresh data.

  TripDay? _day(String tripId, int dayIndex) {
    final t = findTrip(tripId);
    if (t == null || dayIndex < 0 || dayIndex >= t.days.length) return null;
    return t.days[dayIndex];
  }

  Future<void> removeActivity(
      String tripId, int dayIndex, String activityId) async {
    final day = _day(tripId, dayIndex);
    if (day == null) return;
    day.activities.removeWhere((a) => a.id == activityId);
    await _changed(tripId);
  }

  Future<void> insertActivity(
      String tripId, int dayIndex, int index, Activity activity) async {
    final day = _day(tripId, dayIndex);
    if (day == null) return;
    day.activities.insert(index.clamp(0, day.activities.length), activity);
    await _changed(tripId);
  }

  Future<void> addActivity(
      String tripId, int dayIndex, Activity activity) async {
    final day = _day(tripId, dayIndex);
    if (day == null) return;
    day.activities.add(activity);
    day.activities.sort((a, b) => a.time.compareTo(b.time));
    await _changed(tripId);
  }

  /// Moves an activity one step up (-1) or down (+1) in its day.
  Future<void> moveActivity(
      String tripId, int dayIndex, String activityId, int direction) async {
    final day = _day(tripId, dayIndex);
    if (day == null) return;
    final i = day.activities.indexWhere((a) => a.id == activityId);
    final j = i + direction;
    if (i < 0 || j < 0 || j >= day.activities.length) return;
    final a = day.activities.removeAt(i);
    day.activities.insert(j, a);
    await _changed(tripId);
  }

  /// Replaces all activities of one day (used by "Regenerate day").
  Future<void> replaceDay(
      String tripId, int dayIndex, List<Activity> activities) async {
    final day = _day(tripId, dayIndex);
    if (day == null) return;
    day.activities
      ..clear()
      ..addAll(activities);
    await _changed(tripId);
  }

  /// Saves a translation made by Gemini into the trip (and Firestore),
  /// so next time the trip opens in that language right away.
  Future<void> applyTranslation(String tripId, String code, String city,
      Map<String, Map<String, String>> texts) async {
    final trip = findTrip(tripId);
    if (trip == null) return;
    for (final day in trip.days) {
      for (var i = 0; i < day.activities.length; i++) {
        final a = day.activities[i];
        final tr = texts[a.id];
        if (tr != null) day.activities[i] = a.withTranslation(code, tr);
      }
    }
    if (city.isNotEmpty) trip.cityI18n[code] = city;
    await _changed(tripId);
  }

  // ---------------- Saving ----------------

  Future<void> _changed(String tripId) async {
    notifyListeners();
    final t = findTrip(tripId);
    if (t != null) await _save(t);
  }

  Future<void> _save(Trip trip) async {
    try {
      await _col?.doc(trip.id).set(trip.toMap());
      if (saveError != null) {
        saveError = null; // saving works again
        notifyListeners();
      }
    } catch (_) {
      _saveFailed();
    }
  }

  void _saveFailed() {
    saveError = t('Your last change could not be saved. Please try again.');
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _authSub?.cancel();
    super.dispose();
  }
}
