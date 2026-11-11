import {
  createTestApp,
  resetDatabase,
  signUp,
  AREA_47,
  type TestContext,
} from './test-app.js';

describe('Users & onboarding (e2e)', () => {
  let ctx: TestContext;

  beforeAll(async () => {
    ctx = await createTestApp();
  });
  afterAll(async () => {
    await ctx.app.close();
  });
  beforeEach(async () => {
    await resetDatabase(ctx.prisma);
  });

  it('serves the health check without a token', async () => {
    await ctx.api().get('/health').expect(200, { ok: true });
  });

  it('rejects missing and expired tokens', async () => {
    const missing = await ctx.api().get('/v1/me').expect(401);
    expect(missing.body.code).toBe('AUTH_REQUIRED');
    const expired = await ctx.api('expired').get('/v1/me').expect(401);
    expect(expired.body.code).toBe('AUTH_INVALID');
  });

  it('creates the account on first GET /me, using the first name from Google', async () => {
    const res = await ctx.api('tiwonge').get('/v1/me').expect(200);
    expect(res.body).toMatchObject({
      name: 'Tiwonge',
      onboarded: false,
      verificationStatus: 'UNVERIFIED',
    });
    // Calling again returns the same account.
    const again = await ctx.api('tiwonge').get('/v1/me').expect(200);
    expect(again.body.id).toBe(res.body.id);
  });

  it('blocks under-18s at onboarding', async () => {
    await ctx.api('teen').get('/v1/me');
    const res = await ctx
      .api('teen')
      .put('/v1/me/onboarding', {
        dateOfBirth: `${new Date().getUTCFullYear() - 17}-01-01`,
        acceptedTerms: true,
        favouriteCategories: ['BEER'],
        budget: 'LOW',
        location: AREA_47,
      })
      .expect(400);
    expect(res.body.code).toBe('UNDER_AGE');
  });

  it('validates onboarding input', async () => {
    await ctx.api('sloppy').get('/v1/me');
    const res = await ctx
      .api('sloppy')
      .put('/v1/me/onboarding', {
        dateOfBirth: 'yesterday',
        favouriteCategories: [],
      })
      .expect(400);
    expect(res.body.code).toBe('VALIDATION_FAILED');
    expect(res.body.issues.length).toBeGreaterThan(0);
  });

  it('keeps people out of the app until onboarding is done', async () => {
    await ctx.api('halfway').get('/v1/me');
    const res = await ctx
      .api('halfway')
      .get('/v1/pools/feed?lat=-13.94&lng=33.79')
      .expect(403);
    expect(res.body.code).toBe('ONBOARDING_REQUIRED');
  });

  it('completes onboarding and edits the profile', async () => {
    const me = await signUp(ctx, 'tiwonge');
    expect(me).toMatchObject({
      onboarded: true,
      favouriteCategories: expect.arrayContaining(['GIN', 'BEER']),
      favouriteBrands: ["Gordon's"],
      location: AREA_47,
    });

    const updated = await ctx
      .api('tiwonge')
      .patch('/v1/me', {
        bio: 'Gin and good playlists.',
        favouriteCategories: ['WHISKY'],
      })
      .expect(200);
    expect(updated.body.bio).toBe('Gin and good playlists.');
    expect(updated.body.favouriteCategories).toEqual(['WHISKY']);
  });

  it('hands out a signed profile photo upload, then saves the photo URL', async () => {
    await signUp(ctx, 'tiwonge');
    const id = await ctx.prisma.user
      .findFirstOrThrow({ where: { firebaseUid: 'tiwonge' } })
      .then((u) => u.id);
    const target = await ctx.api('tiwonge').post('/v1/me/photo').expect(201);
    expect(target.body).toMatchObject({
      method: 'POST',
      fileField: 'file',
      fields: { public_id: `profilePhotos/${id}/test` },
    });

    const url = 'https://res.cloudinary.com/demo/image/upload/v1/a.jpg';
    const saved = await ctx
      .api('tiwonge')
      .patch('/v1/me', { photoUrl: url })
      .expect(200);
    expect(saved.body.photoUrl).toBe(url);
  });

  it('needs onboarding before a profile photo upload', async () => {
    await ctx.api('newbie').get('/v1/me').expect(200);
    await ctx.api('newbie').post('/v1/me/photo').expect(403);
  });

  it("shows other people's public profile without their birthday", async () => {
    const tiwonge = await signUp(ctx, 'tiwonge');
    await signUp(ctx, 'luka');
    const res = await ctx
      .api('luka')
      .get(`/v1/users/${tiwonge.id}`)
      .expect(200);
    expect(res.body.age).toBeGreaterThanOrEqual(28);
    expect(res.body).not.toHaveProperty('dateOfBirth');
    expect(res.body).not.toHaveProperty('location');
  });
});
