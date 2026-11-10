import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../constants/endpoints.dart';
import '../models/checkin_sheet.dart';

class CheckinApi {
  const CheckinApi(this._client);

  final ApiClient _client;

  Future<ApiResult<CheckinSheet>> sheet(String poolId) async =>
      (await _client.get('${Endpoints.pool(poolId)}/checkin'))
          .parse((d) => CheckinSheet.fromJson(d! as Map));

  Future<ApiResult<void>> submit(
    String poolId,
    List<({String userId, bool came, int? stars})> reports,
  ) async => (await _client.put('${Endpoints.pool(poolId)}/checkin', {
    'reports': [
      for (final r in reports)
        {'userId': r.userId, 'came': r.came, 'stars': ?r.stars},
    ],
  })).done;
}
