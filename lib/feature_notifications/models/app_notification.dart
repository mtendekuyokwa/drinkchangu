/// One item in the Alerts tab.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.read,
    required this.createdAt,
    this.poolId,
    this.partyId,
  });

  factory AppNotification.fromJson(Map json) => AppNotification(
    id: json['id'] as String,
    type: json['type'] as String,
    title: json['title'] as String,
    body: (json['body'] as String?) ?? '',
    read: json['read'] == true,
    createdAt: DateTime.parse(json['createdAt'] as String),
    poolId: json['poolId'] as String?,
    partyId: json['partyId'] as String?,
  );

  final String id;

  /// POOL_JOINED, POOL_FUNDED, DRINK_ALERT, VERIFICATION_RESULT, …
  final String type;
  final String title;
  final String body;
  final bool read;
  final DateTime createdAt;
  final String? poolId;
  final String? partyId;

  bool get isDrinkAlert => type == 'DRINK_ALERT';
}

class NotificationPage {
  const NotificationPage({
    required this.items,
    required this.unread,
    required this.alertsToday,
    required this.alertLimit,
  });

  factory NotificationPage.fromJson(Map json) {
    final alerts = json['drinkAlerts'] as Map? ?? const {};
    return NotificationPage(
      items: [
        for (final n in json['items'] as List)
          AppNotification.fromJson(n as Map),
      ],
      unread: (json['unread'] as num?)?.toInt() ?? 0,
      alertsToday: (alerts['today'] as num?)?.toInt() ?? 0,
      alertLimit: (alerts['limit'] as num?)?.toInt() ?? 3,
    );
  }

  final List<AppNotification> items;
  final int unread;
  final int alertsToday;
  final int alertLimit;
}
