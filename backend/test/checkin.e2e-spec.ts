import {
  AREA_47,
  createTestApp,
  inHours,
  resetDatabase,
  seedVenues,
  signUp,
  userId,
  type TestContext,
} from './test-app.js';

describe('Check-in, ratings and reliability (e2e)', () => {
  let ctx: TestContext;
  let venues: Awaited<ReturnType<typeof seedVenues>>;
  let poolId: string;
  const ids: Record<string, string> = {};

  beforeAll(async () => {
    ctx = await createTestApp();
  });
  afterAll(async () => {
    await ctx.app.close();
  });

  /** A finished night: everyone but Luka showed up at the till, then the party started. */
  beforeEach(async () => {
    await resetDatabase(ctx.prisma);
    for (const uid of [
      'chikondi',
      'tawonga',
      'kondwani',
      'alinafe',
      'luka',
      'stranger',
    ]) {
      await signUp(ctx, uid);
      ids[uid] = await userId(ctx, uid);
    }
    venues = await seedVenues(ctx, 'chikondi');
    poolId = (
      await ctx
        .api('chikondi')
        .post('/v1/pools', {
          venuePriceId: venues.gordons,
          meetAt: { kind: 'venue', venueId: venues.barId },
          meetupAt: inHours(3),
          maxPeople: 6,
          pledgeMwk: 9_000,
        })
        .expect(201)
    ).body.id;
    for (const [uid, pledge] of [
      ['tawonga', 9_000],
      ['kondwani', 9_000],
      ['alinafe', 9_000],
      ['luka', 9_000],
    ] as const) {
      await ctx
        .api(uid)
        .post(`/v1/pools/${poolId}/join`, { pledgeMwk: pledge })
        .expect(201);
    }
  });

  const finishNight = async () => {
    for (const uid of ['chikondi', 'tawonga', 'kondwani', 'alinafe']) {
      await ctx.api(uid).post(`/v1/pools/${poolId}/till/arrive`).expect(201);
    }
    await ctx
      .api('chikondi')
      .post(`/v1/pools/${poolId}/till/resolve`, { option: 'SPLIT' })
      .expect(201);
    await ctx.prisma.pool.update({
      where: { id: poolId },
      data: { meetupAt: inHours(1) },
    });
    await ctx.api('chikondi').post(`/v1/pools/${poolId}/start`).expect(201);
  };
  const rate = (uid: string, reports: object[]) =>
    ctx.api(uid).put(`/v1/pools/${poolId}/checkin`, { reports });

  it('only opens once the meetup has happened', async () => {
    const res = await ctx
      .api('tawonga')
      .get(`/v1/pools/${poolId}/checkin`)
      .expect(409);
    expect(res.body.code).toBe('NOT_HAPPENED');
  });

  it('shows who to rate, using what the till already knows', async () => {
    await finishNight();
    const sheet = await ctx
      .api('tawonga')
      .get(`/v1/pools/${poolId}/checkin`)
      .expect(200);
    expect(sheet.body.people).toHaveLength(4);
    const byName = Object.fromEntries(
      sheet.body.people.map((p: { name: string; knownFromTill: string }) => [
        p.name,
        p.knownFromTill,
      ]),
    );
    expect(byName).toEqual({
      Chikondi: 'SHOWED',
      Kondwani: 'SHOWED',
      Alinafe: 'SHOWED',
      Luka: 'NO_SHOW',
    });

    const luka = await ctx
      .api('luka')
      .get(`/v1/pools/${poolId}/checkin`)
      .expect(409);
    expect(luka.body.code).toBe('MARKED_NO_SHOW');
    const outsider = await ctx
      .api('stranger')
      .get(`/v1/pools/${poolId}/checkin`)
      .expect(403);
    expect(outsider.body.code).toBe('NOT_A_MEMBER');
  });

  it("refuses self-ratings and rating people who didn't come", async () => {
    await finishNight();
    expect(
      (
        await rate('tawonga', [
          { userId: ids['tawonga'], came: true, stars: 5 },
        ]).expect(400)
      ).body.code,
    ).toBe('CANT_RATE_SELF');
    expect(
      (
        await rate('tawonga', [
          { userId: ids['luka'], came: false, stars: 1 },
        ]).expect(400)
      ).body.code,
    ).toBe('NO_STARS_FOR_NO_SHOW');
    expect(
      (
        await rate('tawonga', [{ userId: ids['stranger'], came: true }]).expect(
          400,
        )
      ).body.code,
    ).toBe('NOT_A_MEMBER');
  });

  it('keeps ratings anonymous: the average appears only from 3 ratings', async () => {
    await finishNight();
    await rate('tawonga', [
      { userId: ids['chikondi'], came: true, stars: 5 },
      { userId: ids['luka'], came: false },
    ]).expect(200);
    await rate('kondwani', [
      { userId: ids['chikondi'], came: true, stars: 5 },
    ]).expect(200);

    const two = await ctx
      .api('stranger')
      .get(`/v1/users/${ids['chikondi']}`)
      .expect(200);
    expect(two.body.rating).toEqual({ average: null, count: 2 });

    await rate('alinafe', [
      { userId: ids['chikondi'], came: true, stars: 4 },
    ]).expect(200);
    const three = await ctx
      .api('stranger')
      .get(`/v1/users/${ids['chikondi']}`)
      .expect(200);
    expect(three.body.rating).toEqual({ average: 4.7, count: 3 });
    expect(three.body.reliability).toEqual({ showed: 1, total: 1 });

    // Changing your mind replaces your earlier rating rather than adding one.
    await rate('alinafe', [
      { userId: ids['chikondi'], came: true, stars: 5 },
    ]).expect(200);
    const changed = await ctx
      .api('stranger')
      .get(`/v1/users/${ids['chikondi']}`)
      .expect(200);
    expect(changed.body.rating).toEqual({ average: 5, count: 3 });
  });

  it('counts the till no-show against reliability', async () => {
    await finishNight();
    const luka = await ctx
      .api('stranger')
      .get(`/v1/users/${ids['luka']}`)
      .expect(200);
    expect(luka.body.reliability).toEqual({ showed: 0, total: 1 });
    const pool = await ctx
      .api('chikondi')
      .get(`/v1/pools/${poolId}`)
      .expect(200);
    const lukaRow = pool.body.members.find(
      (m: { id: string }) => m.id === ids['luka'],
    );
    expect(lukaRow.reliability).toEqual({ showed: 0, total: 1 });
  });

  it('counts leaving inside the 2-hour cutoff as a no-show once the meetup happens', async () => {
    await ctx.prisma.pool.update({
      where: { id: poolId },
      data: { meetupAt: inHours(1) },
    });
    await ctx.api('luka').post(`/v1/pools/${poolId}/leave`).expect(201);
    await ctx.api('chikondi').post(`/v1/pools/${poolId}/start`).expect(201);
    const me = await ctx.api('luka').get('/v1/me').expect(200);
    expect(me.body.reliability).toEqual({ showed: 0, total: 1 });
  });

  it("shows the host's rating and the crew average on deck cards", async () => {
    await finishNight();
    for (const uid of ['tawonga', 'kondwani', 'alinafe']) {
      const others = ['chikondi', 'tawonga', 'kondwani', 'alinafe'].filter(
        (o) => o !== uid,
      );
      await rate(
        uid,
        others.map((o) => ({ userId: ids[o], came: true, stars: 5 })),
      ).expect(200);
    }
    await rate(
      'chikondi',
      ['tawonga', 'kondwani', 'alinafe'].map((o) => ({
        userId: ids[o],
        came: true,
        stars: 4,
      })),
    ).expect(200);

    await ctx
      .api('chikondi')
      .post('/v1/pools', {
        venuePriceId: venues.malawiGin,
        meetAt: { kind: 'venue', venueId: venues.barId },
        meetupAt: inHours(5),
        maxPeople: 4,
        pledgeMwk: 2_000,
      })
      .expect(201);
    const deck = await ctx
      .api('stranger')
      .get(`/v1/pools/feed?lat=${AREA_47.lat}&lng=${AREA_47.lng}`)
      .expect(200);
    expect(deck.body).toHaveLength(1);
    expect(deck.body[0].host.rating).toEqual({ average: 5, count: 3 });
    expect(deck.body[0].crewRating).toBe(5);
  });
});
