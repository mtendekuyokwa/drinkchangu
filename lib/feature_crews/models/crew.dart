import '../../common/models/person.dart';
import '../../common/models/rating.dart';
import '../../feature_pools/models/pool_card.dart';

/// A saved group of friends (`GET /v1/me/crews`).
class Crew {
  const Crew({
    required this.id,
    required this.name,
    required this.isOwner,
    required this.members,
    this.rating,
    this.lastOutAt,
  });

  factory Crew.fromJson(Map json) => Crew(
    id: json['id'] as String,
    name: json['name'] as String,
    isOwner: json['isOwner'] == true,
    members: [
      for (final m in json['members'] as List) Person.fromJson(m as Map),
    ],
    rating: json['rating'] == null ? null : Rating.fromJson(json['rating']),
    lastOutAt: json['lastOutAt'] == null
        ? null
        : DateTime.parse(json['lastOutAt'] as String),
  );

  final String id;
  final String name;
  final bool isOwner;
  final List<Person> members;
  final Rating? rating;
  final DateTime? lastOutAt;
}

/// Someone you've been in a pool with, or a crewmate.
class Friend {
  const Friend({
    required this.person,
    required this.poolsTogether,
    this.lastTogetherAt,
  });

  factory Friend.fromJson(Map json) => Friend(
    person: Person.fromJson(json),
    poolsTogether: (json['poolsTogether'] as num?)?.toInt() ?? 0,
    lastTogetherAt: json['lastTogetherAt'] == null
        ? null
        : DateTime.parse(json['lastTogetherAt'] as String),
  );

  final Person person;
  final int poolsTogether;
  final DateTime? lastTogetherAt;
}

/// A pool someone invited you to.
class Invite {
  const Invite({required this.card, required this.invitedBy});

  factory Invite.fromJson(Map json) => Invite(
    card: PoolCard.fromJson(json['pool'] as Map? ?? json),
    invitedBy: json['invitedBy'] == null
        ? null
        : Person.fromJson(json['invitedBy'] as Map),
  );

  final PoolCard card;
  final Person? invitedBy;
}
