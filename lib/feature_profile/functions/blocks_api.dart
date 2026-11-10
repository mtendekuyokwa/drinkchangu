import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../common/models/person.dart';
import '../../constants/endpoints.dart';

class BlocksApi {
  const BlocksApi(this._client);

  final ApiClient _client;

  Future<ApiResult<List<Person>>> list() async => (await _client.get(
    Endpoints.myBlocks,
  )).parse((d) => [for (final p in d! as List) Person.fromJson(p as Map)]);

  Future<ApiResult<void>> unblock(String userId) async =>
      (await _client.delete('${Endpoints.user(userId)}/block')).done;
}

/// `DELETE /v1/me` with the typed confirmation.
Future<ApiResult<void>> deleteAccount(ApiClient client) async =>
    (await client.delete(Endpoints.me, {'confirm': 'DELETE'})).done;
