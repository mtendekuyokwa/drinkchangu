import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../constants/endpoints.dart';
import '../models/venue.dart';

class VenuesApi {
  const VenuesApi(this._client);

  final ApiClient _client;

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
