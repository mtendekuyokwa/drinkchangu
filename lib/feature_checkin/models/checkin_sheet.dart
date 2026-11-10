import '../../common/models/rating.dart';

/// "How was the crew?": everyone else in the pool.
class CheckinSheet {
  const CheckinSheet({
    required this.drinkName,
    required this.meetupAt,
    required this.people,
    this.myRating,
    this.myReliability,
  });

  factory CheckinSheet.fromJson(Map json) {
    final me = json['me'] as Map?;
    return CheckinSheet(
      drinkName: (json['drink'] as Map)['name'] as String,
      meetupAt: DateTime.parse(json['meetupAt'] as String),
      people: [
        for (final p in json['people'] as List)
          CheckinPerson.fromJson(p as Map),
      ],
      myRating: me == null ? null : Rating.fromJson(me['rating']),
      myReliability: me == null
          ? null
          : Reliability.fromJson(me['reliability']),
    );
  }

  final String drinkName;
  final DateTime meetupAt;
  final List<CheckinPerson> people;
  final Rating? myRating;
  final Reliability? myReliability;
}

class CheckinPerson {
  const CheckinPerson({
    required this.id,
    required this.name,
    required this.pledgeMwk,
    this.photoUrl,
    this.knownFromTill,
    this.came,
    this.stars,
  });

  factory CheckinPerson.fromJson(Map json) {
    final report = json['myReport'] as Map?;
    return CheckinPerson(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? '',
      photoUrl: json['photoUrl'] as String?,
      pledgeMwk: (json['pledgeMwk'] as num).toInt(),
      knownFromTill: json['knownFromTill'] as String?,
      came: report?['came'] as bool?,
      stars: (report?['stars'] as num?)?.toInt(),
    );
  }

  final String id;
  final String name;
  final String? photoUrl;
  final int pledgeMwk;

  /// SHOWED or NO_SHOW when the till already knows.
  final String? knownFromTill;
  final bool? came;
  final int? stars;
}
