import 'pool_card.dart';

/// `GET /v1/me/pools`.
class MyPools {
  const MyPools({
    required this.live,
    required this.upcoming,
    required this.hosting,
    required this.past,
  });

  factory MyPools.fromJson(Map json) {
    List<PoolCard> list(String key) => [
      for (final c in json[key] as List) PoolCard.fromJson(c as Map),
    ];
    return MyPools(
      live: list('live'),
      upcoming: list('upcoming'),
      hosting: list('hosting'),
      past: list('past'),
    );
  }

  final List<PoolCard> live;
  final List<PoolCard> upcoming;
  final List<PoolCard> hosting;
  final List<PoolCard> past;
}
