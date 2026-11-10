import 'dart:math' as math;

/// The demo backend's data, as plain Dart objects. Shapes mirror the
/// backend's mappers (`toPoolCard`, `toPoolDetail`, `toMe`, `toVenue`).
class DemoStore {
  DemoStore({
    required this.me,
    this.notes = const [],
    required this.people,
    required this.venues,
    required this.pools,
  });

  /// Area 47, Lilongwe.
  static const double homeLat = -13.9483;
  static const double homeLng = 33.7802;

  factory DemoStore.seeded({DateTime? now}) {
    final t = now ?? DateTime.now();
    DateTime tonightAt(int hour, [int minute = 0]) {
      var at = DateTime(t.year, t.month, t.day, hour, minute);
      if (!at.isAfter(t.add(const Duration(minutes: 30)))) {
        // Already past today: the half hour after an hour and a half from now.
        final soon = t.add(const Duration(hours: 1, minutes: 30));
        at = DateTime(soon.year, soon.month, soon.day, soon.hour, 30);
        if (soon.minute >= 30) at = at.add(const Duration(minutes: 30));
      }
      return at;
    }

    final people = [
      DemoPerson(
        'p-tiwonge',
        'Tiwonge Phiri',
        verified: true,
        rating: 4.8,
        ratings: 14,
        showed: 11,
        total: 12,
      ),
      DemoPerson(
        'p-kondwani',
        'Kondwani Banda',
        verified: true,
        rating: 4.6,
        ratings: 9,
        showed: 8,
        total: 9,
      ),
      DemoPerson(
        'p-chisomo',
        'Chisomo Mwale',
        rating: 4.9,
        ratings: 6,
        showed: 6,
        total: 6,
      ),
      DemoPerson(
        'p-mphatso',
        'Mphatso Gondwe',
        verified: true,
        rating: 4.4,
        ratings: 21,
        showed: 19,
        total: 22,
      ),
      DemoPerson('p-thoko', 'Thoko Nyirenda', showed: 1, total: 1),
      DemoPerson(
        'p-yamikani',
        'Yamikani Chirwa',
        verified: true,
        rating: 5,
        ratings: 4,
        showed: 4,
        total: 4,
      ),
      DemoPerson(
        'p-limbani',
        'Limbani Kamanga',
        rating: 4.2,
        ratings: 5,
        showed: 5,
        total: 7,
      ),
      DemoPerson(
        'p-alinafe',
        'Alinafe Tembo',
        verified: true,
        rating: 4.7,
        ratings: 11,
        showed: 10,
        total: 10,
      ),
    ];
    final venues = [
      DemoVenue(
        'v-chipiku',
        'Chipiku Area 47',
        'SHOP',
        'Area 47',
        -13.9471,
        33.7815,
        [
          DemoPrice('vp-gordons', "Gordon's London Dry", 'GIN', 750, 24000),
          DemoPrice('vp-malawigin', 'Malawi Gin', 'GIN', 750, 9500),
          DemoPrice(
            'vp-carlsberg',
            'Carlsberg Green, crate of 12',
            'BEER',
            375 * 12,
            18000,
          ),
          DemoPrice(
            'vp-kk',
            'Kuche Kuche, crate of 12',
            'BEER',
            375 * 12,
            15600,
          ),
        ],
      ),
      DemoVenue(
        'v-kumbali',
        'Kumbali Bar & Grill',
        'BAR',
        'Area 47',
        -13.9502,
        33.7779,
        [
          DemoPrice('vp-jameson', 'Jameson', 'WHISKY', 750, 42000),
          DemoPrice(
            'vp-castle',
            'Castle Lager, crate of 12',
            'BEER',
            375 * 12,
            21600,
          ),
        ],
      ),
      DemoVenue(
        'v-shoprite',
        'Shoprite City Centre',
        'SHOP',
        'City Centre',
        -13.9626,
        33.7741,
        [
          DemoPrice('vp-nederburg', 'Nederburg Cabernet', 'WINE', 750, 16500),
          DemoPrice('vp-smirnoff', 'Smirnoff Vodka', 'VODKA', 750, 19000),
          DemoPrice('vp-klipdrift', 'Klipdrift Brandy', 'BRANDY', 750, 23000),
        ],
      ),
      DemoVenue(
        'v-lodge',
        'Mabuya Lodge',
        'LODGE',
        'Area 10',
        -13.9581,
        33.7896,
        [DemoPrice('vp-jw', 'Johnnie Walker Black', 'WHISKY', 750, 55000)],
      ),
    ];
    DemoVenue venue(String id) => venues.firstWhere((v) => v.id == id);
    DemoPerson person(String id) => people.firstWhere((p) => p.id == id);
    DemoMember member(String id, int pledge, {String role = 'MEMBER'}) =>
        DemoMember(person(id), pledge, role: role);

    final pools = [
      DemoPool(
        id: 'pool-gordons',
        price: venue('v-chipiku').price('vp-gordons'),
        buyAt: venue('v-chipiku'),
        meetupAt: tonightAt(19),
        maxPeople: 4,
        members: [
          member('p-tiwonge', 9000, role: 'HOST'),
          member('p-chisomo', 8300),
        ],
      ),
      DemoPool(
        id: 'pool-carlsberg',
        price: venue('v-chipiku').price('vp-carlsberg'),
        buyAt: venue('v-chipiku'),
        meetAt: venue('v-kumbali'),
        meetupAt: tonightAt(20),
        maxPeople: 6,
        members: [
          member('p-kondwani', 4000, role: 'HOST'),
          member('p-thoko', 3000),
          member('p-limbani', 3000),
        ],
      ),
      DemoPool(
        id: 'pool-jameson',
        price: venue('v-kumbali').price('vp-jameson'),
        buyAt: venue('v-kumbali'),
        meetupAt: tonightAt(21),
        maxPeople: 5,
        verifiedOnly: true,
        members: [
          member('p-mphatso', 12000, role: 'HOST'),
          member('p-alinafe', 10000),
        ],
      ),
      DemoPool(
        id: 'pool-party',
        price: venue('v-kumbali').price('vp-castle'),
        buyAt: venue('v-kumbali'),
        meetupAt: t.subtract(const Duration(minutes: 50)),
        maxPeople: 8,
        status: 'OPEN',
        party: DemoParty(
          'party-kumbali',
          round: 2,
          startedAt: t.subtract(const Duration(hours: 2)),
        ),
        members: [
          member('p-yamikani', 6000, role: 'HOST'),
          member('p-alinafe', 5000),
          member('p-kondwani', 4000),
        ],
      ),
      DemoPool(
        id: 'pool-wine',
        price: venue('v-shoprite').price('vp-nederburg'),
        buyAt: venue('v-shoprite'),
        meetAtPrivateAddress: 'House 47/3/112, near the Area 47 market',
        verifiedOnly: true,
        meetupAt: tonightAt(19, 30),
        maxPeople: 3,
        members: [member('p-alinafe', 5500, role: 'HOST')],
      ),
    ];
    // The live party at Kumbali: round 1 was Jameson, round 2 is the Castle pool.
    final partyPool = pools.firstWhere((p) => p.id == 'pool-party');
    final party = partyPool.party!;
    party.roles.addAll({
      'p-yamikani': 'HOST',
      'p-alinafe': 'COHOST',
      'p-kondwani': 'MEMBER',
    });
    final roundOne = DemoPool(
      id: 'pool-party-r1',
      price: venue('v-kumbali').price('vp-jameson'),
      buyAt: venue('v-kumbali'),
      meetupAt: t.subtract(const Duration(hours: 2)),
      maxPeople: 6,
      status: 'LIVE',
      party: party,
      roundNumber: 1,
      members: [
        member('p-yamikani', 15000, role: 'HOST'),
        member('p-alinafe', 14000),
        member('p-kondwani', 13000),
      ],
    )..paidAt = t.subtract(const Duration(hours: 2));
    partyPool.roundNumber = 2;
    party.rounds.addAll([roundOne, partyPool]);

    // Last night's gin, ready for "How was the crew?".
    final lastNight = DateTime(t.year, t.month, t.day - 1, 20);
    final past = DemoPool(
      id: 'pool-past',
      price: venue('v-chipiku').price('vp-malawigin'),
      buyAt: venue('v-chipiku'),
      meetupAt: lastNight,
      maxPeople: 4,
      status: 'ENDED',
      members: [
        member('p-tiwonge', 3000, role: 'HOST'),
        member('p-chisomo', 3000),
        member('p-thoko', 3500),
        DemoMember(DemoPerson('me', 'Chikondi Kachale'), 3000),
      ],
    )..paidAt = lastNight;
    past.arrived.addAll(['p-tiwonge', 'p-chisomo', 'me']);
    pools.addAll([roundOne, past]);

    DemoNote note(
      String id,
      String type,
      String title,
      String body,
      Duration ago, {
      String? poolId,
      bool read = false,
    }) => DemoNote(
      id,
      type,
      title,
      body,
      t.subtract(ago),
      poolId: poolId,
      read: read,
    );
    final notes = [
      note(
        'n1',
        'DRINK_ALERT',
        'Someone wants gin, 200 m away',
        "Gordon's at Chipiku Area 47 · 2 spots",
        const Duration(minutes: 2),
        poolId: 'pool-gordons',
      ),
      note(
        'n2',
        'ROUND_SUGGESTED',
        'Kondwani suggested round 2',
        'Castle Lager, crate of 12 at Kumbali',
        const Duration(minutes: 8),
        poolId: 'pool-party',
      ),
      note(
        'n3',
        'POOL_JOINED',
        'Alinafe joined the wine pool',
        'Chipped in 5,500 MWK',
        const Duration(hours: 2),
        poolId: 'pool-wine',
        read: true,
      ),
      note(
        'n4',
        'VERIFICATION_RESULT',
        'We got your ID and selfie',
        'A person is checking them now.',
        const Duration(days: 1, hours: 3),
        read: true,
      ),
    ];
    return DemoStore(
      notes: notes,
      me: DemoMe(id: 'me', name: 'Chikondi Kachale'),
      people: people,
      venues: venues,
      pools: pools,
    );
  }

  final DemoMe me;
  final List<DemoNote> notes;
  final List<DemoPerson> people;
  final List<DemoVenue> venues;
  final List<DemoPool> pools;

  /// Crews: id -> (name, member ids, owner id).
  final Map<String, ({String name, List<String> members, String owner})> crews =
      {
        'crew-friday': (
          name: 'Friday Gin Crew',
          members: ['me', 'p-tiwonge', 'p-chisomo'],
          owner: 'me',
        ),
      };

  /// Pool ids someone invited the demo user to, with who invited them.
  final Map<String, String> invites = {'pool-carlsberg': 'p-kondwani'};

  /// People the demo user blocked.
  final Set<String> blocked = {'p-limbani'};

  /// When the demo user sent their verification photos.
  DateTime? verificationSentAt;

  /// Pool id -> when the user swiped it away.
  final Map<String, DateTime> skipped = {};

  int _nextId = 1;
  String newId(String prefix) => '$prefix-${_nextId++}';

  DemoPool? pool(String id) {
    for (final p in pools) {
      if (p.id == id) return p;
    }
    return null;
  }

  DemoVenue? venue(String id) {
    for (final v in venues) {
      if (v.id == id) return v;
    }
    return null;
  }

  DemoPerson? person(String id) {
    for (final p in people) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// The signed-in user as a pool member.
  DemoPerson get mePerson => DemoPerson(
    me.id,
    me.name,
    verified: me.verificationStatus == 'VERIFIED',
    rating: me.ratingAverage,
    ratings: me.ratingCount,
  );

  /// Kilometres from the user, rounded like the server does.
  double distanceTo(double lat, double lng) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat - me.lat);
    final dLng = rad(lng - me.lng);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(me.lat)) *
            math.cos(rad(lat)) *
            math.pow(math.sin(dLng / 2), 2);
    final km = 2 * r * math.asin(math.sqrt(a));
    return (km * 10).round() / 10;
  }
}

class DemoMe {
  DemoMe({required this.id, required this.name});

  final String id;
  String name;
  String? photoUrl;
  String? bio;
  DateTime? dateOfBirth;
  String verificationStatus = 'UNVERIFIED';
  List<String> favouriteCategories = [];
  List<String> favouriteBrands = [];
  double? ratingAverage;
  int ratingCount = 0;
  String? budget;
  double radiusKm = 5;
  bool alertsEnabled = true;
  double lat = DemoStore.homeLat;
  double lng = DemoStore.homeLng;
  bool onboarded = false;

  int? ageOn(DateTime now) {
    final dob = dateOfBirth;
    if (dob == null) return null;
    var age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age;
  }

  Map<String, Object?> toJson(DateTime now) => {
    'id': id,
    'name': name,
    'photoUrl': photoUrl,
    'bio': bio,
    'age': ageOn(now),
    'verificationStatus': verificationStatus,
    'favouriteCategories': favouriteCategories,
    'favouriteBrands': favouriteBrands,
    'rating': {'average': ratingAverage, 'count': ratingCount},
    'reliability': {'showed': 0, 'total': 0},
    'onboarded': onboarded,
    'budget': budget,
    'radiusKm': radiusKm,
    'alertsEnabled': alertsEnabled,
    'location': onboarded ? {'lat': lat, 'lng': lng} : null,
  };
}

class DemoPerson {
  DemoPerson(
    this.id,
    this.name, {
    this.verified = false,
    this.rating,
    this.ratings = 0,
    this.showed = 0,
    this.total = 0,
  });

  final String id;
  final String name;
  final bool verified;
  final double? rating;
  final int ratings;
  final int showed;
  final int total;

  Map<String, Object?> get brief => {
    'id': id,
    'name': name,
    'photoUrl': null,
    'verified': verified,
  };

  Map<String, Object?> get ratingJson => {
    'average': ratings >= 3 ? rating : null,
    'count': ratings,
  };

  Map<String, Object?> get profile => {
    'id': id,
    'name': name,
    'photoUrl': null,
    'bio': null,
    'age': 24 + name.length % 9,
    'verificationStatus': verified ? 'VERIFIED' : 'UNVERIFIED',
    'favouriteCategories': const ['GIN', 'BEER'],
    'favouriteBrands': const <String>[],
    'rating': ratingJson,
    'reliability': {'showed': showed, 'total': total},
  };
}

class DemoVenue {
  DemoVenue(
    this.id,
    this.name,
    this.type,
    this.area,
    this.lat,
    this.lng,
    this.prices,
  );

  final String id;
  final String name;
  final String type;
  final String? area;
  final double lat;
  final double lng;
  final List<DemoPrice> prices;
  bool verified = true;

  DemoPrice price(String id) => prices.firstWhere((p) => p.id == id);

  Map<String, Object?> get place => {
    'id': id,
    'name': name,
    'type': type,
    'area': area,
  };

  Map<String, Object?> toJson(double? distanceKm) => {
    ...place,
    'lat': lat,
    'lng': lng,
    'verified': verified,
    'distanceKm': distanceKm,
    'prices': [for (final p in prices) p.toJson()],
  };
}

class DemoPrice {
  DemoPrice(this.id, this.drinkName, this.category, this.sizeMl, this.priceMwk);

  final String id;
  final String drinkName;
  final String category;
  final int sizeMl;
  int priceMwk;
  bool verified = true;

  Map<String, Object?> toJson() => {
    'id': id,
    'drinkName': drinkName,
    'category': category,
    'sizeMl': sizeMl,
    'priceMwk': priceMwk,
    'verified': verified,
    'confirmedAt': null,
  };
}

class DemoParty {
  DemoParty(this.id, {this.round = 1, DateTime? startedAt})
    : startedAt = startedAt ?? DateTime.now();

  final String id;

  /// The round a pool is in this party (set on each round's pool).
  final int round;
  final DateTime startedAt;
  bool openToJoin = true;
  bool ended = false;

  /// Everyone at the party, with HOST / COHOST / MEMBER.
  final Map<String, String> roles = {};

  /// The party's rounds, oldest first.
  final List<DemoPool> rounds = [];

  /// Round pool id -> who suggested it.
  final Map<String, String> proposedBy = {};
}

class DemoMember {
  DemoMember(this.person, this.pledgeMwk, {this.role = 'MEMBER'});

  final DemoPerson person;
  int pledgeMwk;
  String role;
  bool paid = false;
}

class DemoPool {
  DemoPool({
    required this.id,
    required this.price,
    required this.buyAt,
    required this.meetupAt,
    required this.maxPeople,
    required this.members,
    this.meetAt,
    this.meetAtPrivateAddress,
    this.verifiedOnly = false,
    this.status = 'OPEN',
    this.party,
    this.roundNumber,
  }) : priceMwk = price.priceMwk;

  final String id;
  final DemoPrice price;
  final DemoVenue buyAt;
  final DemoVenue? meetAt;
  final String? meetAtPrivateAddress;
  DateTime meetupAt;
  final int maxPeople;
  final List<DemoMember> members;
  final bool verifiedOnly;
  DemoParty? party;
  int priceMwk;
  String status;
  String? stopReason;
  int? roundNumber;

  // At the till.
  final Set<String> arrived = {};
  final Set<String> noShow = {};
  int? tillPriceMwk;
  DateTime? waitUntil;
  DateTime? paidAt;

  /// Who said what about whom: reporter -> subject -> (came, stars).
  final Map<String, Map<String, ({bool came, int? stars})>> checkins = {};

  int get pledged => members.fold(0, (sum, m) => sum + m.pledgeMwk);
  int get percentFull =>
      priceMwk == 0 ? 0 : math.min(100, (pledged * 100 / priceMwk).floor());
  DemoMember? memberFor(String userId) {
    for (final m in members) {
      if (m.person.id == userId) return m;
    }
    return null;
  }

  String get hostId => members.firstWhere((m) => m.role == 'HOST').person.id;

  /// Moves between OPEN and FUNDED as pledges change.
  void settleStatus() {
    if (status == 'OPEN' && pledged >= priceMwk) status = 'FUNDED';
    if (status == 'FUNDED' && pledged < priceMwk) status = 'OPEN';
  }

  Map<String, Object?> card(DemoStore store) {
    final host = members.firstWhere((m) => m.role == 'HOST').person;
    final rated = members.where((m) => m.person.ratings >= 3).toList();
    final spotsLeft = math.max(0, maxPeople - members.length);
    final viewerVerified = store.me.verificationStatus == 'VERIFIED';
    return {
      'id': id,
      'status': status,
      'drink': {
        'name': price.drinkName,
        'category': price.category,
        'sizeMl': price.sizeMl,
      },
      'priceMwk': priceMwk,
      'party': party == null
          ? null
          : {
              'id': party!.id,
              'roundNumber': roundNumber ?? party!.round,
              'live': !party!.ended,
            },
      'pledgedMwk': pledged,
      'percentFull': percentFull,
      'meetupAt': meetupAt.toUtc().toIso8601String(),
      'verifiedOnly': verifiedOnly,
      'locked': verifiedOnly && !viewerVerified,
      'buyAt': buyAt.place,
      'meetAt': meetAtPrivateAddress != null
          ? {'kind': 'private'}
          : {'kind': 'venue', ...(meetAt ?? buyAt).place},
      'distanceKm': store.distanceTo(buyAt.lat, buyAt.lng),
      'people': {
        'count': members.length,
        'max': maxPeople,
        'spotsLeft': spotsLeft,
        'deckSpotsLeft': spotsLeft,
        'friendsOnly': false,
        'verifiedCount': members.where((m) => m.person.verified).length,
      },
      'host': {
        'id': host.id,
        'name': host.name,
        'photoUrl': null,
        'verified': host.verified,
        'rating': host.ratingJson,
      },
      'crewRating': rated.length >= 2
          ? {
              'average':
                  (rated.fold<double>(0, (s, m) => s + (m.person.rating ?? 0)) /
                          rated.length *
                          10)
                      .round() /
                  10,
              'count': rated.length,
            }
          : null,
      'crew': [for (final m in members.take(4)) m.person.brief],
    };
  }

  Map<String, Object?> detail(DemoStore store) {
    final mine = memberFor(store.me.id);
    return {
      ...card(store),
      'privateAddress': mine != null ? meetAtPrivateAddress : null,
      'stopReason': stopReason,
      'members': [
        for (final m in members)
          {
            ...m.person.brief,
            'role': m.role,
            'pledgeMwk': m.pledgeMwk,
            'paid': m.paid,
            'rating': m.person.ratingJson,
            'reliability': {'showed': m.person.showed, 'total': m.person.total},
          },
      ],
      'me': mine == null
          ? null
          : {
              'role': mine.role,
              'pledgeMwk': mine.pledgeMwk,
              'freeToLeaveUntil': meetupAt
                  .subtract(const Duration(hours: 2))
                  .toUtc()
                  .toIso8601String(),
            },
    };
  }
}

class DemoNote {
  DemoNote(
    this.id,
    this.type,
    this.title,
    this.body,
    this.createdAt, {
    this.poolId,
    this.read = false,
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? poolId;
  bool read;

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type,
    'title': title,
    'body': body,
    'poolId': poolId,
    'partyId': null,
    'read': read,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };
}
