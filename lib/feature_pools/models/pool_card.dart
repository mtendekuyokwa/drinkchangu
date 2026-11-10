import '../../common/functions/format.dart';
import '../../common/models/drink_category.dart';
import '../../common/models/person.dart';
import '../../common/models/rating.dart';
import 'place.dart';

/// A pool as the swipe deck shows it (`toPoolCard` on the server). Never
/// holds a private address.
class PoolCard {
  const PoolCard({
    required this.id,
    required this.status,
    required this.drinkName,
    required this.category,
    required this.sizeMl,
    required this.priceMwk,
    required this.pledgedMwk,
    required this.percentFull,
    required this.meetupAt,
    required this.verifiedOnly,
    required this.locked,
    required this.buyAt,
    required this.meetAt,
    required this.people,
    required this.host,
    required this.hostRating,
    required this.crew,
    this.party,
    this.distanceKm,
    this.crewRating,
  });

  factory PoolCard.fromJson(Map json) {
    final drink = json['drink'] as Map;
    final meetAt = json['meetAt'] as Map;
    final party = json['party'] as Map?;
    final host = json['host'] as Map;
    final crewRating = json['crewRating'];
    return PoolCard(
      id: json['id'] as String,
      status: json['status'] as String,
      drinkName: drink['name'] as String,
      category: DrinkCategory.fromWire(drink['category']),
      sizeMl: (drink['sizeMl'] as num).toInt(),
      priceMwk: (json['priceMwk'] as num).toInt(),
      pledgedMwk: (json['pledgedMwk'] as num).toInt(),
      percentFull: (json['percentFull'] as num).toInt(),
      meetupAt: DateTime.parse(json['meetupAt'] as String),
      verifiedOnly: json['verifiedOnly'] == true,
      locked: json['locked'] == true,
      buyAt: Place.fromJson(json['buyAt'] as Map),
      meetAt: meetAt['kind'] == 'private' ? null : Place.fromJson(meetAt),
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      party: party == null
          ? null
          : PartyTag(
              id: party['id'] as String,
              round: (party['roundNumber'] as num?)?.toInt() ?? 1,
              live: party['live'] == true,
            ),
      people: PoolPeople.fromJson(json['people'] as Map),
      host: Person.fromJson(host),
      hostRating: Rating.fromJson(host['rating']),
      crewRating: crewRating == null ? null : Rating.fromJson(crewRating),
      crew: [for (final p in json['crew'] as List) Person.fromJson(p as Map)],
    );
  }

  final String id;

  /// OPEN, FUNDED, LIVE, ENDED, STOPPED or PROPOSED.
  final String status;
  final String drinkName;
  final DrinkCategory category;
  final int sizeMl;
  final int priceMwk;
  final int pledgedMwk;
  final int percentFull;
  final DateTime meetupAt;
  final bool verifiedOnly;

  /// Verified-only and the viewer isn't verified.
  final bool locked;
  final Place buyAt;

  /// Null when the meetup is at a private address (members see it).
  final Place? meetAt;
  final double? distanceKm;
  final PartyTag? party;
  final PoolPeople people;
  final Person host;
  final Rating hostRating;
  final Rating? crewRating;
  final List<Person> crew;

  bool get isLive => party?.live ?? false;
  bool get isFunded => status == 'FUNDED';
  bool get isClosed => status == 'ENDED' || status == 'STOPPED';
  int get stillNeeded => (priceMwk - pledgedMwk).clamp(0, priceMwk);

  /// "Gordon's London Dry" from "Gordon's London Dry", "Carlsberg Green" from
  /// "Carlsberg Green, crate of 12".
  String get title => drinkName.split(',').first.trim();

  /// The light second line: "crate of 12", or "Gin · 750 ml".
  String get subtitle {
    final parts = drinkName.split(',');
    if (parts.length > 1) return parts.sublist(1).join(',').trim();
    return '${category.label} · ${sizeLabel(sizeMl)}';
  }

  /// Where the meetup happens, by name. Null for a private address.
  String? get meetName => meetAt?.name;

  bool get meetsWhereItBuys => meetAt == null || meetAt!.id == buyAt.id;

  /// A sensible starting pledge: an even share of what's still needed,
  /// rounded up to 500.
  int get suggestedPledge {
    final spots = people.spotsLeft < 1 ? 1 : people.spotsLeft;
    final share = (stillNeeded / spots / 500).ceil() * 500;
    return share.clamp(500, stillNeeded < 500 ? 500 : stillNeeded);
  }
}

class PartyTag {
  const PartyTag({required this.id, required this.round, required this.live});

  final String id;
  final int round;
  final bool live;
}

class PoolPeople {
  const PoolPeople({
    required this.count,
    required this.max,
    required this.spotsLeft,
    required this.verifiedCount,
    this.friendsOnly = false,
  });

  factory PoolPeople.fromJson(Map json) => PoolPeople(
    count: (json['count'] as num).toInt(),
    max: (json['max'] as num).toInt(),
    spotsLeft: (json['spotsLeft'] as num).toInt(),
    verifiedCount: (json['verifiedCount'] as num?)?.toInt() ?? 0,
    friendsOnly: json['friendsOnly'] == true,
  );

  final int count;
  final int max;
  final int spotsLeft;
  final int verifiedCount;
  final bool friendsOnly;
}
