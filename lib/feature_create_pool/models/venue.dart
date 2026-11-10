import '../../common/models/drink_category.dart';

/// A bar, shop or lodge with its listed prices (`toVenue` on the server).
class Venue {
  const Venue({
    required this.id,
    required this.name,
    required this.type,
    required this.prices,
    this.area,
    this.distanceKm,
    this.verified = false,
  });

  factory Venue.fromJson(Map json) {
    final venue = Venue(
      id: json['id'] as String,
      name: json['name'] as String,
      type: json['type'] as String,
      area: json['area'] as String?,
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      verified: json['verified'] == true,
      prices: const [],
    );
    return venue.withPrices([
      for (final p in json['prices'] as List? ?? const [])
        VenuePrice.fromJson(p as Map, venue),
    ]);
  }

  final String id;
  final String name;

  /// BAR, SHOP or LODGE.
  final String type;
  final String? area;
  final double? distanceKm;
  final bool verified;
  final List<VenuePrice> prices;

  String get typeLabel => switch (type) {
    'SHOP' => 'Shop',
    'LODGE' => 'Lodge',
    _ => 'Bar',
  };

  /// Somewhere to sit and drink (shops are only for buying).
  bool get canDrinkHere => type != 'SHOP';

  Venue withPrices(List<VenuePrice> prices) => Venue(
    id: id,
    name: name,
    type: type,
    area: area,
    distanceKm: distanceKm,
    verified: verified,
    prices: prices,
  );
}

/// One drink at one venue, at a price people have reported.
class VenuePrice {
  const VenuePrice({
    required this.id,
    required this.drinkName,
    required this.category,
    required this.sizeMl,
    required this.priceMwk,
    required this.verified,
    required this.venueId,
    required this.venueName,
  });

  factory VenuePrice.fromJson(Map json, Venue venue) => VenuePrice(
    id: json['id'] as String,
    drinkName: json['drinkName'] as String,
    category: DrinkCategory.fromWire(json['category']),
    sizeMl: (json['sizeMl'] as num).toInt(),
    priceMwk: (json['priceMwk'] as num).toInt(),
    verified: json['verified'] == true,
    venueId: venue.id,
    venueName: venue.name,
  );

  final String id;
  final String drinkName;
  final DrinkCategory category;
  final int sizeMl;
  final int priceMwk;

  /// A second person has confirmed this price.
  final bool verified;
  final String venueId;
  final String venueName;
}
