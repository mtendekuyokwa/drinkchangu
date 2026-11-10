/// A venue as pools show it: where to buy, or where to meet.
class Place {
  const Place({
    required this.id,
    required this.name,
    required this.type,
    this.area,
  });

  factory Place.fromJson(Map json) => Place(
    id: json['id'] as String,
    name: json['name'] as String,
    type: (json['type'] as String?) ?? 'BAR',
    area: json['area'] as String?,
  );

  final String id;
  final String name;

  /// BAR, SHOP or LODGE.
  final String type;
  final String? area;

  bool get isShop => type == 'SHOP';
}
