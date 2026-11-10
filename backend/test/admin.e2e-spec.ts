import {
  createTestApp,
  inHours,
  resetDatabase,
  seedVenues,
  signUp,
  userId,
  type TestContext,
} from './test-app.js';

describe('Admin dashboard API (e2e)', () => {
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
    for (const uid of ['admin', 'chikondi', 'luka', 'tawonga']) {
      await signUp(ctx, uid);
      ids[uid] = await userId(ctx, uid);
    }
    venues = await seedVenues(ctx, 'chikondi');
  });

  const newPool = async (host = 'chikondi') =>
    (
      await ctx
        .api(host)
        .post('/v1/pools', {
          venuePriceId: venues.gordons,
          meetAt: { kind: 'venue', venueId: venues.barId },
          meetupAt: inHours(4),
          maxPeople: 6,
          pledgeMwk: 9_000,
        })
        .expect(201)
    ).body.id as string;

  it('is closed to everyone who is not an admin', async () => {
    for (const path of [
      '/v1/admin/stats',
      '/v1/admin/reports',
      '/v1/admin/users',
      '/v1/admin/venues',
    ]) {
      expect((await ctx.api('luka').get(path).expect(403)).body.code).toBe(
        'NOT_ADMIN',
      );
    }
  });

  it('shows the numbers that need attention', async () => {
    await newPool();
    await ctx
      .api('luka')
      .post('/v1/reports', { userId: ids['chikondi'], reason: 'SPAM' })
      .expect(201);
    const stats = await ctx.api('admin').get('/v1/admin/stats').expect(200);
    expect(stats.body).toEqual({
      users: { total: 4, onboarded: 4, verified: 0, banned: 0 },
      queues: { pendingVerifications: 0, openReports: 1, unverifiedVenues: 2 },
      pools: { open: 1, createdLast24h: 1, partiesLive: 0 },
    });
  });

  it('works through reports: dismiss one, act on another with a ban', async () => {
    const pool = await newPool();
    await ctx
      .api('luka')
      .post(`/v1/pools/${pool}/join`, { pledgeMwk: 5_000 })
      .expect(201);
    await ctx
      .api('tawonga')
      .post('/v1/reports', { userId: ids['luka'], reason: 'SPAM' })
      .expect(201);
    await ctx
      .api('luka')
      .post('/v1/reports', {
        userId: ids['chikondi'],
        poolId: pool,
        reason: 'UNSAFE',
        note: 'Aggressive',
      })
      .expect(201);

    const open = (await ctx.api('admin').get('/v1/admin/reports').expect(200))
      .body;
    expect(open).toHaveLength(2);
    const unsafe = open.find((r: { reason: string }) => r.reason === 'UNSAFE');
    expect(unsafe).toMatchObject({
      reporter: { name: 'Luka' },
      subject: { name: 'Chikondi', reportsAboutThem: 1 },
      pool: { drinkName: "Gordon's London Dry Gin" },
    });

    const spam = open.find((r: { reason: string }) => r.reason === 'SPAM');
    await ctx
      .api('admin')
      .post(`/v1/admin/reports/${spam.id}/resolve`, { outcome: 'DISMISSED' })
      .expect(201);
    const again = await ctx
      .api('admin')
      .post(`/v1/admin/reports/${spam.id}/resolve`, { outcome: 'DISMISSED' })
      .expect(409);
    expect(again.body.code).toBe('ALREADY_RESOLVED');

    await ctx
      .api('admin')
      .post(`/v1/admin/reports/${unsafe.id}/resolve`, {
        outcome: 'ACTIONED',
        note: 'Confirmed by two people',
        ban: true,
      })
      .expect(201);
    // The host is suspended: their pool stops, members hear, they're locked out.
    expect(
      (await ctx.api('chikondi').get('/v1/me').expect(403)).body.code,
    ).toBe('BANNED');
    expect(
      (await ctx.prisma.pool.findUniqueOrThrow({ where: { id: pool } })).status,
    ).toBe('STOPPED');
    const lukaInbox = await ctx
      .api('luka')
      .get('/v1/me/notifications')
      .expect(200);
    expect(lukaInbox.body.items[0]).toMatchObject({
      type: 'POOL_STOPPED',
      body: "The host's account was suspended. No money changed hands.",
    });
    expect(ctx.chat.chats.get(pool)?.closed).toBe(true);
    expect(
      (
        await ctx
          .api('admin')
          .get('/v1/admin/reports?status=ACTIONED')
          .expect(200)
      ).body,
    ).toHaveLength(1);
  });

  it('finds people, bans and unbans them, but never other admins', async () => {
    const pool = await newPool('tawonga');
    await ctx
      .api('luka')
      .post(`/v1/pools/${pool}/join`, { pledgeMwk: 5_000 })
      .expect(201);

    const found = await ctx
      .api('admin')
      .get('/v1/admin/users?q=Luk')
      .expect(200);
    expect(found.body.map((u: { name: string }) => u.name)).toEqual(['Luka']);
    const detail = await ctx
      .api('admin')
      .get(`/v1/admin/users/${ids['luka']}`)
      .expect(200);
    expect(detail.body).toMatchObject({
      name: 'Luka',
      isAdmin: false,
      banned: null,
      counts: { poolsJoined: 1 },
    });

    const banned = await ctx
      .api('admin')
      .post(`/v1/admin/users/${ids['luka']}/ban`, { reason: 'Fake profile' })
      .expect(201);
    expect(banned.body.banned.reason).toBe('Fake profile');
    // Luka is taken out of the pool they joined.
    const member = await ctx.prisma.poolMember.findUniqueOrThrow({
      where: { poolId_userId: { poolId: pool, userId: ids['luka']! } },
    });
    expect(member.status).toBe('LEFT');

    await ctx
      .api('admin')
      .post(`/v1/admin/users/${ids['luka']}/unban`)
      .expect(201);
    await ctx.api('luka').get('/v1/me').expect(200);

    expect(
      (
        await ctx
          .api('admin')
          .post(`/v1/admin/users/${ids['admin']}/ban`, { reason: 'oops' })
          .expect(400)
      ).body.code,
    ).toBe('CANT_BAN_SELF');
  });

  it('verifies, edits and deletes venues and prices', async () => {
    const unverified = await ctx
      .api('admin')
      .get('/v1/admin/venues?verified=false')
      .expect(200);
    expect(unverified.body).toHaveLength(2);

    const verified = await ctx
      .api('admin')
      .patch(`/v1/admin/venues/${venues.barId}`, {
        verified: true,
        area: 'Area 47',
      })
      .expect(200);
    expect(verified.body).toMatchObject({ verified: true, area: 'Area 47' });
    const price = await ctx
      .api('admin')
      .patch(`/v1/admin/prices/${venues.lager}`, {
        priceMwk: 31_000,
        verified: true,
      })
      .expect(200);
    expect(price.body).toMatchObject({ priceMwk: 31_000, verified: true });

    await newPool();
    const inUse = await ctx
      .api('admin')
      .delete(`/v1/admin/venues/${venues.shopId}`)
      .expect(409);
    expect(inUse.body.code).toBe('VENUE_IN_USE');
    await ctx
      .api('admin')
      .delete(`/v1/admin/prices/${venues.malawiGin}`)
      .expect(204);
    const shop = await ctx
      .api('admin')
      .get('/v1/admin/venues?q=Chipiku')
      .expect(200);
    expect(shop.body[0].prices).toHaveLength(1);
  });
});
