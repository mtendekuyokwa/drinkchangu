import 'package:flutter/foundation.dart';

import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../common/models/drink_category.dart';
import '../../feature_onboarding/functions/current_location.dart';
import '../../feature_pools/functions/pools_api.dart';
import '../../feature_pools/models/pool_card.dart';
import '../../feature_pools/models/pool_detail.dart';
import '../models/mood.dart';

/// The swipe deck: pools nearby, best first, narrowed to the current
/// [mood]. The whole feed is kept so the Mood screen can count pools per
/// drink. Swiping takes the top card off; a cancelled join puts it back.
class DiscoverProvider extends ChangeNotifier {
  DiscoverProvider({
    required ApiClient api,
    required this.locate,
    this.savedLocation,
    this.radiusKm = 5,
    DateTime Function()? clock,
  }) : _pools = PoolsApi(api),
       _now = clock ?? DateTime.now;

  final PoolsApi _pools;
  final Future<LocationResult> Function() locate;
  final DateTime Function() _now;

  /// Where the account was last seen, for when GPS can't answer.
  final ({double lat, double lng})? savedLocation;
  final double radiusKm;

  List<PoolCard> _all = const [];
  final Set<String> _gone = {};
  int _total = 0;
  bool _loading = false;
  bool _loaded = false;
  String? _error;
  Mood _mood = const Mood();

  /// Cards still to swipe, in the server's order.
  List<PoolCard> get deck => [
    for (final c in _all)
      if (!_gone.contains(c.id) && _mood.matches(c, _now())) c,
  ];

  /// Every pool nearby, before the mood filter.
  List<PoolCard> get all => _all;

  /// How many cards this deck started with, for "3 of 12".
  int get total => _total;

  /// 1-based position of the top card.
  int get position => _total - deck.length + 1;
  bool get loading => _loading;
  bool get loaded => _loaded;
  String? get error => _error;
  Mood get mood => _mood;

  /// Pools nearby for [category] at [when], for the Mood screen.
  int countFor(DrinkCategory category, MoodWhen when) => _all
      .where(
        (c) => c.category == category && Mood(when: when).matches(c, _now()),
      )
      .length;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    final located = await locate();
    final at = located.at ?? savedLocation;
    if (at == null) {
      _loading = false;
      _error = located.error;
      notifyListeners();
      return;
    }
    final result = await _pools.feed(
      lat: at.lat,
      lng: at.lng,
      radiusKm: radiusKm,
    );
    _loading = false;
    if (result.ok) {
      _all = result.value!;
      _gone.clear();
      _loaded = true;
      _total = deck.length;
    } else {
      _error = result.message;
    }
    notifyListeners();
  }

  /// "I'm in the mood for…": narrows the deck and starts it over.
  void setMood(Mood mood) {
    _mood = mood;
    _gone.clear();
    _total = deck.length;
    notifyListeners();
  }

  /// Swiped left: hidden for six hours.
  void skip(PoolCard card) {
    _gone.add(card.id);
    notifyListeners();
    _pools.skip(card.id);
  }

  /// Swiped right: off the deck while the join sheet is open.
  void take(PoolCard card) {
    _gone.add(card.id);
    notifyListeners();
  }

  /// The join was cancelled: back on top.
  void putBack(PoolCard card) {
    _gone.remove(card.id);
    notifyListeners();
  }

  Future<ApiResult<PoolDetail>> join(PoolCard card, int pledgeMwk) =>
      _pools.join(card.id, pledgeMwk);
}
