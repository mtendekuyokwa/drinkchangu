import '../common/models/drink_category.dart';

/// Image assets. Drinks are the hand-drawn glasses from the designs.
class AppImages {
  static const String logo = 'assets/brand/logo.svg';

  /// The small glass for a category, as on the drink pickers.
  static String drinkIcon(DrinkCategory category) =>
      'assets/drinks/${category.assetName}.svg';

  /// The big glass that breaks out of a pool card. Categories without their
  /// own drawing reuse the small one.
  static String drinkHero(DrinkCategory category) => switch (category) {
    DrinkCategory.gin => 'assets/drinks/hero_gin.svg',
    DrinkCategory.beer => 'assets/drinks/hero_beer.svg',
    DrinkCategory.whisky => 'assets/drinks/hero_whisky.svg',
    _ => drinkIcon(category),
  };

  static const String ginFull = 'assets/drinks/hero_gin_full.svg';
}
