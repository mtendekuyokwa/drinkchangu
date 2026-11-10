import 'package:flutter/foundation.dart';

import '../../common/functions/api_client.dart';
import '../functions/notifications_api.dart';
import '../models/app_notification.dart';

class NotificationsProvider extends ChangeNotifier {
  NotificationsProvider({required ApiClient api})
    : _api = NotificationsApi(api);

  final NotificationsApi _api;
  NotificationPage? _page;
  String? _error;

  NotificationPage? get page => _page;
  int get unread => _page?.unread ?? 0;
  String? get error => _error;

  Future<void> load() async {
    final result = await _api.page();
    if (result.ok) {
      _page = result.value;
      _error = null;
    } else {
      _error = result.message;
    }
    notifyListeners();
  }

  Future<void> markAllRead() async {
    final result = await _api.markRead();
    if (result.ok) await load();
  }

  Future<void> markRead(AppNotification n) async {
    if (n.read) return;
    final result = await _api.markRead([n.id]);
    if (result.ok) await load();
  }
}
