/// "★ 4.9 from 10 ratings". [average] stays null below three ratings.
class Rating {
  const Rating({this.average, this.count = 0});

  factory Rating.fromJson(Object? json) {
    if (json is! Map) return const Rating();
    return Rating(
      average: (json['average'] as num?)?.toDouble(),
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }

  final double? average;
  final int count;
}

/// "Showed 10 of 11".
class Reliability {
  const Reliability({this.showed = 0, this.total = 0});

  factory Reliability.fromJson(Object? json) {
    if (json is! Map) return const Reliability();
    return Reliability(
      showed: (json['showed'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }

  final int showed;
  final int total;
}
