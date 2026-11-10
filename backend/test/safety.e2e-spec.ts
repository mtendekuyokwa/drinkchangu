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

describe('Blocking and reporting (e2e)', () => {
  let ctx: TestContext;
  let venues: Awaited<ReturnType<typeof seedVenues>>;
  const ids: Record<string, string> = {};

  beforeAll(async () => {
    ctx = await createTestApp();
  });
  afterAll(async () => {
    await ctx.app.close();
  });
  beforeEach(async () => {
    await resetDatabase(ctx.prisma);
    for (const uid of ['chikondi', 'luka', 'tawonga']) {
      await signUp(ctx, uid);
      ids[uid] = await userId(ctx, uid);
    }
    venues = await seedVenues(ctx, 'chikondi');
  });

  const newPool = async () =>
    (
      await ctx
        .api('chikondi')
        .post('/v1/pools', {
          venuePriceId: venues.gordons,
          meetAt: { kind: 'venue', venueId: venues.barId },
          meetupAt: inHours(4),
          maxPeople: 6,
          pledgeMwk: 9_000,
        })
        .expect(201)
    ).body.id as string;
  const deck = (uid: string) =>
    ctx
      .api(uid)
      .get(`/v1/pools/feed?lat=${AREA_47.lat}&lng=${AREA_47.lng}`)
      .expect(200);

  it("hides each other's pools both ways once someone blocks", async () => {
    const pool = await newPool();
    expect((await deck('luka')).body).toHaveLength(1);

    await ctx
      .api('chikondi')
      .post(`/v1/users/${ids['luka']}/block`)
      .expect(204);
    expect((await deck('luka')).body).toHaveLength(0);
    expect(
      (await ctx.api('luka').get(`/v1/pools/${pool}`).expect(404)).body.code,
    ).toBe('POOL_NOT_FOUND');
    await ctx
      .api('luka')
      .post(`/v1/pools/${pool}/join`, { pledgeMwk: 1_000 })
      .expect(404);
    // Tawonga isn't involved and still sees it.
    expect((await deck('tawonga')).body).toHaveLength(1);

    const blocks = await ctx.api('chikondi').get('/v1/me/blocks').expect(200);
    expect(blocks.body.map((b: { name: string }) => b.name)).toEqual(['Luka']);
    // Luka can't see that Chikondi blocked them.
    expect(
      (await ctx.api('luka').get('/v1/me/blocks').expect(200)).body,
    ).toEqual([]);

    await ctx
      .api('chikondi')
      .delete(`/v1/users/${ids['luka']}/block`)
      .expect(204);
    expect((await deck('luka')).body).toHaveLength(1);
  });

  it('drops blocked people from friends, so they cannot be invited', async () => {
    const pool = await newPool();
    await ctx
      .api('luka')
      .post(`/v1/pools/${pool}/join`, { pledgeMwk: 1_000 })
      .expect(201);
    expect(
      (await ctx.api('chikondi').get('/v1/me/friends').expect(200)).body,
    ).toHaveLength(1);

    await ctx
      .api('luka')
      .post(`/v1/users/${ids['chikondi']}/block`)
      .expect(204);
    expect(
      (await ctx.api('chikondi').get('/v1/me/friends').expect(200)).body,
    ).toHaveLength(0);
    const next = await newPool();
    const invite = await ctx
      .api('chikondi')
      .post(`/v1/pools/${next}/invites`, { userIds: [ids['luka']] })
      .expect(403);
    expect(invite.body.code).toBe('NOT_FRIENDS');
  });

  it("doesn't let people block themselves", async () => {
    const res = await ctx
      .api('luka')
      .post(`/v1/users/${ids['luka']}/block`)
      .expect(400);
    expect(res.body.code).toBe('CANT_BLOCK_SELF');
  });

  it('files a report about a shared pool and can block at the same time', async () => {
    const pool = await newPool();
    await ctx
      .api('luka')
      .post(`/v1/pools/${pool}/join`, { pledgeMwk: 1_000 })
      .expect(201);

    const report = await ctx
      .api('luka')
      .post('/v1/reports', {
        userId: ids['chikondi'],
        poolId: pool,
        reason: 'HARASSMENT',
        note: 'Rude in chat',
        block: true,
      })
      .expect(201);
    expect(report.body).toMatchObject({ status: 'OPEN', blocked: true });
    expect((await deck('luka')).body).toHaveLength(0);

    const wrongPool = await ctx
      .api('tawonga')
      .post('/v1/reports', {
        userId: ids['chikondi'],
        poolId: pool,
        reason: 'SPAM',
      })
      .expect(400);
    expect(wrongPool.body.code).toBe('NOT_IN_POOL');
    const self = await ctx
      .api('luka')
      .post('/v1/reports', { userId: ids['luka'], reason: 'SPAM' })
      .expect(400);
    expect(self.body.code).toBe('CANT_REPORT_SELF');
  });

  it('limits reports to 10 a day', async () => {
    for (let i = 0; i < 10; i += 1) {
      await ctx
        .api('luka')
        .post('/v1/reports', { userId: ids['tawonga'], reason: 'SPAM' })
        .expect(201);
    }
    const res = await ctx
      .api('luka')
      .post('/v1/reports', { userId: ids['tawonga'], reason: 'SPAM' })
      .expect(409);
    expect(res.body.code).toBe('TOO_MANY_REPORTS');
  });
});
