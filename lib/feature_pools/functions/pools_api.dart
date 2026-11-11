import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../common/models/drink_category.dart';
import '../../constants/endpoints.dart';
import '../models/my_pools.dart';
import '../models/pool_card.dart';
import '../models/pool_detail.dart';

/// Pool routes: the deck, details, joining and leaving.
class PoolsApi {
  const PoolsApi(this._client);

  final ApiClient _client;

  Future<ApiResult<List<PoolCard>>> feed({
    required double lat,
    required double lng,
    required double radiusKm,
    Set<DrinkCategory> categories = const {},
  }) async {
    final query = {
      'lat': '$lat',
      'lng': '$lng',
      'radiusKm': '$radiusKm',
      if (categories.isNotEmpty)
        'categories': categories.map((c) => c.wire).join(','),
    };
    final path = Uri(
      path: Endpoints.poolFeed,
      queryParameters: query,
    ).toString();
    return (await _client.get(path)).parse(
      (d) => [for (final card in d! as List) PoolCard.fromJson(card as Map)],
    );
  }

  Future<ApiResult<PoolDetail>> create(Map<String, dynamic> body) async =>
      (await _client.post(Endpoints.pools, body)).parse(_detail);

  /// The pool behind a share link.
  Future<ApiResult<PoolDetail>> byCode(String code) async => (await _client.get(
    '${Endpoints.poolsByCode}/${Uri.encodeComponent(code)}',
  )).parse(_detail);

  Future<ApiResult<PoolDetail>> detail(String id) async =>
      (await _client.get(Endpoints.pool(id))).parse(_detail);

  Future<ApiResult<PoolDetail>> join(
    String id,
    int pledgeMwk, {
    String? shareCode,
  }) async => (await _client.post('${Endpoints.pool(id)}/join', {
    'pledgeMwk': pledgeMwk,
    'shareCode': ?shareCode,
  })).parse(_detail);

  Future<ApiResult<void>> skip(String id) async =>
      (await _client.post('${Endpoints.pool(id)}/skip')).done;

  Future<ApiResult<PoolDetail>> changePledge(String id, int pledgeMwk) async =>
      (await _client.patch('${Endpoints.pool(id)}/pledge', {
        'pledgeMwk': pledgeMwk,
      })).parse(_detail);

  Future<ApiResult<void>> leave(String id) async =>
      (await _client.post('${Endpoints.pool(id)}/leave')).done;

  Future<ApiResult<PoolDetail>> stop(String id, {String? reason}) async =>
      (await _client.post('${Endpoints.pool(id)}/stop', {
        'reason': ?reason,
      })).parse(_detail);

  Future<ApiResult<MyPools>> mine() async =>
      (await _client.get(Endpoints.myPools))
          .parse((d) => MyPools.fromJson(d! as Map));

  static PoolDetail _detail(Object? d) => PoolDetail.fromJson(d! as Map);
}
