import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../common/models/me.dart';
import '../../constants/endpoints.dart';
import '../models/onboarding_draft.dart';

class OnboardingApi {
  const OnboardingApi(this._client);

  final ApiClient _client;

  /// Saves the answers and unlocks the app. Answers the updated account.
  Future<ApiResult<Me>> finish(
    OnboardingDraft draft,
    ({double lat, double lng}) at,
  ) async {
    final response = await _client.put(Endpoints.onboarding, {
      ...draft.toJson(),
      'location': {'lat': at.lat, 'lng': at.lng},
    });
    return response.parse((d) => Me.fromJson(d! as Map));
  }
}
