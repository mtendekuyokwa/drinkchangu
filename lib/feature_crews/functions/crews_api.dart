import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../common/models/person.dart';
import '../../constants/endpoints.dart';
import '../models/crew.dart';

class CrewsApi {
  const CrewsApi(this._client);

  final ApiClient _client;

  Future<ApiResult<List<Crew>>> mine() async =>
      (await _client.get(Endpoints.myCrews))
          .parse((d) => [for (final c in d! as List) Crew.fromJson(c as Map)]);

  Future<ApiResult<List<Friend>>> friends() async => (await _client.get(
    Endpoints.myFriends,
  )).parse((d) => [for (final f in d! as List) Friend.fromJson(f as Map)]);

  Future<ApiResult<void>> create(String name, List<String> memberIds) async =>
      (await _client.post(Endpoints.crews, {
        'name': name,
        'memberIds': memberIds,
      })).done;

  Future<ApiResult<void>> leave(String crewId) async =>
      (await _client.post('${Endpoints.crew(crewId)}/leave')).done;

  Future<ApiResult<void>> delete(String crewId) async =>
      (await _client.delete(Endpoints.crew(crewId))).done;

  /// Eligible when everyone who came rated each other 4+.
  Future<ApiResult<({bool eligible, List<Person> people})>> drinkAgain(
    String poolId,
  ) async =>
      (await _client.get('${Endpoints.pool(poolId)}/drink-again')).parse((d) {
        final json = d! as Map;
        return (
          eligible: json['eligible'] == true,
          people: [
            for (final p in json['people'] as List) Person.fromJson(p as Map),
          ],
        );
      });

  Future<ApiResult<void>> saveFromPool(String poolId, String name) async =>
      (await _client.post('${Endpoints.pool(poolId)}/save-crew', {
        'name': name,
      })).done;

  Future<ApiResult<List<Invite>>> invites() async => (await _client.get(
    Endpoints.myInvites,
  )).parse((d) => [for (final i in d! as List) Invite.fromJson(i as Map)]);

  Future<ApiResult<void>> invite(String poolId, List<String> userIds) async =>
      (await _client.post('${Endpoints.pool(poolId)}/invites', {
        'userIds': userIds,
      })).done;

  Future<ApiResult<void>> declineInvite(String poolId) async =>
      (await _client.post('${Endpoints.pool(poolId)}/invites/decline')).done;
}
