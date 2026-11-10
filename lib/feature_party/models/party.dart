import '../../common/models/person.dart';
import '../../feature_pools/models/place.dart';
import '../../feature_pools/models/pool_card.dart';

/// A live party (`toPartyDetail`): where, who's here, and its rounds.
class Party {
  const Party({
    required this.id,
    required this.startedAt,
    required this.live,
    required this.openToJoin,
    required this.hereCount,
    required this.members,
    required this.rounds,
    this.venue,
    this.privateAddress,
    this.myRole,
  });

  factory Party.fromJson(Map json) {
    final venue = json['venue'] as Map?;
    final me = json['me'] as Map?;
    return Party(
      id: json['id'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String),
      live: json['live'] == true,
      openToJoin: json['openToJoin'] == true,
      venue: venue == null ? null : Place.fromJson(venue),
      privateAddress: json['privateAddress'] as String?,
      hereCount: (json['hereCount'] as num?)?.toInt() ?? 0,
      members: [
        for (final m in json['members'] as List)
          (person: Person.fromJson(m as Map), role: m['role'] as String),
      ],
      rounds: [
        for (final r in json['rounds'] as List) Round.fromJson(r as Map),
      ],
      myRole: me?['role'] as String?,
    );
  }

  final String id;
  final DateTime startedAt;
  final bool live;
  final bool openToJoin;
  final Place? venue;
  final String? privateAddress;
  final int hereCount;
  final List<({Person person, String role})> members;
  final List<Round> rounds;

  /// HOST, COHOST or MEMBER; null when not at the party.
  final String? myRole;

  bool get hosting => myRole == 'HOST';
  bool get canManage => myRole == 'HOST' || myRole == 'COHOST';
  bool get here => myRole != null;
  String get placeName => venue?.name ?? privateAddress ?? '';

  ({Person person, String role})? get cohost =>
      members.where((m) => m.role == 'COHOST').firstOrNull;
}

/// One round of a party: a pool with a number.
class Round {
  const Round({required this.card, required this.number, this.proposedById});

  factory Round.fromJson(Map json) => Round(
    card: PoolCard.fromJson(json),
    number: (json['roundNumber'] as num?)?.toInt() ?? 1,
    proposedById: json['proposedById'] as String?,
  );

  final PoolCard card;
  final int number;
  final String? proposedById;

  bool get suggested => card.status == 'PROPOSED';
  bool get finished => card.status == 'ENDED' || card.status == 'STOPPED';
}
