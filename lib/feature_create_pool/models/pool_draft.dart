import '../../common/models/drink_category.dart';
import 'venue.dart';

enum MeetKind { same, venue, private }

/// The pool being set up.
class PoolDraft {
  VenuePrice? price;
  MeetKind meet = MeetKind.same;
  Venue? meetVenue;
  String address = '';
  DateTime? meetupAt;
  int maxPeople = 4;
  int pledgeMwk = 0;
  bool verifiedOnly = false;
  DrinkCategory? wanted;

  /// Invited when the pool is posted ("Round" on a crew).
  String? crewId;

  /// Private places are for verified-only pools (a server rule).
  bool get mustBeVerifiedOnly => meet == MeetKind.private;

  Map<String, dynamic> toJson() => {
    'venuePriceId': price!.id,
    'meetAt': switch (meet) {
      MeetKind.same => {'kind': 'venue', 'venueId': price!.venueId},
      MeetKind.venue => {'kind': 'venue', 'venueId': meetVenue!.id},
      MeetKind.private => {'kind': 'private', 'address': address.trim()},
    },
    'meetupAt': meetupAt!.toUtc().toIso8601String(),
    'maxPeople': maxPeople,
    'verifiedOnly': verifiedOnly || mustBeVerifiedOnly,
    'pledgeMwk': pledgeMwk,
    if (crewId != null) 'invite': {'crewId': crewId},
  };
}
