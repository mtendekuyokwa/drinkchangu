import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../constants/endpoints.dart';

class SafetyApi {
  const SafetyApi(this._client);

  final ApiClient _client;

  Future<ApiResult<void>> report({
    required String userId,
    required String reason,
    String? poolId,
    String? note,
    bool block = false,
  }) async => (await _client.post(Endpoints.reports, {
    'userId': userId,
    'reason': reason,
    'poolId': ?poolId,
    if (note != null && note.isNotEmpty) 'note': note,
    'block': block,
  })).done;

  Future<ApiResult<void>> block(String userId) async =>
      (await _client.post('${Endpoints.user(userId)}/block')).done;
}
