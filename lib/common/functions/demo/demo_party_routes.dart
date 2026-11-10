import 'dart:math' as math;

import 'demo_server.dart';
import 'demo_store.dart';

const _id = '([^/]+)';

/// Parties, the till and check-ins, following the server's rules
/// (parties.rules.ts, till.rules.ts, reputation).
List<DemoRoute> demoPartyRoutes(DemoStore s) {
  DateTime now() => DateTime.now();

  DemoPool pool(String id) =>
      s.pool(id) ??
      (throw const DemoFailure(
        404,
        'POOL_NOT_FOUND',
        "That pool doesn't exist.",
      ));

  DemoParty party(String id) {
    for (final p in s.pools) {
      if (p.party?.id == id) return p.party!;
    }
    throw const DemoFailure(
      404,
      'PARTY_NOT_FOUND',
      "That party doesn't exist.",
    );
  }

  DemoPerson person(String id) => id == s.me.id ? s.mePerson : s.person(id)!;

  Map<String, Object?> partyJson(DemoParty party) {
    final origin = party.rounds.first;
    final mine = party.roles[s.me.id];
    final venue = origin.meetAtPrivateAddress != null
        ? null
        : (origin.meetAt ?? origin.buyAt);
    final canSeeSuggestions = mine == 'HOST' || mine == 'COHOST';
    return {
      'id': party.id,
      'startedAt': party.startedAt.toUtc().toIso8601String(),
      'endedAt': party.ended ? now().toUtc().toIso8601String() : null,
      'live': !party.ended,
      'openToJoin': party.openToJoin,
      'venue': venue?.place,
      'privateAddress': mine != null ? origin.meetAtPrivateAddress : null,
      'hereCount': party.roles.length,
      'members': [
        for (final MapEntry(key: id, value: role) in party.roles.entries)
          {...person(id).brief, 'role': role},
      ],
      'rounds': [
        for (final r in party.rounds)
          if (r.status != 'PROPOSED' ||
              canSeeSuggestions ||
              party.proposedBy[r.id] == s.me.id)
            {
              ...r.card(s),
              'roundNumber': r.roundNumber,
              'proposedById': party.proposedBy[r.id],
            },
      ],
      'me': mine == null ? null : {'role': mine},
    };
  }

  String roleIn(DemoParty party) =>
      party.roles[s.me.id] ??
      (throw const DemoFailure(
        403,
        'NOT_AT_PARTY',
        "You're not at this party.",
      ));

  void manager(DemoParty party) {
    final role = roleIn(party);
    if (role == 'MEMBER') {
      throw const DemoFailure(
        403,
        'NOT_HOST',
        'Only the host or co-host can do that.',
      );
    }
  }

  // --- till
  Map<String, Object?> tillJson(DemoPool p) {
    final counted = [
      for (final m in p.members)
        if (!p.noShow.contains(m.person.id)) m,
    ];
    final total = p.tillPriceMwk ?? p.priceMwk;
    final pledged = counted.fold(0, (sum, m) => sum + m.pledgeMwk);
    final diff = total - pledged;
    final shares = <String, int>{};
    if (counted.isNotEmpty) {
      if (diff >= 0 || pledged == 0) {
        final base = (diff / counted.length).floor();
        var leftover = diff - base * counted.length;
        for (final m in counted) {
          shares[m.person.id] = m.pledgeMwk + base + (leftover-- > 0 ? 1 : 0);
        }
      } else {
        var given = 0;
        for (final m in counted) {
          final amount = (m.pledgeMwk / pledged * total).floor();
          shares[m.person.id] = amount;
          given += amount;
        }
        shares[counted.first.person.id] =
            shares[counted.first.person.id]! + (total - given);
      }
    }
    return {
      'poolId': p.id,
      'drink': {
        'name': p.price.drinkName,
        'category': p.price.category,
        'sizeMl': p.price.sizeMl,
      },
      'listedPriceMwk': p.priceMwk,
      'tillPriceMwk': p.tillPriceMwk,
      'totalMwk': total,
      'differenceMwk': diff,
      'arrivedCount': counted
          .where((m) => p.arrived.contains(m.person.id))
          .length,
      'countedCount': counted.length,
      'waitUntil': p.waitUntil?.toUtc().toIso8601String(),
      'paidAt': p.paidAt?.toUtc().toIso8601String(),
      'people': [
        for (final m in p.members)
          {
            'id': m.person.id,
            'name': m.person.name,
            'photoUrl': null,
            'role': m.role,
            'arrived': p.arrived.contains(m.person.id),
            'noShow': p.noShow.contains(m.person.id),
            'pledgeMwk': m.pledgeMwk,
            'amountMwk': shares[m.person.id] ?? 0,
            'extraMwk':
                (shares[m.person.id] ?? 0) -
                (shares.containsKey(m.person.id) ? m.pledgeMwk : 0),
            'paidMwk': p.paidAt == null ? null : shares[m.person.id],
          },
      ],
    };
  }

  DemoMember tillMember(DemoPool p, {bool managerOnly = false}) {
    final mine =
        p.memberFor(s.me.id) ??
        (throw const DemoFailure(
          403,
          'NOT_A_MEMBER',
          "You're not in this pool.",
        ));
    if (!const ['OPEN', 'FUNDED', 'LIVE'].contains(p.status)) {
      throw const DemoFailure(409, 'POOL_CLOSED', 'This pool is over.');
    }
    if (p.paidAt != null) {
      throw const DemoFailure(
        409,
        'ALREADY_PAID',
        'The till is already settled.',
      );
    }
    if (managerOnly && mine.role == 'MEMBER') {
      throw const DemoFailure(
        403,
        'NOT_HOST',
        'Only the host or co-host can do that.',
      );
    }
    return mine;
  }

  return [
    // --- parties
    DemoRoute('POST', '/v1/pools/$_id/start', (r) {
      final p = pool(r.params[0]);
      if (p.hostId != s.me.id) {
        throw const DemoFailure(
          403,
          'NOT_HOST',
          'Only the host can start the party.',
        );
      }
      if (p.party != null) {
        throw const DemoFailure(
          409,
          'ALREADY_PARTY',
          'This is already part of a party.',
        );
      }
      if (now().isBefore(p.meetupAt.subtract(const Duration(hours: 2)))) {
        throw const DemoFailure(
          409,
          'TOO_EARLY',
          'You can start the party up to 2 hours before the meetup.',
        );
      }
      final party = DemoParty(s.newId('party'));
      for (final m in p.members) {
        party.roles[m.person.id] = m.role == 'HOST' ? 'HOST' : 'MEMBER';
      }
      p
        ..status = 'LIVE'
        ..party = party
        ..roundNumber = 1;
      party.rounds.add(p);
      return partyJson(party);
    }),
    DemoRoute('GET', '/v1/parties/$_id', (r) => partyJson(party(r.params[0]))),
    DemoRoute('PATCH', '/v1/parties/$_id', (r) {
      final p = party(r.params[0]);
      if (roleIn(p) != 'HOST') {
        throw const DemoFailure(403, 'NOT_HOST', 'Only the host can do that.');
      }
      if (r.body['openToJoin'] is bool) {
        p.openToJoin = r.body['openToJoin'] as bool;
      }
      return partyJson(p);
    }),
    DemoRoute('POST', '/v1/parties/$_id/rounds', (r) {
      final p = party(r.params[0]);
      final role = roleIn(p);
      if (p.ended) {
        throw const DemoFailure(409, 'PARTY_CLOSED', 'This party is over.');
      }
      final origin = p.rounds.first;
      final price =
          origin.buyAt.prices
              .where((x) => x.id == r.body['venuePriceId'])
              .firstOrNull ??
          (throw const DemoFailure(
            404,
            'PRICE_NOT_FOUND',
            'That price is no longer listed.',
          ));
      final pledge = (r.body['pledgeMwk'] as num).toInt();
      final round = DemoPool(
        id: s.newId('round'),
        price: price,
        buyAt: origin.buyAt,
        meetAt: origin.meetAt,
        meetupAt: now().add(const Duration(minutes: 20)),
        maxPeople: (r.body['maxPeople'] as num?)?.toInt() ?? 10,
        status: role == 'MEMBER' ? 'PROPOSED' : 'OPEN',
        party: p,
        roundNumber: p.rounds.length + 1,
        members: [
          DemoMember(
            s.mePerson,
            math.min(pledge, price.priceMwk),
            role: 'HOST',
          ),
        ],
      )..settleStatus();
      if (role == 'MEMBER') p.proposedBy[round.id] = s.me.id;
      p.rounds.add(round);
      s.pools.add(round);
      return {...round.card(s), 'roundNumber': round.roundNumber};
    }),
    DemoRoute('POST', '/v1/parties/$_id/rounds/$_id/confirm', (r) {
      final p = party(r.params[0]);
      manager(p);
      final round = pool(r.params[1]);
      round.status = 'OPEN';
      round.settleStatus();
      return round.card(s);
    }),
    DemoRoute('DELETE', '/v1/parties/$_id/rounds/$_id', (r) {
      final p = party(r.params[0]);
      manager(p);
      final round = pool(r.params[1]);
      round.status = 'STOPPED';
      p.rounds.remove(round);
      return {'ok': true};
    }),
    DemoRoute('POST', '/v1/parties/$_id/end', (r) {
      final p = party(r.params[0]);
      if (roleIn(p) != 'HOST') {
        throw const DemoFailure(
          403,
          'NOT_HOST',
          'Only the host can end the party.',
        );
      }
      p.ended = true;
      for (final round in p.rounds) {
        if (round.status != 'STOPPED') round.status = 'ENDED';
      }
      return {'ok': true};
    }),
    DemoRoute('POST', '/v1/parties/$_id/leave', (r) {
      final p = party(r.params[0]);
      if (roleIn(p) == 'HOST') {
        throw const DemoFailure(
          409,
          'USE_END_PARTY',
          'Hosts end the party instead.',
        );
      }
      p.roles.remove(s.me.id);
      return {'ok': true};
    }),

    // --- till
    DemoRoute('GET', '/v1/pools/$_id/till', (r) {
      final p = pool(r.params[0]);
      if (p.memberFor(s.me.id) == null) {
        throw const DemoFailure(
          403,
          'NOT_A_MEMBER',
          "You're not in this pool.",
        );
      }
      return tillJson(p);
    }),
    DemoRoute('POST', '/v1/pools/$_id/till/arrive', (r) {
      final p = pool(r.params[0]);
      tillMember(p);
      p.arrived.add(s.me.id);
      // In the demo, everyone else turns up a moment later.
      for (final m in p.members) {
        if (m.person.id != 'p-thoko' && m.person.id != 'p-limbani') {
          p.arrived.add(m.person.id);
        }
      }
      return tillJson(p);
    }),
    DemoRoute('PUT', '/v1/pools/$_id/till/price', (r) {
      final p = pool(r.params[0]);
      tillMember(p, managerOnly: true);
      p.tillPriceMwk = (r.body['tillPriceMwk'] as num).toInt();
      p.price.priceMwk = p.tillPriceMwk!;
      return tillJson(p);
    }),
    DemoRoute('POST', '/v1/pools/$_id/till/resolve', (r) {
      final p = pool(r.params[0]);
      tillMember(p, managerOnly: true);
      final missing = [
        for (final m in p.members)
          if (!p.arrived.contains(m.person.id) &&
              !p.noShow.contains(m.person.id))
            m.person.id,
      ];
      switch (r.body['option']) {
        case 'SPLIT':
          if (missing.isEmpty) {
            throw const DemoFailure(409, 'NOBODY_MISSING', "Everyone's here.");
          }
          p.noShow.addAll(missing);
        case 'WAIT':
          p.waitUntil = now().add(const Duration(minutes: 10));
        case 'STOP':
          p.status = 'STOPPED';
        case 'SWAP':
          throw const DemoFailure(
            400,
            'SWAP_SAME_TILL',
            'Swap to a drink listed at the same place.',
          );
      }
      return tillJson(p);
    }),
    DemoRoute('POST', '/v1/pools/$_id/till/paid', (r) {
      final p = pool(r.params[0]);
      tillMember(p, managerOnly: true);
      final missing = p.members.where(
        (m) =>
            !p.arrived.contains(m.person.id) && !p.noShow.contains(m.person.id),
      );
      if (missing.isNotEmpty) {
        throw const DemoFailure(
          409,
          'NOT_EVERYONE_HERE',
          "Sort out who's missing before paying.",
        );
      }
      p.paidAt = now();
      return tillJson(p);
    }),

    // --- check-in
    DemoRoute('GET', '/v1/pools/$_id/checkin', (r) {
      final p = pool(r.params[0]);
      if (p.memberFor(s.me.id) == null) {
        throw const DemoFailure(
          403,
          'NOT_AN_ATTENDEE',
          "You weren't in this pool.",
        );
      }
      final mine = p.checkins[s.me.id] ?? const {};
      return {
        'poolId': p.id,
        'drink': {'name': p.price.drinkName, 'category': p.price.category},
        'meetupAt': p.meetupAt.toUtc().toIso8601String(),
        'people': [
          for (final m in p.members)
            if (m.person.id != s.me.id)
              {
                ...m.person.brief,
                'role': m.role,
                'pledgeMwk': m.pledgeMwk,
                'knownFromTill': p.noShow.contains(m.person.id)
                    ? 'NO_SHOW'
                    : p.arrived.contains(m.person.id)
                    ? 'SHOWED'
                    : null,
                'myReport': mine[m.person.id] == null
                    ? null
                    : {
                        'came': mine[m.person.id]!.came,
                        'stars': mine[m.person.id]!.stars,
                      },
              },
        ],
        'me': {
          'rating': {'average': s.me.ratingAverage, 'count': s.me.ratingCount},
          'reliability': {'showed': 1, 'total': 1},
        },
      };
    }),
    DemoRoute('PUT', '/v1/pools/$_id/checkin', (r) {
      final p = pool(r.params[0]);
      final reports = p.checkins.putIfAbsent(s.me.id, () => {});
      for (final report in (r.body['reports'] as List).cast<Map>()) {
        reports['${report['userId']}'] = (
          came: report['came'] == true,
          stars: (report['stars'] as num?)?.toInt(),
        );
      }
      return {'saved': reports.length};
    }),
  ];
}
