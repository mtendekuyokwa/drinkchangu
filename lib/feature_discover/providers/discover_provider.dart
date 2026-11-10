import 'package:flutter/foundation.dart';

import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../common/models/drink_category.dart';
import '../../feature_onboarding/functions/current_location.dart';
import '../../feature_pools/functions/pools_api.dart';
import '../../feature_pools/models/pool_card.dart';
import '../../feature_pools/models/pool_detail.dart';

/// The swipe deck: pools nearby, best first. Swiping takes the top card
/// off; a cancelled join puts it back.
class DiscoverProvider extends ChangeNotifier {
  DiscoverProvider({
    required ApiClient api,
    required this.locate,
    this.savedLocation,
    this.radiusKm = 5,
  }) : _pools = PoolsApi(api);

  final PoolsApi _pools;
  final Future<LocationResult> Function() locate;

  /// Where the account was last seen, for when GPS can't answer.
  final ({double lat, double lng})? savedLocation;
  final double radiusKm;

  List<PoolCard> _deck = const [];
  int _total = 0;
  bool _loading = false;
  String? _error;
  Set<DrinkCategory> _mood = const {};

  List<PoolCard> get deck => _deck;

  /// How many cards the deck started with, for "3 of 12".
  int get total => _total;

  /// 1-based position of the top card.
  int get position => _total - _deck.length + 1;
  bool get loading => _loading;
  String? get error => _error;
  Set<DrinkCategory> get mood => _mood;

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
      categories: _mood,
    );
    _loading = false;
    if (result.ok) {
      _deck = result.value!;
      _total = _deck.length;
    } else {
      _error = result.message;
    }
    notifyListeners();
  }

  /// "I'm in the mood for…": only these drinks (empty for everything).
  Future<void> setMood(Set<DrinkCategory> mood) async {
    _mood = Set.unmodifiable(mood);
    await load();
  }

  /// Swiped left: hidden for six hours.
  void skip(PoolCard card) {
    _remove(card);
    _pools.skip(card.id);
  }

  /// Swiped right: off the deck while the join sheet is open.
  void take(PoolCard card) => _remove(card);

  /// The join was cancelled: back on top.
  void putBack(PoolCard card) {
    _deck = [card, ..._deck];
    notifyListeners();
  }

  Future<ApiResult<PoolDetail>> join(PoolCard card, int pledgeMwk) =>
      _pools.join(card.id, pledgeMwk);

  void _remove(PoolCard card) {
    _deck = [
      for (final c in _deck)
        if (c.id != card.id) c,
    ];
    notifyListeners();
  }
}
