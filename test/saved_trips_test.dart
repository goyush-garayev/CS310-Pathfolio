import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathfolio/data/trip_store.dart';
import 'package:pathfolio/screens/main/saved_trips_screen.dart';
import 'package:provider/provider.dart';
import 'fake_trip_store.dart';

/// Shows the Saved trips screen with a fake store (no Firebase).
Future<void> showSavedTrips(WidgetTester tester, FakeTripStore store) {
  return tester.pumpWidget(
    ChangeNotifierProvider<TripStore>.value(
      value: store,
      child: const MaterialApp(home: Scaffold(body: SavedTripsScreen())),
    ),
  );
}

void main() {
  testWidgets('Empty list shows No trips yet', (tester) async {
    await showSavedTrips(tester, FakeTripStore());

    expect(find.text('No trips yet'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('Loading error shows Try again, and it works', (tester) async {
    final store = FakeTripStore(error: 'no internet');
    await showSavedTrips(tester, store);

    expect(find.text('Could not load trips.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(store.retryCount, 1);
  });

  testWidgets('A save error is shown to the user', (tester) async {
    await showSavedTrips(tester, FakeTripStore(saveError: 'Not saved'));

    expect(find.text('Not saved'), findsOneWidget);
  });
}
