import 'budget.dart';
import 'drink_category.dart';
import 'rating.dart';
import 'verification_status.dart';

/// The signed-in user, from `GET /v1/me`.
class Me {
  const Me({
    required this.id,
    required this.name,
    required this.onboarded,
    this.photoUrl,
    this.bio,
    this.age,
    this.verification = VerificationStatus.unverified,
    this.favouriteCategories = const [],
    this.favouriteBrands = const [],
    this.rating = const Rating(),
    this.reliability = const Reliability(),
    this.budget,
    this.radiusKm = 5,
    this.alertsEnabled = true,
    this.lat,
    this.lng,
  });

  factory Me.fromJson(Map json) {
    final location = json['location'];
    return Me(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? '',
      onboarded: json['onboarded'] == true,
      photoUrl: json['photoUrl'] as String?,
      bio: json['bio'] as String?,
      age: (json['age'] as num?)?.toInt(),
      verification: VerificationStatus.fromWire(json['verificationStatus']),
      favouriteCategories: [
        for (final c in (json['favouriteCategories'] as List? ?? const []))
          DrinkCategory.fromWire(c),
      ],
      favouriteBrands: [
        for (final b in (json['favouriteBrands'] as List? ?? const []))
          b as String,
      ],
      rating: Rating.fromJson(json['rating']),
      reliability: Reliability.fromJson(json['reliability']),
      budget: Budget.fromWire(json['budget']),
      radiusKm: (json['radiusKm'] as num?)?.toDouble() ?? 5,
      alertsEnabled: json['alertsEnabled'] != false,
      lat: location is Map ? (location['lat'] as num?)?.toDouble() : null,
      lng: location is Map ? (location['lng'] as num?)?.toDouble() : null,
    );
  }

  final String id;
  final String name;
  final bool onboarded;
  final String? photoUrl;
  final String? bio;
  final int? age;
  final VerificationStatus verification;
  final List<DrinkCategory> favouriteCategories;
  final List<String> favouriteBrands;
  final Rating rating;
  final Reliability reliability;
  final Budget? budget;
  final double radiusKm;
  final bool alertsEnabled;
  final double? lat;
  final double? lng;

  bool get verified => verification == VerificationStatus.verified;
  String get firstName => name.split(' ').first;
}
