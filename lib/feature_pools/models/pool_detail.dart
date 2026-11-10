import '../../common/models/person.dart';
import '../../common/models/rating.dart';
import 'pool_card.dart';

/// The pool details screen (`toPoolDetail`): the card plus everyone's
/// pledge, and for members the private address and their own standing.
class PoolDetail {
  const PoolDetail({
    required this.card,
    required this.members,
    this.privateAddress,
    this.stopReason,
    this.mine,
  });

  factory PoolDetail.fromJson(Map json) {
    final me = json['me'] as Map?;
    return PoolDetail(
      card: PoolCard.fromJson(json),
      privateAddress: json['privateAddress'] as String?,
      stopReason: json['stopReason'] as String?,
      members: [
        for (final m in json['members'] as List) PoolMember.fromJson(m as Map),
      ],
      mine: me == null
          ? null
          : MyMembership(
              role: me['role'] as String,
              pledgeMwk: (me['pledgeMwk'] as num).toInt(),
              freeToLeaveUntil: DateTime.parse(
                me['freeToLeaveUntil'] as String,
              ),
            ),
    );
  }

  final PoolCard card;
  final List<PoolMember> members;
  final String? privateAddress;
  final String? stopReason;

  /// Null when the viewer isn't in the pool.
  final MyMembership? mine;

  bool get joined => mine != null;
  bool get hosting => mine?.role == 'HOST';
  bool get canManage => mine?.role == 'HOST' || mine?.role == 'COHOST';
}

class PoolMember {
  const PoolMember({
    required this.person,
    required this.role,
    required this.pledgeMwk,
    required this.paid,
    required this.rating,
    required this.reliability,
  });

  factory PoolMember.fromJson(Map json) => PoolMember(
    person: Person.fromJson(json),
    role: json['role'] as String,
    pledgeMwk: (json['pledgeMwk'] as num).toInt(),
    paid: json['paid'] == true,
    rating: Rating.fromJson(json['rating']),
    reliability: Reliability.fromJson(json['reliability']),
  );

  final Person person;
  final String role;
  final int pledgeMwk;
  final bool paid;
  final Rating rating;
  final Reliability reliability;

  bool get isHost => role == 'HOST';
}

class MyMembership {
  const MyMembership({
    required this.role,
    required this.pledgeMwk,
    required this.freeToLeaveUntil,
  });

  final String role;
  final int pledgeMwk;

  /// Leaving after this counts as a late leave.
  final DateTime freeToLeaveUntil;
}
