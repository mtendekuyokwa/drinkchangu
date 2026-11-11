import 'dart:math' as math;

import 'demo_crew_routes.dart';
import 'demo_party_routes.dart';
import 'demo_server.dart';
import 'demo_store.dart';

const _id = '([^/]+)';

/// The demo backend's endpoints. Each enforces the server's main rules so
/// the app's error handling gets exercised too.
List<DemoRoute> demoRoutes(DemoStore s) {
  DateTime now() => DateTime.now();

  void needOnboarding() {
    if (!s.me.onboarded) {
      throw const DemoFailure(
        403,
        'ONBOARDING_REQUIRED',
        'Finish setting up your profile first.',
      );
    }
  }

  DemoPool poolOr404(String id) =>
      s.pool(id) ??
      (throw const DemoFailure(
        404,
        'POOL_NOT_FOUND',
        "That pool doesn't exist.",
      ));

  int pledgeFrom(Map<String, dynamic> body) {
    final value = body['pledgeMwk'];
    if (value is! num || value <= 0 || value != value.roundToDouble()) {
      throw const DemoFailure(
        400,
        'VALIDATION_FAILED',
        'Pick an amount to chip in.',
      );
    }
    return value.toInt();
  }

  bool isClosed(DemoPool p) => p.status == 'ENDED' || p.status == 'STOPPED';

  return [
    ...demoPartyRoutes(s),
    ...demoCrewRoutes(s),

    // --- account
    DemoRoute('GET', '/v1/me', (_) => s.me.toJson(now())),
    DemoRoute('PUT', '/v1/me/onboarding', (r) {
      final dob = DateTime.tryParse('${r.body['dateOfBirth']}');
      if (dob == null) {
        throw const DemoFailure(
          400,
          'VALIDATION_FAILED',
          'Enter your date of birth.',
        );
      }
      s.me.dateOfBirth = dob;
      if ((s.me.ageOn(now()) ?? 0) < 18) {
        throw const DemoFailure(
          403,
          'UNDER_AGE',
          'Drinkchangu is for 18 and over.',
        );
      }
      final categories =
          (r.body['favouriteCategories'] as List?)?.cast<String>() ?? const [];
      if (categories.isEmpty) {
        throw const DemoFailure(
          400,
          'VALIDATION_FAILED',
          'Pick at least one drink.',
        );
      }
      final location = r.body['location'] as Map?;
      s.me
        ..favouriteCategories = categories
        ..favouriteBrands =
            (r.body['favouriteBrands'] as List?)?.cast<String>() ?? const []
        ..budget = r.body['budget'] as String?
        ..lat = (location?['lat'] as num?)?.toDouble() ?? DemoStore.homeLat
        ..lng = (location?['lng'] as num?)?.toDouble() ?? DemoStore.homeLng
        ..onboarded = true;
      return s.me.toJson(now());
    }),
    DemoRoute('POST', '/v1/me/photo', (_) {
      return {
        'url': 'https://api.cloudinary.com/v1_1/demo/image/upload',
        'method': 'POST',
        'headers': <String, String>{},
        'fields': {'public_id': 'profilePhotos/demo/photo'},
        'fileField': 'file',
      };
    }),
    DemoRoute('PATCH', '/v1/me', (r) {
      final b = r.body;
      if (b['name'] is String) s.me.name = b['name'] as String;
      if (b.containsKey('bio')) s.me.bio = b['bio'] as String?;
      if (b.containsKey('photoUrl')) s.me.photoUrl = b['photoUrl'] as String?;
      if (b['budget'] is String) s.me.budget = b['budget'] as String;
      if (b['radiusKm'] is num) {
        s.me.radiusKm = (b['radiusKm'] as num).toDouble();
      }
      if (b['alertsEnabled'] is bool) {
        s.me.alertsEnabled = b['alertsEnabled'] as bool;
      }
      if (b['favouriteCategories'] is List) {
        s.me.favouriteCategories = (b['favouriteCategories'] as List)
            .cast<String>();
      }
      if (b['favouriteBrands'] is List) {
        s.me.favouriteBrands = (b['favouriteBrands'] as List).cast<String>();
      }
      return s.me.toJson(now());
    }),
    DemoRoute('PUT', '/v1/me/location', (r) {
      s.me
        ..lat = (r.body['lat'] as num).toDouble()
        ..lng = (r.body['lng'] as num).toDouble();
      return {'ok': true};
    }),
    DemoRoute('GET', '/v1/users/$_id', (r) {
      final person = s.person(r.params[0]);
      if (person == null) {
        throw const DemoFailure(
          404,
          'USER_NOT_FOUND',
          "That person isn't here.",
        );
      }
      return person.profile;
    }),

    // --- venues
    DemoRoute('GET', '/v1/venues/nearby', (r) {
      needOnboarding();
      final category = r.query['category'];
      final list =
          [
            for (final v in s.venues)
              if (category == null ||
                  v.prices.any((p) => p.category == category))
                v,
          ]..sort(
            (a, b) => s
                .distanceTo(a.lat, a.lng)
                .compareTo(s.distanceTo(b.lat, b.lng)),
          );
      return [for (final v in list) v.toJson(s.distanceTo(v.lat, v.lng))];
    }),
    DemoRoute('GET', '/v1/venues/$_id', (r) {
      final v = s.venue(r.params[0]);
      if (v == null) {
        throw const DemoFailure(
          404,
          'VENUE_NOT_FOUND',
          "That place isn't listed.",
        );
      }
      return v.toJson(s.distanceTo(v.lat, v.lng));
    }),

    DemoRoute('POST', '/v1/venues', (r) {
      final b = r.body;
      final venue = DemoVenue(
        s.newId('venue'),
        '${b['name']}',
        '${b['type']}',
        b['area'] as String?,
        (b['lat'] as num).toDouble(),
        (b['lng'] as num).toDouble(),
        [
          for (final p in (b['prices'] as List? ?? const []).cast<Map>())
            DemoPrice(
              s.newId('vp'),
              '${p['drinkName']}',
              '${p['category']}',
              (p['sizeMl'] as num).toInt(),
              (p['priceMwk'] as num).toInt(),
            )..verified = false,
        ],
      )..verified = false;
      s.venues.add(venue);
      return venue.toJson(s.distanceTo(venue.lat, venue.lng));
    }),
    DemoRoute('POST', '/v1/venues/prices/$_id/confirm', (r) {
      for (final v in s.venues) {
        for (final p in v.prices) {
          if (p.id == r.params[0]) {
            p.verified = true;
            return p.toJson();
          }
        }
      }
      throw const DemoFailure(
        404,
        'PRICE_NOT_FOUND',
        'That price is no longer listed.',
      );
    }),
    DemoRoute('POST', '/v1/venues/$_id/prices', (r) {
      final venue =
          s.venue(r.params[0]) ??
          (throw const DemoFailure(
            404,
            'VENUE_NOT_FOUND',
            "That place isn't listed.",
          ));
      final b = r.body;
      final price = DemoPrice(
        s.newId('vp'),
        '${b['drinkName']}',
        '${b['category']}',
        (b['sizeMl'] as num).toInt(),
        (b['priceMwk'] as num).toInt(),
      )..verified = false;
      venue.prices.add(price);
      return price.toJson();
    }),

    // --- pools
    DemoRoute('GET', '/v1/pools/feed', (r) {
      needOnboarding();
      final wanted = (r.query['categories'] ?? '')
          .split(',')
          .where((c) => c.isNotEmpty)
          .toSet();
      final cutoff = now().subtract(const Duration(hours: 6));
      final deck =
          s.pools.where((p) {
            if (p.memberFor(s.me.id) != null) return false;
            final skippedAt = s.skipped[p.id];
            if (skippedAt != null && skippedAt.isAfter(cutoff)) return false;
            final live =
                p.party != null && !p.party!.ended && p.party!.openToJoin;
            if (p.status != 'OPEN') return false;
            if (!live && !p.meetupAt.isAfter(now())) return false;
            return wanted.isEmpty || wanted.contains(p.price.category);
          }).toList()..sort((a, b) {
            int rank(DemoPool p) => p.members.first.person.verified ? 0 : 1;
            int fav(DemoPool p) =>
                s.me.favouriteCategories.contains(p.price.category) ? 0 : 1;
            return [
              rank(a).compareTo(rank(b)),
              fav(a).compareTo(fav(b)),
              a.meetupAt.compareTo(b.meetupAt),
            ].firstWhere((c) => c != 0, orElse: () => 0);
          });
      return [for (final p in deck) p.card(s)];
    }),
    DemoRoute('POST', '/v1/pools', (r) {
      needOnboarding();
      final priceId = r.body['venuePriceId'];
      DemoVenue? venue;
      DemoPrice? price;
      for (final v in s.venues) {
        for (final p in v.prices) {
          if (p.id == priceId) {
            venue = v;
            price = p;
          }
        }
      }
      if (venue == null || price == null) {
        throw const DemoFailure(
          404,
          'PRICE_NOT_FOUND',
          'That price is no longer listed.',
        );
      }
      final meetupAt = DateTime.tryParse('${r.body['meetupAt']}');
      if (meetupAt == null ||
          meetupAt.isBefore(now().add(const Duration(minutes: 15)))) {
        throw const DemoFailure(
          400,
          'MEETUP_TOO_SOON',
          'Give people at least 15 minutes.',
        );
      }
      final maxPeople = (r.body['maxPeople'] as num?)?.toInt() ?? 4;
      if (maxPeople < 2 || maxPeople > 20) {
        throw const DemoFailure(
          400,
          'BAD_GROUP_SIZE',
          'Pools are for 2 to 20 people.',
        );
      }
      final pledge = pledgeFrom(r.body);
      if (pledge > price.priceMwk) {
        throw const DemoFailure(
          400,
          'PLEDGE_TOO_HIGH',
          "That's more than the whole bottle.",
        );
      }
      final meetAt = r.body['meetAt'] as Map?;
      if (meetAt?['kind'] == 'private' && r.body['verifiedOnly'] != true) {
        throw const DemoFailure(
          400,
          'PRIVATE_NEEDS_VERIFIED',
          'Private places are for verified-only pools.',
        );
      }
      final pool = DemoPool(
        id: s.newId('pool'),
        price: price,
        buyAt: venue,
        meetAt: meetAt?['kind'] == 'venue'
            ? s.venue('${meetAt?['venueId']}')
            : null,
        meetAtPrivateAddress: meetAt?['kind'] == 'private'
            ? meetAt!['address'] as String?
            : null,
        meetupAt: meetupAt,
        maxPeople: maxPeople,
        verifiedOnly: r.body['verifiedOnly'] == true,
        members: [DemoMember(s.mePerson, pledge, role: 'HOST')],
      )..settleStatus();
      s.pools.insert(0, pool);
      return pool.detail(s);
    }),
    DemoRoute('GET', '/v1/me/pools', (_) {
      final mine = s.pools.where((p) => p.memberFor(s.me.id) != null).toList()
        ..sort((a, b) => a.meetupAt.compareTo(b.meetupAt));
      return {
        'live': [
          for (final p in mine)
            if (p.status == 'LIVE') p.card(s),
        ],
        'upcoming': [
          for (final p in mine)
            if (p.status == 'OPEN' || p.status == 'FUNDED') p.card(s),
        ],
        'hosting': [
          for (final p in mine)
            if (p.hostId == s.me.id && !isClosed(p)) p.card(s),
        ],
        'past': [
          for (final p in mine.reversed)
            if (isClosed(p)) p.card(s),
        ],
      };
    }),
    DemoRoute('GET', '/v1/pools/by-code/$_id', (r) {
      for (final p in s.pools) {
        if (p.id.hashCode.abs().toRadixString(36).toUpperCase() ==
            r.params[0]) {
          return {...p.detail(s), 'shareCode': r.params[0]};
        }
      }
      throw const DemoFailure(404, 'POOL_NOT_FOUND', 'That pool is gone.');
    }),
    DemoRoute('GET', '/v1/pools/$_id', (r) => poolOr404(r.params[0]).detail(s)),
    DemoRoute('GET', '/v1/pools/$_id/share', (r) {
      final pool = poolOr404(r.params[0]);
      if (pool.memberFor(s.me.id) == null) {
        throw const DemoFailure(
          403,
          'NOT_A_MEMBER',
          'Join the pool to share it.',
        );
      }
      final code = pool.id.hashCode.abs().toRadixString(36).toUpperCase();
      final url = 'https://drinkchangu.mtende.tech/p/$code';
      return {
        'code': code,
        'url': url,
        'message':
            "Pooling for ${pool.price.drinkName} at ${pool.buyAt.name}. Chip in: $url",
      };
    }),
    DemoRoute('POST', '/v1/pools/$_id/join', (r) {
      needOnboarding();
      final pool = poolOr404(r.params[0]);
      final pledge = pledgeFrom(r.body);
      if (pool.memberFor(s.me.id) != null) {
        throw const DemoFailure(
          409,
          'ALREADY_IN',
          "You're already in this pool.",
        );
      }
      if (pool.status == 'FUNDED') {
        throw const DemoFailure(
          409,
          'POOL_FUNDED',
          'This glass is already full.',
        );
      }
      if (pool.members.length >= pool.maxPeople) {
        throw const DemoFailure(409, 'POOL_FULL', 'No spots left.');
      }
      if (pool.verifiedOnly && s.me.verificationStatus != 'VERIFIED') {
        throw const DemoFailure(
          403,
          'VERIFICATION_REQUIRED',
          'This pool is for verified people only.',
        );
      }
      final left = math.max(0, pool.priceMwk - pool.pledged);
      if (pledge > left) {
        throw DemoFailure(
          400,
          'PLEDGE_TOO_HIGH',
          'Only MWK $left is still needed.',
        );
      }
      pool.members.add(DemoMember(s.mePerson, pledge));
      pool.party?.roles.putIfAbsent(s.me.id, () => 'MEMBER');
      pool.settleStatus();
      return pool.detail(s);
    }),
    DemoRoute('POST', '/v1/pools/$_id/skip', (r) {
      s.skipped[poolOr404(r.params[0]).id] = now();
      return {'ok': true};
    }),
    DemoRoute('PATCH', '/v1/pools/$_id/pledge', (r) {
      final pool = poolOr404(r.params[0]);
      final mine =
          pool.memberFor(s.me.id) ??
          (throw const DemoFailure(
            403,
            'NOT_A_MEMBER',
            "You're not in this pool.",
          ));
      final pledge = pledgeFrom(r.body);
      if (pledge > mine.pledgeMwk + math.max(0, pool.priceMwk - pool.pledged)) {
        throw const DemoFailure(
          400,
          'PLEDGE_TOO_HIGH',
          "That's more than the bottle still needs.",
        );
      }
      mine.pledgeMwk = pledge;
      pool.settleStatus();
      return pool.detail(s);
    }),
    DemoRoute('POST', '/v1/pools/$_id/leave', (r) {
      final pool = poolOr404(r.params[0]);
      final mine =
          pool.memberFor(s.me.id) ??
          (throw const DemoFailure(
            403,
            'NOT_A_MEMBER',
            "You're not in this pool.",
          ));
      if (mine.role == 'HOST') {
        throw const DemoFailure(
          409,
          'HOST_CANNOT_LEAVE',
          'Hosts stop the pool instead of leaving.',
        );
      }
      pool.members.remove(mine);
      pool.settleStatus();
      return {'late': false};
    }),
    DemoRoute('POST', '/v1/pools/$_id/stop', (r) {
      final pool = poolOr404(r.params[0]);
      if (pool.hostId != s.me.id) {
        throw const DemoFailure(
          403,
          'NOT_HOST',
          'Only the host can stop a pool.',
        );
      }
      pool
        ..status = 'STOPPED'
        ..stopReason = r.body['reason'] as String?;
      return pool.detail(s);
    }),

    // --- verification
    DemoRoute('GET', '/v1/me/verification', (_) {
      // The demo's "admin" approves a few seconds after you send.
      final sent = s.verificationSentAt;
      if (s.me.verificationStatus == 'PENDING' &&
          sent != null &&
          now().difference(sent).inSeconds >= 8) {
        s.me.verificationStatus = 'VERIFIED';
      }
      return {
        'status': s.me.verificationStatus,
        'latest': sent == null
            ? null
            : {
                'id': 'ver-1',
                'status': s.me.verificationStatus == 'VERIFIED'
                    ? 'APPROVED'
                    : 'PENDING',
                'submittedAt': sent.toUtc().toIso8601String(),
                'reviewedAt': null,
                'rejectReason': null,
              },
      };
    }),
    DemoRoute('POST', '/v1/me/verification', (_) {
      if (s.me.verificationStatus == 'VERIFIED' ||
          s.me.verificationStatus == 'PENDING') {
        throw const DemoFailure(
          409,
          'ALREADY_SUBMITTED',
          "You've already sent your photos.",
        );
      }
      Map<String, Object> link(String what) => {
        'url': 'https://api.cloudinary.com/v1_1/demo/image/upload',
        'method': 'POST',
        'headers': <String, String>{},
        'fields': {'public_id': 'verifications/demo/ver-1/$what'},
        'fileField': 'file',
      };
      return {
        'id': 'ver-1',
        'expiresAt': now()
            .add(const Duration(minutes: 15))
            .toUtc()
            .toIso8601String(),
        'uploads': {'id': link('id'), 'selfie': link('selfie')},
      };
    }),
    DemoRoute('POST', '/v1/me/verification/$_id/submit', (_) {
      s.me.verificationStatus = 'PENDING';
      s.verificationSentAt = now();
      return {
        'status': 'PENDING',
        'latest': {
          'id': 'ver-1',
          'status': 'PENDING',
          'submittedAt': now().toUtc().toIso8601String(),
          'reviewedAt': null,
          'rejectReason': null,
        },
      };
    }),

    // --- safety and account
    DemoRoute(
      'GET',
      '/v1/me/blocks',
      (_) => [
        for (final id in s.blocked)
          if (s.person(id) case final p?)
            {'id': p.id, 'name': p.name, 'photoUrl': null, 'blockedAt': null},
      ],
    ),
    DemoRoute('POST', '/v1/users/$_id/block', (r) {
      s.blocked.add(r.params[0]);
      return {'ok': true};
    }),
    DemoRoute('DELETE', '/v1/users/$_id/block', (r) {
      s.blocked.remove(r.params[0]);
      return {'ok': true};
    }),
    DemoRoute('DELETE', '/v1/me', (r) {
      if (r.body['confirm'] != 'DELETE') {
        throw const DemoFailure(
          400,
          'CONFIRM_DELETE',
          'Type DELETE to confirm.',
        );
      }
      s.me
        ..onboarded = false
        ..name = 'Deleted user';
      return {'deleted': true};
    }),

    DemoRoute('POST', '/v1/pools/$_id/chat/ping', (_) => {'ok': true}),

    DemoRoute('POST', '/v1/reports', (r) {
      if (r.body['block'] == true) s.blocked.add('${r.body['userId']}');
      return {
        'id': s.newId('report'),
        'status': 'OPEN',
        'blocked': r.body['block'] == true,
      };
    }),

    // --- notifications
    DemoRoute(
      'GET',
      '/v1/me/notifications',
      (_) => {
        'items': [for (final n in s.notes) n.toJson()],
        'unread': s.notes.where((n) => !n.read).length,
        'drinkAlerts': {
          'today': s.notes.where((n) => n.type == 'DRINK_ALERT').length,
          'limit': 3,
        },
      },
    ),
    DemoRoute('POST', '/v1/me/notifications/read', (r) {
      final ids = (r.body['ids'] as List?)?.cast<String>();
      for (final n in s.notes) {
        if (ids == null || ids.contains(n.id)) n.read = true;
      }
      return {'ok': true};
    }),
  ];
}
