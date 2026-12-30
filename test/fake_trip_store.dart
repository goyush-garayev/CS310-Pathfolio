import 'package:flutter/foundation.dart';
import 'package:pathfolio/data/trip_store.dart';
import 'package:pathfolio/models/trip.dart';

/// A TripStore without Firebase, only for widget tests.
class FakeTripStore extends ChangeNotifier implements TripStore {
  FakeTripStore({
    this.trips = const [],
    this.loading = false,
    this.error,
    this.saveError,
  });

  @override
  final List<Trip> trips;

  @override
  final bool loading;

  @override
  String? error;

  @override
  String? saveError;

  int retryCount = 0;

  @override
  void retry() => retryCount++;

  // Everything else is not needed in the tests
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}
