import 'package:flutter/foundation.dart';

import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../common/models/drink_category.dart';
import '../../constants/strings.dart';
import '../../feature_onboarding/functions/current_location.dart';
import '../../feature_pools/functions/pools_api.dart';
import '../../feature_pools/models/pool_detail.dart';
import '../functions/venues_api.dart';
import '../models/pool_draft.dart';
import '../models/venue.dart';

/// Setting up a new pool: pick a listed price, where to drink, when, how
/// many people and your own share. Checks the server's rules before posting.
class CreatePoolProvider extends ChangeNotifier {
  CreatePoolProvider({
    required ApiClient api,
    required this.locate,
    this.savedLocation,
    DrinkCategory? wanted,
    String? crewId,
    DateTime Function()? clock,
  }) : _venues = VenuesApi(api),
       _pools = PoolsApi(api),
       _now = clock ?? DateTime.now {
    draft
      ..wanted = wanted
      ..crewId = crewId;
  }

  static const int step = 500;
  static const int minPeople = 2;
  static const int maxPeople = 20;

  final VenuesApi _venues;
  final PoolsApi _pools;
  final Future<LocationResult> Function() locate;
  final ({double lat, double lng})? savedLocation;
  final DateTime Function() _now;
  final PoolDraft draft = PoolDraft();

  List<Venue> _nearby = const [];
  bool _loading = false;
  bool _posting = false;
  String? _error;

  List<Venue> get nearby => _nearby;
  List<Venue> get drinkVenues => [
    for (final v in _nearby)
      if (v.canDrinkHere) v,
  ];
  bool get loading => _loading;
  bool get posting => _posting;
  String? get error => _error;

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
    final result = await _venues.nearby(lat: at.lat, lng: at.lng);
    _loading = false;
    if (!result.ok) {
      _error = result.message;
    } else {
      _nearby = result.value!;
      _pickDefaults();
    }
    notifyListeners();
  }

  void _pickDefaults() {
    final prices = [for (final v in _nearby) ...v.prices];
    if (prices.isEmpty) {
      _error = Strings.noVenuesNearby;
      return;
    }
    final wanted = draft.wanted;
    setPrice(
      prices.firstWhere(
        (p) => wanted == null || p.category == wanted,
        orElse: () => prices.first,
      ),
    );
    draft.meetupAt ??= defaultTime(_now());
  }

  /// Tonight at 8, or an hour from now (on the half hour) when it's late.
  static DateTime defaultTime(DateTime now) {
    final eight = DateTime(now.year, now.month, now.day, 20);
    if (eight.difference(now) >= const Duration(minutes: 30)) return eight;
    return inAboutAnHour(now);
  }

  static DateTime inAboutAnHour(DateTime now) {
    final soon = now.add(const Duration(hours: 1));
    final half = DateTime(
      soon.year,
      soon.month,
      soon.day,
      soon.hour,
      soon.minute < 30 ? 30 : 0,
    );
    return soon.minute < 30 ? half : half.add(const Duration(hours: 1));
  }

  void setPrice(VenuePrice price) {
    draft.price = price;
    draft.pledgeMwk = evenShare;
    notifyListeners();
  }

  int get evenShare {
    final price = draft.price?.priceMwk ?? 0;
    final share = (price / draft.maxPeople / step).ceil() * step;
    return share.clamp(step, price < step ? step : price);
  }

  void setMeet(MeetKind kind) {
    draft.meet = kind;
    if (kind == MeetKind.venue &&
        draft.meetVenue == null &&
        drinkVenues.isNotEmpty) {
      draft.meetVenue = drinkVenues.first;
    }
    notifyListeners();
  }

  void setMeetVenue(Venue venue) {
    draft.meetVenue = venue;
    draft.meet = MeetKind.venue;
    notifyListeners();
  }

  void setAddress(String address) {
    draft.address = address;
    notifyListeners();
  }

  void setTime(DateTime at) {
    draft.meetupAt = at;
    notifyListeners();
  }

  void setMaxPeople(int people) {
    final keepEven = draft.pledgeMwk == evenShare;
    draft.maxPeople = people.clamp(minPeople, maxPeople);
    if (keepEven) draft.pledgeMwk = evenShare;
    notifyListeners();
  }

  void setPledge(int pledge) {
    final price = draft.price?.priceMwk ?? step;
    draft.pledgeMwk = pledge.clamp(step, price);
    notifyListeners();
  }

  void setVerifiedOnly(bool on) {
    draft.verifiedOnly = on;
    notifyListeners();
  }

  /// What's wrong with the draft, in the server's words, or null.
  String? get problem {
    final price = draft.price;
    if (price == null) return Strings.pickDrink;
    final at = draft.meetupAt;
    if (at == null) return Strings.meetupTooSoon;
    final lead = at.difference(_now());
    if (lead < const Duration(minutes: 15)) return Strings.meetupTooSoon;
    if (lead > const Duration(days: 3)) return Strings.meetupTooFar;
    if (draft.pledgeMwk <= 0 || draft.pledgeMwk > price.priceMwk) {
      return Strings.pledgeTooHigh;
    }
    if (draft.meet == MeetKind.venue && draft.meetVenue == null) {
      return Strings.needVenue;
    }
    if (draft.meet == MeetKind.private && draft.address.trim().length < 5) {
      return Strings.needAddress;
    }
    return null;
  }

  Future<ApiResult<PoolDetail>> post() async {
    final problem = this.problem;
    if (problem != null) return ApiResult.failed(problem, 'VALIDATION_FAILED');
    _posting = true;
    notifyListeners();
    final result = await _pools.create(draft.toJson());
    _posting = false;
    notifyListeners();
    return result;
  }
}
