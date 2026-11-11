import request from 'supertest';
import {
  createTestApp,
  inHours,
  resetDatabase,
  seedVenues,
  signUp,
  userId,
  type TestContext,
} from './test-app.js';

describe('Hardening: headers, rate limits, account deletion (e2e)', () => {
  let ctx: TestContext;
  let venues: Awaited<ReturnType<typeof seedVenues>>;

  beforeAll(async () => {
    ctx = await createTestApp();
  });
  afterAll(async () => {
    await ctx.app.close();
  });
  beforeEach(async () => {
    await resetDatabase(ctx.prisma);
    ctx.firebase.deletedUids.length = 0;
    for (const uid of ['chikondi', 'luka']) await signUp(ctx, uid);
    venues = await seedVenues(ctx, 'chikondi');
  });

  const newPool = async (meetupAt = inHours(4)) =>
    (
      await ctx
        .api('chikondi')
        .post('/v1/pools', {
          venuePriceId: venues.gordons,
          meetAt: { kind: 'venue', venueId: venues.barId },
          meetupAt,
          maxPeople: 6,
          pledgeMwk: 9_000,
        })
        .expect(201)
    ).body.id as string;

  it('answers in the iMoSyS envelope, with a code on errors', async () => {
    const server = ctx.app.getHttpServer();
    const ok = await request(server).get('/health').expect(200);
    expect(ok.body).toEqual({ status: 1, data: { ok: true }, msg: 'OK' });

    const denied = await request(server).get('/v1/me').expect(401);
    expect(denied.body).toEqual({
      status: 0,
      data: null,
      msg: 'Sign in first.',
      code: 'AUTH_REQUIRED',
    });

    const invalid = await request(server)
      .put('/v1/me/onboarding')
      .set('Authorization', 'Bearer luka')
      .send({ dateOfBirth: 'soon' })
      .expect(400);
    expect(invalid.body).toMatchObject({ status: 0, data: null, code: 'VALIDATION_FAILED' });
    expect(invalid.body.issues.length).toBeGreaterThan(0);

    const missing = await request(server)
      .get('/v1/nothing-here')
      .set('Authorization', 'Bearer luka')
      .expect(404);
    expect(missing.body).toMatchObject({ status: 0, code: 'NOT_FOUND' });
  });

  it('sends security headers', async () => {
    const res = await ctx.api().get('/health').expect(200);
    expect(res.headers['x-content-type-options']).toBe('nosniff');
    expect(res.headers['x-powered-by']).toBeUndefined();
  });

  it('slows down someone hammering a sensitive route', async () => {
    const pool = await newPool();
    for (let i = 0; i < 30; i += 1) {
      await ctx
        .api('chikondi')
        .post(`/v1/pools/${pool}/chat/ping`, { preview: `msg ${i}` })
        .expect(204);
    }
    await ctx
      .api('chikondi')
      .post(`/v1/pools/${pool}/chat/ping`, { preview: 'one too many' })
      .expect(429);
    // Limits are per person: Luka is unaffected.
    await ctx.api('luka').get('/v1/me').expect(200);
  });

  describe('deleting an account', () => {
    it('needs the confirmation word', async () => {
      const res = await ctx
        .api('luka')
        .delete('/v1/me')
        .send({ confirm: 'yes' })
        .expect(400);
      expect(res.body.code).toBe('CONFIRM_DELETE');
    });

    it('asks a host to end their live party first', async () => {
      const pool = await newPool(inHours(1));
      await ctx.api('chikondi').post(`/v1/pools/${pool}/start`).expect(201);
      const res = await ctx
        .api('chikondi')
        .delete('/v1/me')
        .send({ confirm: 'DELETE' })
        .expect(409);
      expect(res.body.code).toBe('END_PARTY_FIRST');
    });

    it('anonymises the person, stops their pools and frees the Google account', async () => {
      const pool = await newPool();
      await ctx
        .api('luka')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 5_000 })
        .expect(201);
      const oldId = await userId(ctx, 'chikondi');

      await ctx
        .api('chikondi')
        .delete('/v1/me')
        .send({ confirm: 'DELETE' })
        .expect(204);

      expect(ctx.photos.removed).toContain(oldId);
      const gone = await ctx.prisma.user.findUniqueOrThrow({
        where: { id: oldId },
      });
      expect(gone).toMatchObject({
        name: 'Deleted user',
        photoUrl: null,
        dateOfBirth: null,
        lat: null,
        firebaseUid: `deleted:${oldId}`,
      });
      expect(gone.deletedAt).not.toBeNull();
      expect(ctx.firebase.deletedUids).toEqual(['chikondi']);
      expect(
        (await ctx.prisma.pool.findUniqueOrThrow({ where: { id: pool } }))
          .status,
      ).toBe('STOPPED');
      const inbox = await ctx
        .api('luka')
        .get('/v1/me/notifications')
        .expect(200);
      expect(inbox.body.items[0].body).toBe(
        'The host left Drinkchangu. No money changed hands.',
      );
      await ctx.api('luka').get(`/v1/users/${oldId}`).expect(404);

      // Signing in again with the same Google account starts a brand-new account.
      const fresh = await ctx.api('chikondi').get('/v1/me').expect(200);
      expect(fresh.body.id).not.toBe(oldId);
      expect(fresh.body.onboarded).toBe(false);
    });
  });
});
