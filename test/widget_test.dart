import 'package:flutter_test/flutter_test.dart';
import 'package:pathfolio/models/activity.dart';
import 'package:pathfolio/models/trip.dart';
import 'package:pathfolio/utils/validators.dart';

void main() {
  test('Email validator', () {
    expect(Validators.email(''), isNotNull);
    expect(Validators.email('abc'), isNotNull);
    expect(Validators.email('name@mail.com'), isNull);
  });

  test('Time validator', () {
    expect(Validators.time('25:00'), isNotNull);
    expect(Validators.time('14:30'), isNull);
  });

  test('Trip can be saved and loaded (Firestore map)', () {
    final trip = Trip(
      id: 't1',
      city: 'Istanbul',
      country: 'Türkiye',
      dateRange: '12–15 Nov',
      pace: 'Balanced',
      days: [
        TripDay(label: 'Thu 12 Nov', activities: [
          const Activity(
              id: 'a1',
              name: 'Hagia Sophia',
              category: 'Landmark',
              time: '09:00',
              durationHours: 2,
              cost: 25),
        ]),
      ],
    );
    final copy = Trip.fromMap('t1', trip.toMap());
    expect(copy.city, 'Istanbul');
    expect(copy.days.first.activities.first.name, 'Hagia Sophia');
    expect(copy.totalCost, 25);
  });
}
