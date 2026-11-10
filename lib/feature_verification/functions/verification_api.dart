import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../constants/endpoints.dart';
import '../models/verification_state.dart';

class VerificationApi {
  const VerificationApi(this._client);

  final ApiClient _client;

  Future<ApiResult<VerificationState>> status() async =>
      (await _client.get(Endpoints.myVerification))
          .parse((d) => VerificationState.fromJson(d! as Map));

  /// Two upload links, good for 15 minutes. Three tries a week.
  Future<ApiResult<UploadLinks>> start() async =>
      (await _client.post(Endpoints.myVerification))
          .parse((d) => UploadLinks.fromJson(d! as Map));

  Future<ApiResult<VerificationState>> submit(
    String requestId,
    DateTime selfieTakenAt,
  ) async => (await _client.post(
    '${Endpoints.myVerification}/$requestId/submit',
    {'selfieTakenAt': selfieTakenAt.toUtc().toIso8601String()},
  )).parse((d) => VerificationState.fromJson(d! as Map));
}
