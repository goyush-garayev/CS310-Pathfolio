/// A city shown on the Home screen as an idea card.
class City {
  final String name;
  final String country;
  final String imageUrl; // network image

  /// false = shown on Home, but plans can't be made for it yet
  final bool available;

  const City({
    required this.name,
    required this.country,
    required this.imageUrl,
    this.available = false,
  });

  /// "Istanbul, Türkiye"
  String get fullName => '$name, $country';
}
