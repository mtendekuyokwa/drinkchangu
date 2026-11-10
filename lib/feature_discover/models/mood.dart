import '../../common/models/drink_category.dart';
import '../../feature_pools/models/pool_card.dart';

enum MoodWhen {
  /// Live parties and anything in the next two hours.
  now('Right now'),

  /// Before 4 AM.
  tonight('Tonight'),
  any('Any time');

  const MoodWhen(this.label);

  final String label;
}

/// What the user is in the mood for: drinks (none = all) and when.
class Mood {
  const Mood({this.drinks = const {}, this.when = MoodWhen.any});

  final Set<DrinkCategory> drinks;
  final MoodWhen when;

  bool get isEverything => drinks.isEmpty && when == MoodWhen.any;

  bool matches(PoolCard card, DateTime now) {
    if (drinks.isNotEmpty && !drinks.contains(card.category)) return false;
    final at = card.meetupAt.toLocal();
    return switch (when) {
      MoodWhen.any => true,
      MoodWhen.now =>
        card.isLive || at.isBefore(now.add(const Duration(hours: 2))),
      MoodWhen.tonight => card.isLive || at.isBefore(_endOfNight(now)),
    };
  }

  /// 4 AM after tonight.
  static DateTime _endOfNight(DateTime now) {
    final fourAm = DateTime(now.year, now.month, now.day, 4);
    return now.isBefore(fourAm) ? fourAm : fourAm.add(const Duration(days: 1));
  }
}
