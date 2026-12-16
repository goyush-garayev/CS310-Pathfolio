import '../models/city.dart';

/// Fixed app content (allowed by Step 3): cities shown on Home,
/// preference chip names and activity categories.
/// User data (trips) is NOT here: it is loaded from Firestore.
class SampleData {
  SampleData._();

  static const List<City> cities = [
    City(
      name: 'Istanbul',
      country: 'Türkiye',
      imageUrl:
          'https://images.unsplash.com/photo-1524231757912-21f4fe3a7200?w=600',
      available: true, // first version: only Istanbul
    ),
    City(
      name: 'Lisbon',
      country: 'Portugal',
      imageUrl:
          'https://images.unsplash.com/photo-1585208798174-6cedd86e019a?w=600',
    ),
    City(
      name: 'Prague',
      country: 'Czechia',
      imageUrl:
          'https://images.unsplash.com/photo-1541849546-216549ae216d?w=600',
    ),
    City(
      name: 'Rome',
      country: 'Italy',
      imageUrl:
          'https://images.unsplash.com/photo-1552832230-c0197dd311b5?w=600',
    ),
  ];

  /// Cities that plans can be made for right now.
  static List<City> get availableCities =>
      cities.where((c) => c.available).toList();

  /// True if the typed destination is one of the available cities.
  static bool isAvailable(String destination) {
    final d = destination.toLowerCase();
    return availableCities.any((c) =>
        d.contains(c.name.toLowerCase()) ||
        // also accept the Turkish spelling
        (c.name == 'Istanbul' && d.contains('İstanbul'.toLowerCase())));
  }

  /// Preference groups shown on the Preferences screen.
  static const Map<String, List<String>> preferenceGroups = {
    'Interests': [
      'History',
      'Art & museums',
      'Nature',
      'Nightlife',
      'Photography',
      'Architecture',
      'Family friendly',
    ],
    'Adventure & sports': [
      'Hiking',
      'Scuba diving',
      'Skiing',
      'Surfing',
      'Swimming',
      'Climbing',
      'Running',
    ],
    'Food': [
      'Local cuisine',
      'Street food',
      'Cafés',
      'Fine dining',
      'Vegetarian',
    ],
    'Shopping': [
      'Markets',
      'Local crafts',
      'Malls',
      'Vintage',
    ],
    'Places to visit': [
      'Old town',
      'Parks',
      'Viewpoints',
      'Beaches & coast',
      'Zoos',
      'Amusement parks',
    ],
    'Relaxation & wellness': [
      'Spas',
      'Hot springs',
      'Meditation',
    ],
  };

  static const List<String> activityCategories = [
    'Landmark',
    'Food',
    'Museum',
    'Shopping',
    'Nature',
  ];
}
