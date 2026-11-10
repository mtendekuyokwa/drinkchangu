import {
  createTestApp,
  resetDatabase,
  signUp,
  AREA_47,
  type TestContext,
} from './test-app.js';

const inHours = (h: number) =>
  new Date(Date.now() + h * 60 * 60 * 1000).toISOString();

describe('Venues & pools (e2e)', () => {
  let ctx: TestContext;
  let gordonsPriceId: string;
  let mafunoId: string;

  beforeAll(async () => {
    ctx = await createTestApp();
  });
  afterAll(async () => {
    await ctx.app.close();
  });

  beforeEach(async () => {
    await resetDatabase(ctx.prisma);
    for (const uid of ['chikondi', 'tawonga', 'kondwani', 'luka', 'faraway']) {
      await signUp(ctx, uid);
    }
    const chipiku = await ctx
      .api('chikondi')
      .post('/v1/venues', {
        name: 'Chipiku, Area 47',
        type: 'SHOP',
        area: 'Area 47',
        ...AREA_47,
        prices: [
          {
            drinkName: "Gordon's London Dry Gin",
            category: 'GIN',
            sizeMl: 750,
            priceMwk: 45_000,
          },
        ],
      })
      .expect(201);
    gordonsPriceId = chipiku.body.prices[0].id;
    const mafuno = await ctx
      .api('chikondi')
      .post('/v1/venues', {
        name: 'Mafuno Lodge',
        type: 'BAR',
        lat: -13.95,
        lng: 33.8,
      })
      .expect(201);
    mafunoId = mafuno.body.id;
  });

  const createGinPool = (overrides: object = {}) =>
    ctx.api('chikondi').post('/v1/pools', {
      venuePriceId: gordonsPriceId,
      meetAt: { kind: 'venue', venueId: mafunoId },
      meetupAt: inHours(5),
      maxPeople: 6,
      pledgeMwk: 9_000,
      ...overrides,
    });

  describe('venues', () => {
    it('lists nearby venues with prices, filtered by drink', async () => {
      const res = await ctx
        .api('luka')
        .get(
          `/v1/venues/nearby?lat=${AREA_47.lat}&lng=${AREA_47.lng}&category=GIN`,
        )
        .expect(200);
      expect(res.body).toHaveLength(1);
      expect(res.body[0]).toMatchObject({
        name: 'Chipiku, Area 47',
        verified: false,
        distanceKm: 0,
      });
      expect(res.body[0].prices[0]).toMatchObject({
        priceMwk: 45_000,
        verified: false,
      });
    });

    it('verifies a price once someone else confirms it, and resets it when it changes', async () => {
      const confirmed = await ctx
        .api('luka')
        .post(`/v1/venues/prices/${gordonsPriceId}/confirm`)
        .expect(201);
      expect(confirmed.body.verified).toBe(true);

      const venueId = (
        await ctx.prisma.venuePrice.findUniqueOrThrow({
          where: { id: gordonsPriceId },
        })
      ).venueId;
      const changed = await ctx
        .api('tawonga')
        .post(`/v1/venues/${venueId}/prices`, {
          drinkName: "Gordon's London Dry Gin",
          category: 'GIN',
          sizeMl: 750,
          priceMwk: 46_500,
        })
        .expect(201);
      expect(changed.body).toMatchObject({ priceMwk: 46_500, verified: false });
    });
  });

  describe('creating and finding pools', () => {
    it('creates a pool with the host as the first member and syncs the chat', async () => {
      const res = await createGinPool().expect(201);
      expect(res.body).toMatchObject({
        status: 'OPEN',
        priceMwk: 45_000,
        pledgedMwk: 9_000,
        percentFull: 20,
        buyAt: { name: 'Chipiku, Area 47' },
        meetAt: { kind: 'venue', name: 'Mafuno Lodge' },
        me: { role: 'HOST', pledgeMwk: 9_000 },
      });
      expect(ctx.chat.chats.get(res.body.id)).toEqual({
        members: ['chikondi'],
        closed: false,
      });
    });

    it('rejects private places unless the pool is verified-only', async () => {
      const res = await createGinPool({
        meetAt: { kind: 'private', address: 'House 12, Area 47' },
      }).expect(400);
      expect(res.body.code).toBe('PRIVATE_NEEDS_VERIFIED');
    });

    it("shows the pool in nearby people's deck but not the host's, and not far away", async () => {
      const pool = (await createGinPool().expect(201)).body;
      const feed = await ctx
        .api('luka')
        .get(`/v1/pools/feed?lat=${AREA_47.lat}&lng=${AREA_47.lng}`)
        .expect(200);
      expect(feed.body.map((p: { id: string }) => p.id)).toEqual([pool.id]);

      const hostFeed = await ctx
        .api('chikondi')
        .get(`/v1/pools/feed?lat=${AREA_47.lat}&lng=${AREA_47.lng}`)
        .expect(200);
      expect(hostFeed.body).toHaveLength(0);

      const blantyre = await ctx
        .api('faraway')
        .get('/v1/pools/feed?lat=-15.78&lng=35.0')
        .expect(200);
      expect(blantyre.body).toHaveLength(0);
    });

    it('filters the deck by the "in the mood" drinks', async () => {
      await createGinPool().expect(201);
      const beerOnly = await ctx
        .api('luka')
        .get(
          `/v1/pools/feed?lat=${AREA_47.lat}&lng=${AREA_47.lng}&categories=BEER`,
        )
        .expect(200);
      expect(beerOnly.body).toHaveLength(0);
      const gin = await ctx
        .api('luka')
        .get(
          `/v1/pools/feed?lat=${AREA_47.lat}&lng=${AREA_47.lng}&categories=gin,beer`,
        )
        .expect(200);
      expect(gin.body).toHaveLength(1);
    });

    it('hides a skipped pool for a while', async () => {
      const pool = (await createGinPool().expect(201)).body;
      await ctx.api('luka').post(`/v1/pools/${pool.id}/skip`).expect(204);
      const feed = await ctx
        .api('luka')
        .get(`/v1/pools/feed?lat=${AREA_47.lat}&lng=${AREA_47.lng}`)
        .expect(200);
      expect(feed.body).toHaveLength(0);
    });
  });

  describe('joining, pledging and leaving', () => {
    it('fills the glass: joins flip the pool to FUNDED and it leaves the deck', async () => {
      const pool = (await createGinPool().expect(201)).body;
      await ctx
        .api('tawonga')
        .post(`/v1/pools/${pool.id}/join`, { pledgeMwk: 20_000 })
        .expect(201);
      const full = await ctx
        .api('kondwani')
        .post(`/v1/pools/${pool.id}/join`, { pledgeMwk: 16_000 })
        .expect(201);
      expect(full.body).toMatchObject({
        status: 'FUNDED',
        pledgedMwk: 45_000,
        percentFull: 100,
      });
      expect(ctx.chat.chats.get(pool.id)?.members).toEqual([
        'chikondi',
        'kondwani',
        'tawonga',
      ]);

      const late = await ctx
        .api('luka')
        .post(`/v1/pools/${pool.id}/join`, { pledgeMwk: 1_000 })
        .expect(409);
      expect(late.body.code).toBe('POOL_FUNDED');
    });

    it('takes any amount but not more than what is left', async () => {
      const pool = (await createGinPool().expect(201)).body;
      await ctx
        .api('luka')
        .post(`/v1/pools/${pool.id}/join`, { pledgeMwk: 500 })
        .expect(201);
      const tooMuch = await ctx
        .api('tawonga')
        .post(`/v1/pools/${pool.id}/join`, { pledgeMwk: 40_000 })
        .expect(409);
      expect(tooMuch.body.code).toBe('PLEDGE_TOO_HIGH');
    });

    it('asks unverified people to verify for verified-only pools', async () => {
      const pool = (await createGinPool({ verifiedOnly: true }).expect(201))
        .body;
      const feed = await ctx
        .api('luka')
        .get(`/v1/pools/feed?lat=${AREA_47.lat}&lng=${AREA_47.lng}`)
        .expect(200);
      expect(feed.body[0].locked).toBe(true);
      const res = await ctx
        .api('luka')
        .post(`/v1/pools/${pool.id}/join`, { pledgeMwk: 7_500 })
        .expect(403);
      expect(res.body.code).toBe('VERIFICATION_REQUIRED');
    });

    it('lets members change their pledge and leave, which reopens a funded pool', async () => {
      const pool = (await createGinPool().expect(201)).body;
      await ctx
        .api('luka')
        .post(`/v1/pools/${pool.id}/join`, { pledgeMwk: 7_500 })
        .expect(201);
      const raised = await ctx
        .api('luka')
        .patch(`/v1/pools/${pool.id}/pledge`, { pledgeMwk: 36_000 })
        .expect(200);
      expect(raised.body.status).toBe('FUNDED');

      const left = await ctx
        .api('luka')
        .post(`/v1/pools/${pool.id}/leave`)
        .expect(201);
      expect(left.body).toMatchObject({ status: 'OPEN', pledgedMwk: 9_000 });
      const member = await ctx.prisma.poolMember.findFirstOrThrow({
        where: { poolId: pool.id, user: { firebaseUid: 'luka' } },
      });
      expect(member).toMatchObject({ status: 'LEFT', leftLate: false });
      expect(ctx.chat.chats.get(pool.id)?.members).toEqual(['chikondi']);
    });

    it("doesn't let the host leave; they stop the pool instead", async () => {
      const pool = (await createGinPool().expect(201)).body;
      const res = await ctx
        .api('chikondi')
        .post(`/v1/pools/${pool.id}/leave`)
        .expect(409);
      expect(res.body.code).toBe('HOST_CANNOT_LEAVE');
    });
  });

  describe('host powers', () => {
    it('removes someone before the meetup, and they cannot rejoin', async () => {
      const pool = (await createGinPool().expect(201)).body;
      const luka = await ctx.prisma.user.findUniqueOrThrow({
        where: { firebaseUid: 'luka' },
      });
      await ctx
        .api('luka')
        .post(`/v1/pools/${pool.id}/join`, { pledgeMwk: 7_500 })
        .expect(201);

      const notHost = await ctx
        .api('tawonga')
        .delete(`/v1/pools/${pool.id}/members/${luka.id}`)
        .expect(403);
      expect(notHost.body.code).toBe('NOT_HOST');

      await ctx
        .api('chikondi')
        .delete(`/v1/pools/${pool.id}/members/${luka.id}`)
        .expect(200);
      const rejoin = await ctx
        .api('luka')
        .post(`/v1/pools/${pool.id}/join`, { pledgeMwk: 7_500 })
        .expect(403);
      expect(rejoin.body.code).toBe('REMOVED');
    });

    it('stops the pool instantly, closes the chat and drops it from every deck', async () => {
      const pool = (await createGinPool().expect(201)).body;
      await ctx
        .api('luka')
        .post(`/v1/pools/${pool.id}/join`, { pledgeMwk: 7_500 })
        .expect(201);

      const memberTry = await ctx
        .api('luka')
        .post(`/v1/pools/${pool.id}/stop`)
        .expect(403);
      expect(memberTry.body.code).toBe('NOT_HOST');

      const stopped = await ctx
        .api('chikondi')
        .post(`/v1/pools/${pool.id}/stop`, { reason: 'PLANS_CHANGED' })
        .expect(201);
      expect(stopped.body).toMatchObject({
        status: 'STOPPED',
        stopReason: 'PLANS_CHANGED',
      });
      expect(ctx.chat.chats.get(pool.id)?.closed).toBe(true);

      const feed = await ctx
        .api('tawonga')
        .get(`/v1/pools/feed?lat=${AREA_47.lat}&lng=${AREA_47.lng}`)
        .expect(200);
      expect(feed.body).toHaveLength(0);
    });
  });

  it('groups my pools into upcoming, hosting and past', async () => {
    const pool = (await createGinPool().expect(201)).body;
    await ctx
      .api('luka')
      .post(`/v1/pools/${pool.id}/join`, { pledgeMwk: 7_500 })
      .expect(201);

    const mine = await ctx.api('chikondi').get('/v1/me/pools').expect(200);
    expect(mine.body.upcoming).toHaveLength(1);
    expect(mine.body.hosting).toHaveLength(1);

    await ctx.api('chikondi').post(`/v1/pools/${pool.id}/stop`).expect(201);
    const lukas = await ctx.api('luka').get('/v1/me/pools').expect(200);
    expect(lukas.body).toMatchObject({ upcoming: [], live: [], hosting: [] });
    expect(lukas.body.past).toHaveLength(1);
  });
});
