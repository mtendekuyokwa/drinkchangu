import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../constants/endpoints.dart';
import '../models/app_notification.dart';

class NotificationsApi {
  const NotificationsApi(this._client);

  final ApiClient _client;

  Future<ApiResult<NotificationPage>> page() async =>
      (await _client.get(Endpoints.myNotifications))
          .parse((d) => NotificationPage.fromJson(d! as Map));

  /// Marks [ids] read, or everything when null.
  Future<ApiResult<void>> markRead([List<String>? ids]) async =>
      (await _client.post('${Endpoints.myNotifications}/read', {
        'ids': ?ids,
      })).done;
}
