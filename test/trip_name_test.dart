import 'package:flutter_test/flutter_test.dart';
import 'package:pathfolio/models/trip.dart';
import 'package:pathfolio/utils/validators.dart';

void main() {
  test('Trip name can not be empty or longer than 40 letters', () {
    expect(Validators.tripName(''), isNotNull);
    expect(Validators.tripName('   '), isNotNull);
    expect(Validators.tripName('a' * 41), isNotNull);
    expect(Validators.tripName('a' * 40), isNull);
    expect(Validators.tripName('Istanbul with friends'), isNull);
  });

  test('Old trip without a title shows the city name', () {
    final trip = Trip.fromMap('t1', {'city': 'Istanbul'});

    expect(trip.title, '');
    expect(trip.displayTitle, 'Istanbul');
    expect(trip.days, isEmpty);
  });
}
