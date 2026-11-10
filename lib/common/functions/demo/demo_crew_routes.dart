import 'demo_server.dart';
import 'demo_store.dart';

const _id = '([^/]+)';

/// Friends, crews, invites and "drink again", like crews.service.ts.
List<DemoRoute> demoCrewRoutes(DemoStore s) {
  DemoPerson person(String id) => id == s.me.id ? s.mePerson : s.person(id)!;

  Map<String, Object?> crewJson(String id) {
    final crew = s.crews[id]!;
    final rated = [
      for (final m in crew.members)
        if (m != s.me.id) person(m),
    ];
    final stars = rated
        .where((p) => p.rating != null && p.ratings >= 3)
        .map((p) => p.rating!)
        .toList();
    return {
      'id': id,
      'name': crew.name,
      'isOwner': crew.owner == s.me.id,
      'members': [for (final m in crew.members) person(m).brief],
      'rating': stars.length < 2
          ? null
          : {
              'average':
                  (stars.reduce((a, b) => a + b) / stars.length * 10).round() /
                  10,
              'count': stars.length,
            },
      'lastOutAt': DateTime.now()
          .subtract(const Duration(days: 3))
          .toUtc()
          .toIso8601String(),
    };
  }

  List<Map<String, Object?>> friends() {
    final found = <String, Map<String, Object?>>{};
    for (final pool in s.pools) {
      if (pool.memberFor(s.me.id) == null) continue;
      for (final m in pool.members) {
        if (m.person.id == s.me.id) continue;
        final f = found.putIfAbsent(
          m.person.id,
          () => {...m.person.brief, 'poolsTogether': 0, 'lastTogetherAt': null},
        );
        f['poolsTogether'] = (f['poolsTogether']! as int) + 1;
        f['lastTogetherAt'] = pool.meetupAt.toUtc().toIso8601String();
      }
    }
    for (final crew in s.crews.values) {
      for (final id in crew.members) {
        if (id != s.me.id) {
          found.putIfAbsent(
            id,
            () => {
              ...person(id).brief,
              'poolsTogether': 0,
              'lastTogetherAt': null,
            },
          );
        }
      }
    }
    return found.values.where((f) => !s.blocked.contains(f['id'])).toList();
  }

  /// Everyone who came, if the demo user rated all of them 4+.
  ({bool eligible, List<DemoPerson> people}) drinkAgain(DemoPool pool) {
    final came = [
      for (final m in pool.members)
        if (m.person.id != s.me.id &&
            !pool.noShow.contains(m.person.id) &&
            pool.arrived.contains(m.person.id))
          m.person,
    ];
    final mine = pool.checkins[s.me.id] ?? const {};
    final eligible =
        came.length >= 2 &&
        came.every(
          (p) => (mine[p.id]?.came ?? false) && (mine[p.id]?.stars ?? 0) >= 4,
        );
    return (eligible: eligible, people: came);
  }

  return [
    DemoRoute('GET', '/v1/me/friends', (_) => friends()),
    DemoRoute(
      'GET',
      '/v1/me/crews',
      (_) => [
        for (final MapEntry(key: id, value: crew) in s.crews.entries)
          if (crew.members.contains(s.me.id)) crewJson(id),
      ],
    ),
    DemoRoute('POST', '/v1/crews', (r) {
      final ids = (r.body['memberIds'] as List).cast<String>();
      if (ids.isEmpty) {
        throw const DemoFailure(
          400,
          'VALIDATION_FAILED',
          'Pick at least one friend.',
        );
      }
      final id = s.newId('crew');
      s.crews[id] = (
        name: '${r.body['name']}',
        members: [s.me.id, ...ids],
        owner: s.me.id,
      );
      return crewJson(id);
    }),
    DemoRoute('POST', '/v1/crews/$_id/leave', (r) {
      final crew =
          s.crews[r.params[0]] ??
          (throw const DemoFailure(
            404,
            'CREW_NOT_FOUND',
            "That crew doesn't exist.",
          ));
      if (crew.owner == s.me.id) {
        throw const DemoFailure(
          409,
          'OWNER_CANNOT_LEAVE',
          'Owners delete the crew instead.',
        );
      }
      crew.members.remove(s.me.id);
      return {'ok': true};
    }),
    DemoRoute('DELETE', '/v1/crews/$_id', (r) {
      s.crews.remove(r.params[0]);
      return {'ok': true};
    }),
    DemoRoute('GET', '/v1/pools/$_id/drink-again', (r) {
      final offer = drinkAgain(s.pool(r.params[0])!);
      return {
        'eligible': offer.eligible,
        'people': [for (final p in offer.people) p.brief],
      };
    }),
    DemoRoute('POST', '/v1/pools/$_id/save-crew', (r) {
      final offer = drinkAgain(s.pool(r.params[0])!);
      if (!offer.eligible) {
        throw const DemoFailure(
          409,
          'NOT_ELIGIBLE',
          'Everyone who came has to rate each other 4 stars or more first.',
        );
      }
      final id = s.newId('crew');
      s.crews[id] = (
        name: '${r.body['name']}',
        members: [s.me.id, for (final p in offer.people) p.id],
        owner: s.me.id,
      );
      return crewJson(id);
    }),
    DemoRoute(
      'GET',
      '/v1/me/invites',
      (_) => [
        for (final MapEntry(key: poolId, value: from) in s.invites.entries)
          if (s.pool(poolId) case final pool?
              when pool.status == 'OPEN' && pool.memberFor(s.me.id) == null)
            {
              'invitedBy': {
                'id': from,
                'name': person(from).name,
                'photoUrl': null,
              },
              'pool': pool.card(s),
            },
      ],
    ),
    DemoRoute('POST', '/v1/pools/$_id/invites', (r) {
      final pool = s.pool(r.params[0])!;
      final mine = pool.memberFor(s.me.id);
      if (mine == null || mine.role == 'MEMBER') {
        throw const DemoFailure(
          403,
          'NOT_HOST',
          'Only the host or co-host can invite people.',
        );
      }
      return {'invited': (r.body['userIds'] as List).length};
    }),
    DemoRoute('POST', '/v1/pools/$_id/invites/decline', (r) {
      s.invites.remove(r.params[0]);
      return {'ok': true};
    }),
  ];
}
