import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../common/models/drink_category.dart';
import '../../constants/endpoints.dart';
import '../models/venue.dart';

class VenuesApi {
  const VenuesApi(this._client);

  final ApiClient _client;

  Future<ApiResult<Venue>> venue(String id) async =>
      (await _client.get(Endpoints.venue(id)))
          .parse((d) => Venue.fromJson(d! as Map));

  /// Adds a venue (unverified) with the prices you saw.
  Future<ApiResult<Venue>> create({
    required String name,
    required String type,
    required double lat,
    required double lng,
    String? area,
    List<PriceDraft> prices = const [],
  }) async => (await _client.post(Endpoints.venues, {
    'name': name,
    'type': type,
    'lat': lat,
    'lng': lng,
    if (area != null && area.isNotEmpty) 'area': area,
    'prices': [for (final p in prices) p.toJson()],
  })).parse((d) => Venue.fromJson(d! as Map));

  /// The same price confirms it; a new one replaces it, unverified.
  Future<ApiResult<void>> reportPrice(String venueId, PriceDraft price) async =>
      (await _client.post(
        '${Endpoints.venue(venueId)}/prices',
        price.toJson(),
      )).done;

  Future<ApiResult<void>> confirmPrice(String priceId) async =>
      (await _client.post('${Endpoints.venues}/prices/$priceId/confirm')).done;

  /// Venues with prices, closest first.
  Future<ApiResult<List<Venue>>> nearby({
    required double lat,
    required double lng,
    double radiusKm = 5,
  }) async {
    final path = Uri(
      path: Endpoints.venuesNearby,
      queryParameters: {'lat': '$lat', 'lng': '$lng', 'radiusKm': '$radiusKm'},
    ).toString();
    return (await _client.get(path))
        .parse((d) => [for (final v in d! as List) Venue.fromJson(v as Map)]);
  }
}

/// A price someone saw, before it's sent.
class PriceDraft {
  const PriceDraft({
    required this.drinkName,
    required this.category,
    required this.sizeMl,
    required this.priceMwk,
  });

  final String drinkName;
  final DrinkCategory category;
  final int sizeMl;
  final int priceMwk;

  Map<String, dynamic> toJson() => {
    'drinkName': drinkName,
    'category': category.wire,
    'sizeMl': sizeMl,
    'priceMwk': priceMwk,
  };
}
