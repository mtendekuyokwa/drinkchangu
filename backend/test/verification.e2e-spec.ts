import {
  createTestApp,
  inHours,
  resetDatabase,
  seedVenues,
  signUp,
  type TestContext,
} from './test-app.js';

describe('Verification (e2e)', () => {
  let ctx: TestContext;

  beforeAll(async () => {
    ctx = await createTestApp();
  });
  afterAll(async () => {
    await ctx.app.close();
  });
  beforeEach(async () => {
    await resetDatabase(ctx.prisma);
    ctx.storage.files.clear();
    ctx.resetLimits();
    for (const uid of ['luka', 'chikondi', 'admin']) await signUp(ctx, uid);
  });

  const justNow = () => new Date(Date.now() - 30_000).toISOString();
  /** Start, upload both photos, submit. Returns the request id. */
  const sendPhotos = async (uid: string) => {
    const started = await ctx.api(uid).post('/v1/me/verification').expect(201);
    ctx.storage.put(started.body.uploads.id.url);
    ctx.storage.put(started.body.uploads.selfie.url);
    await ctx
      .api(uid)
      .post(`/v1/me/verification/${started.body.id}/submit`, {
        selfieTakenAt: justNow(),
      })
      .expect(201);
    return started.body.id as string;
  };

  it('hands out two signed upload links, then waits for both photos', async () => {
    const started = await ctx
      .api('luka')
      .post('/v1/me/verification')
      .expect(201);
    expect(started.body.uploads.id).toMatchObject({
      method: 'PUT',
      headers: { 'Content-Type': 'image/jpeg' },
    });
    expect(started.body.uploads.selfie.url).toContain('/selfie.jpg');

    const submit = (body: object) =>
      ctx
        .api('luka')
        .post(`/v1/me/verification/${started.body.id}/submit`, body);
    expect(
      (await submit({ selfieTakenAt: justNow() }).expect(409)).body.code,
    ).toBe('MISSING_ID');
    ctx.storage.put(started.body.uploads.id.url);
    expect(
      (await submit({ selfieTakenAt: justNow() }).expect(409)).body.code,
    ).toBe('MISSING_SELFIE');
    ctx.storage.put(started.body.uploads.selfie.url);

    const stale = new Date(Date.now() - 60 * 60 * 1000).toISOString();
    expect((await submit({ selfieTakenAt: stale }).expect(400)).body.code).toBe(
      'SELFIE_NOT_LIVE',
    );

    const sent = await submit({ selfieTakenAt: justNow() }).expect(201);
    expect(sent.body).toMatchObject({
      status: 'PENDING',
      latest: { status: 'PENDING' },
    });
    expect(
      (await ctx.api('luka').get('/v1/me').expect(200)).body.verificationStatus,
    ).toBe('PENDING');
    expect(
      (await ctx.api('luka').post('/v1/me/verification').expect(409)).body.code,
    ).toBe('ALREADY_PENDING');
  });

  it('keeps admin routes for admins', async () => {
    expect(
      (await ctx.api('luka').get('/v1/admin/verifications').expect(403)).body
        .code,
    ).toBe('NOT_ADMIN');
  });

  it('approves: the person is verified, the photos are deleted, verified-only pools open up', async () => {
    const id = await sendPhotos('luka');
    const queue = await ctx
      .api('admin')
      .get('/v1/admin/verifications')
      .expect(200);
    expect(queue.body).toEqual([
      expect.objectContaining({
        id,
        user: expect.objectContaining({ name: 'Luka' }),
      }),
    ]);

    const detail = await ctx
      .api('admin')
      .get(`/v1/admin/verifications/${id}`)
      .expect(200);
    expect(detail.body.user.age).toBeGreaterThanOrEqual(28);
    expect(detail.body.photos.selfie).toContain('/read/verifications/');

    await ctx
      .api('admin')
      .post(`/v1/admin/verifications/${id}/approve`)
      .expect(201);
    expect(
      (await ctx.api('luka').get('/v1/me').expect(200)).body.verificationStatus,
    ).toBe('VERIFIED');
    expect(ctx.storage.files.size).toBe(0);
    expect(
      (await ctx.api('admin').get(`/v1/admin/verifications/${id}`).expect(200))
        .body.photos,
    ).toBeNull();
    expect(
      (
        await ctx
          .api('admin')
          .post(`/v1/admin/verifications/${id}/approve`)
          .expect(409)
      ).body.code,
    ).toBe('NOT_PENDING');

    const venues = await seedVenues(ctx, 'chikondi');
    const pool = await ctx
      .api('chikondi')
      .post('/v1/pools', {
        venuePriceId: venues.gordons,
        meetAt: { kind: 'venue', venueId: venues.barId },
        meetupAt: inHours(4),
        maxPeople: 4,
        pledgeMwk: 9_000,
        verifiedOnly: true,
      })
      .expect(201);
    await ctx
      .api('luka')
      .post(`/v1/pools/${pool.body.id}/join`, { pledgeMwk: 9_000 })
      .expect(201);
  });

  it('rejects with a reason, and the person can try again', async () => {
    const id = await sendPhotos('luka');
    await ctx
      .api('admin')
      .post(`/v1/admin/verifications/${id}/reject`, { reason: 'FACE_MISMATCH' })
      .expect(201);
    const status = await ctx.api('luka').get('/v1/me/verification').expect(200);
    expect(status.body).toMatchObject({
      status: 'REJECTED',
      latest: { rejectReason: 'FACE_MISMATCH' },
    });
    await ctx.api('luka').post('/v1/me/verification').expect(201);
  });

  it('suspends the account when the ID shows someone under 18', async () => {
    const id = await sendPhotos('luka');
    await ctx
      .api('admin')
      .post(`/v1/admin/verifications/${id}/reject`, { reason: 'UNDER_AGE' })
      .expect(201);
    expect((await ctx.api('luka').get('/v1/me').expect(403)).body.code).toBe(
      'BANNED',
    );
  });

  it('allows three tries a week', async () => {
    for (let i = 0; i < 3; i += 1)
      await ctx.api('luka').post('/v1/me/verification').expect(201);
    expect(
      (await ctx.api('luka').post('/v1/me/verification').expect(409)).body.code,
    ).toBe('TOO_MANY_ATTEMPTS');
  });

  it('cleans up photos from tries that were never sent', async () => {
    const started = await ctx
      .api('luka')
      .post('/v1/me/verification')
      .expect(201);
    ctx.storage.put(started.body.uploads.id.url);
    await ctx.prisma.verificationRequest.update({
      where: { id: started.body.id },
      data: { createdAt: new Date(Date.now() - 25 * 60 * 60 * 1000) },
    });
    const tick = await ctx
      .api()
      .get('/v1/cron/tick')
      .set('Authorization', 'Bearer test-cron-secret')
      .expect(200);
    expect(tick.body.abandonedCleaned).toBe(1);
    expect(ctx.storage.files.size).toBe(0);
  });
});
