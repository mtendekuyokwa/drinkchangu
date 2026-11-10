import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../constants/endpoints.dart';
import '../models/till.dart';

/// What the host decides when someone's missing.
enum TillOption { split, wait, swap, stop }

class TillApi {
  const TillApi(this._client);

  final ApiClient _client;

  String _till(String poolId) => '${Endpoints.pool(poolId)}/till';
  static Till _parse(Object? d) => Till.fromJson(d! as Map);

  Future<ApiResult<Till>> get(String poolId) async =>
      (await _client.get(_till(poolId))).parse(_parse);

  Future<ApiResult<Till>> arrive(String poolId) async =>
      (await _client.post('${_till(poolId)}/arrive')).parse(_parse);

  Future<ApiResult<Till>> setPrice(String poolId, int tillPriceMwk) async =>
      (await _client.put('${_till(poolId)}/price', {
        'tillPriceMwk': tillPriceMwk,
      })).parse(_parse);

  Future<ApiResult<Till>> resolve(
    String poolId,
    TillOption option, {
    String? venuePriceId,
  }) async => (await _client.post('${_till(poolId)}/resolve', {
    'option': option.name.toUpperCase(),
    'venuePriceId': ?venuePriceId,
  })).parse(_parse);

  Future<ApiResult<Till>> paid(String poolId) async =>
      (await _client.post('${_till(poolId)}/paid')).parse(_parse);
}
