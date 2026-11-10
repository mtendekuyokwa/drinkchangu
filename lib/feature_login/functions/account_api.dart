import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../common/models/me.dart';
import '../../constants/endpoints.dart';

/// The signed-in user's own account.
class AccountApi {
  const AccountApi(this._client);

  final ApiClient _client;

  /// Creates the account on the first call after sign-in.
  Future<ApiResult<Me>> me() async =>
      (await _client.get(Endpoints.me)).parse((d) => Me.fromJson(d! as Map));

  Future<ApiResult<Me>> update(Map<String, dynamic> changes) async =>
      (await _client.patch(
        Endpoints.me,
        changes,
      )).parse((d) => Me.fromJson(d! as Map));
}
