/// The backend's `DrinkCategory` enum.
enum DrinkCategory {
  gin('GIN', 'Gin', 'gin'),
  whisky('WHISKY', 'Whisky', 'whisky'),
  beer('BEER', 'Beer', 'beer'),
  wine('WINE', 'Wine', 'wine'),
  vodka('VODKA', 'Vodka', 'vodka'),
  brandy('BRANDY', 'Brandy', 'brandy'),
  other('OTHER', 'Other', 'gin');

  const DrinkCategory(this.wire, this.label, this.assetName);

  /// The value the API sends and expects.
  final String wire;
  final String label;
  final String assetName;

  /// The six the pickers offer; `other` only comes from venues' price lists.
  static const List<DrinkCategory> pickable = [
    gin,
    whisky,
    beer,
    wine,
    vodka,
    brandy,
  ];

  static DrinkCategory fromWire(Object? value) => values.firstWhere(
    (c) => c.wire == value,
    orElse: () => DrinkCategory.other,
  );
}
