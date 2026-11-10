/// `GET /v1/pools/:id/till`: who's here and exactly what each person pays.
class Till {
  const Till({
    required this.poolId,
    required this.drinkName,
    required this.listedPriceMwk,
    required this.totalMwk,
    required this.differenceMwk,
    required this.arrivedCount,
    required this.countedCount,
    required this.people,
    this.tillPriceMwk,
    this.waitUntil,
    this.paidAt,
  });

  factory Till.fromJson(Map json) => Till(
    poolId: json['poolId'] as String,
    drinkName: (json['drink'] as Map)['name'] as String,
    listedPriceMwk: (json['listedPriceMwk'] as num).toInt(),
    tillPriceMwk: (json['tillPriceMwk'] as num?)?.toInt(),
    totalMwk: (json['totalMwk'] as num).toInt(),
    differenceMwk: (json['differenceMwk'] as num).toInt(),
    arrivedCount: (json['arrivedCount'] as num).toInt(),
    countedCount: (json['countedCount'] as num).toInt(),
    waitUntil: json['waitUntil'] == null
        ? null
        : DateTime.parse(json['waitUntil'] as String),
    paidAt: json['paidAt'] == null
        ? null
        : DateTime.parse(json['paidAt'] as String),
    people: [
      for (final p in json['people'] as List) TillPerson.fromJson(p as Map),
    ],
  );

  final String poolId;
  final String drinkName;
  final int listedPriceMwk;

  /// What the till actually charged, once the host has entered it.
  final int? tillPriceMwk;
  final int totalMwk;

  /// How much more than the pledges the till needs (negative = less).
  final int differenceMwk;
  final int arrivedCount;
  final int countedCount;
  final DateTime? waitUntil;
  final DateTime? paidAt;
  final List<TillPerson> people;

  bool get paid => paidAt != null;
  List<TillPerson> get missing => [
    for (final p in people)
      if (!p.arrived && !p.noShow) p,
  ];
}

class TillPerson {
  const TillPerson({
    required this.id,
    required this.name,
    required this.role,
    required this.arrived,
    required this.noShow,
    required this.pledgeMwk,
    required this.amountMwk,
    required this.extraMwk,
    this.photoUrl,
  });

  factory TillPerson.fromJson(Map json) => TillPerson(
    id: json['id'] as String,
    name: (json['name'] as String?) ?? '',
    photoUrl: json['photoUrl'] as String?,
    role: json['role'] as String,
    arrived: json['arrived'] == true,
    noShow: json['noShow'] == true,
    pledgeMwk: (json['pledgeMwk'] as num).toInt(),
    amountMwk: (json['amountMwk'] as num).toInt(),
    extraMwk: (json['extraMwk'] as num).toInt(),
  );

  final String id;
  final String name;
  final String? photoUrl;
  final String role;
  final bool arrived;
  final bool noShow;
  final int pledgeMwk;
  final int amountMwk;

  /// amount - pledge: positive means topping up.
  final int extraMwk;

  String get firstName => name.split(' ').first;
}
