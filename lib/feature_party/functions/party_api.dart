import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../constants/endpoints.dart';
import '../models/party.dart';

class PartyApi {
  const PartyApi(this._client);

  final ApiClient _client;

  static Party _party(Object? d) => Party.fromJson(d! as Map);

  /// Host: the pool becomes round 1 of a live party.
  Future<ApiResult<Party>> start(String poolId) async =>
      (await _client.post('${Endpoints.pool(poolId)}/start')).parse(_party);

  Future<ApiResult<Party>> detail(String id) async =>
      (await _client.get(Endpoints.party(id))).parse(_party);

  Future<ApiResult<Party>> setOpenToJoin(String id, bool open) async =>
      (await _client.patch(Endpoints.party(id), {
        'openToJoin': open,
      })).parse(_party);

  /// Hosts post a round straight away; anyone else suggests one.
  Future<ApiResult<void>> round(
    String id, {
    required String venuePriceId,
    required int pledgeMwk,
    int maxPeople = 10,
  }) async => (await _client.post('${Endpoints.party(id)}/rounds', {
    'venuePriceId': venuePriceId,
    'pledgeMwk': pledgeMwk,
    'maxPeople': maxPeople,
  })).done;

  Future<ApiResult<void>> confirm(String id, String poolId) async =>
      (await _client.post('${Endpoints.party(id)}/rounds/$poolId/confirm'))
          .done;

  Future<ApiResult<void>> decline(String id, String poolId) async =>
      (await _client.delete('${Endpoints.party(id)}/rounds/$poolId')).done;

  Future<ApiResult<void>> end(String id) async =>
      (await _client.post('${Endpoints.party(id)}/end')).done;

  Future<ApiResult<void>> leave(String id) async =>
      (await _client.post('${Endpoints.party(id)}/leave')).done;
}
