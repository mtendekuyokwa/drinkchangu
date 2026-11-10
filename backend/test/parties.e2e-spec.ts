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

describe('Parties, rounds and the scheduled job (e2e)', () => {
  let ctx: TestContext;
  let venues: Awaited<ReturnType<typeof seedVenues>>;
  let poolId: string;

  beforeAll(async () => {
    ctx = await createTestApp();
  });
  afterAll(async () => {
    await ctx.app.close();
  });

  beforeEach(async () => {
    await resetDatabase(ctx.prisma);
    for (const uid of ['chikondi', 'tawonga', 'kondwani', 'stranger'])
      await signUp(ctx, uid);
    venues = await seedVenues(ctx, 'chikondi');
    const pool = await ctx
      .api('chikondi')
      .post('/v1/pools', {
        venuePriceId: venues.gordons,
        meetAt: { kind: 'venue', venueId: venues.barId },
        meetupAt: inHours(1),
        maxPeople: 6,
        pledgeMwk: 9_000,
      })
      .expect(201);
    poolId = pool.body.id;
    await ctx
      .api('tawonga')
      .post(`/v1/pools/${poolId}/join`, { pledgeMwk: 9_500 })
      .expect(201);
    await ctx
      .api('kondwani')
      .post(`/v1/pools/${poolId}/join`, { pledgeMwk: 7_500 })
      .expect(201);
  });

  const startParty = async () =>
    (await ctx.api('chikondi').post(`/v1/pools/${poolId}/start`).expect(201))
      .body as {
      id: string;
    };

  it('lets the host start the party early, turning the pool into round 1', async () => {
    const notHost = await ctx
      .api('tawonga')
      .post(`/v1/pools/${poolId}/start`)
      .expect(403);
    expect(notHost.body.code).toBe('NOT_HOST');

    const party = await ctx
      .api('chikondi')
      .post(`/v1/pools/${poolId}/start`)
      .expect(201);
    expect(party.body).toMatchObject({
      live: true,
      openToJoin: false,
      venue: { name: 'Mafuno Lodge' },
      hereCount: 3,
      me: { role: 'HOST' },
    });
    expect(party.body.rounds).toHaveLength(1);
    expect(party.body.rounds[0]).toMatchObject({
      roundNumber: 1,
      status: 'LIVE',
    });
    // The pool's chat carries on as the party chat.
    expect(ctx.chat.chats.get(poolId)?.members).toEqual([
      'chikondi',
      'kondwani',
      'tawonga',
    ]);
  });

  it('holds member suggestions for the host, who confirms or declines them', async () => {
    const party = await startParty();
    const suggested = await ctx
      .api('kondwani')
      .post(`/v1/parties/${party.id}/rounds`, {
        venuePriceId: venues.lager,
        pledgeMwk: 3_000,
      })
      .expect(201);
    const round = suggested.body.rounds.find(
      (r: { roundNumber: number }) => r.roundNumber === 2,
    );
    expect(round).toMatchObject({
      status: 'PROPOSED',
      drink: { category: 'BEER' },
    });

    // Other members don't see someone else's suggestion; the host does.
    const tawongaView = await ctx
      .api('tawonga')
      .get(`/v1/parties/${party.id}`)
      .expect(200);
    expect(tawongaView.body.rounds).toHaveLength(1);

    const notHost = await ctx
      .api('tawonga')
      .post(`/v1/parties/${party.id}/rounds/${round.id}/confirm`)
      .expect(403);
    expect(notHost.body.code).toBe('NOT_HOST');
    const confirmed = await ctx
      .api('chikondi')
      .post(`/v1/parties/${party.id}/rounds/${round.id}/confirm`)
      .expect(201);
    expect(confirmed.body.rounds[1]).toMatchObject({
      roundNumber: 2,
      status: 'OPEN',
    });

    const another = await ctx
      .api('tawonga')
      .post(`/v1/parties/${party.id}/rounds`, {
        venuePriceId: venues.lager,
        pledgeMwk: 2_000,
      })
      .expect(201);
    const third = another.body.rounds.find(
      (r: { roundNumber: number }) => r.roundNumber === 3,
    );
    const declined = await ctx
      .api('chikondi')
      .delete(`/v1/parties/${party.id}/rounds/${third.id}`)
      .expect(200);
    expect(
      declined.body.rounds.map((r: { roundNumber: number }) => r.roundNumber),
    ).toEqual([1, 2]);
  });

  it('lets the co-host post rounds straight away', async () => {
    const party = await startParty();
    const tawonga = await userId(ctx, 'tawonga');
    const withCohost = await ctx
      .api('chikondi')
      .patch(`/v1/parties/${party.id}`, { cohostUserId: tawonga })
      .expect(200);
    expect(
      withCohost.body.members.find((m: { id: string }) => m.id === tawonga)
        .role,
    ).toBe('COHOST');

    const posted = await ctx
      .api('tawonga')
      .post(`/v1/parties/${party.id}/rounds`, {
        venuePriceId: venues.lager,
        pledgeMwk: 5_000,
      })
      .expect(201);
    expect(posted.body.rounds[1].status).toBe('OPEN');
  });

  it('shows rounds to newcomers only while the party is open to join', async () => {
    const party = await startParty();
    const posted = await ctx
      .api('chikondi')
      .post(`/v1/parties/${party.id}/rounds`, {
        venuePriceId: venues.lager,
        pledgeMwk: 5_000,
      })
      .expect(201);
    const roundId = posted.body.rounds[1].id;
    const deck = () =>
      ctx
        .api('stranger')
        .get(`/v1/pools/feed?lat=${AREA_47.lat}&lng=${AREA_47.lng}`)
        .expect(200);

    expect((await deck()).body).toHaveLength(0);
    const closed = await ctx
      .api('stranger')
      .post(`/v1/pools/${roundId}/join`, { pledgeMwk: 2_000 })
      .expect(403);
    expect(closed.body.code).toBe('PARTY_CLOSED');

    await ctx
      .api('chikondi')
      .patch(`/v1/parties/${party.id}`, { openToJoin: true })
      .expect(200);
    const open = await deck();
    expect(open.body).toHaveLength(1);
    expect(open.body[0].party).toMatchObject({
      id: party.id,
      roundNumber: 2,
      live: true,
    });

    await ctx
      .api('stranger')
      .post(`/v1/pools/${roundId}/join`, { pledgeMwk: 2_000 })
      .expect(201);
    const after = await ctx
      .api('stranger')
      .get(`/v1/parties/${party.id}`)
      .expect(200);
    expect(after.body.me).toEqual({ role: 'MEMBER' });
    expect(ctx.chat.chats.get(poolId)?.members).toContain('stranger');
  });

  it('ends instantly when the host taps "End now"', async () => {
    const party = await startParty();
    const memberTry = await ctx
      .api('tawonga')
      .post(`/v1/parties/${party.id}/end`)
      .expect(403);
    expect(memberTry.body.code).toBe('NOT_HOST');

    const ended = await ctx
      .api('chikondi')
      .post(`/v1/parties/${party.id}/end`)
      .expect(201);
    expect(ended.body.live).toBe(false);
    expect(ended.body.rounds[0].status).toBe('ENDED');
    expect(ctx.chat.chats.get(poolId)?.closed).toBe(true);

    const stop = await ctx
      .api('chikondi')
      .post(`/v1/parties/${party.id}/rounds`, {
        venuePriceId: venues.lager,
        pledgeMwk: 1_000,
      })
      .expect(409);
    expect(stop.body.code).toBe('PARTY_ENDED');
  });

  describe('scheduled job', () => {
    const tick = (secret?: string) => {
      const req = ctx.api().get('/v1/cron/tick');
      return secret ? req.set('Authorization', `Bearer ${secret}`) : req;
    };

    it('refuses calls without the cron secret', async () => {
      expect((await tick().expect(401)).body.code).toBe('CRON_FORBIDDEN');
      expect((await tick('wrong').expect(401)).body.code).toBe(
        'CRON_FORBIDDEN',
      );
    });

    it('starts pools whose meetup time has come and ends parties after 12 hours', async () => {
      await ctx.prisma.pool.update({
        where: { id: poolId },
        data: { meetupAt: new Date(Date.now() - 60_000) },
      });
      const first = await tick('test-cron-secret').expect(200);
      expect(first.body).toMatchObject({ parties: 1, rounds: 0, ended: 0 });
      const party = await ctx.prisma.party.findUniqueOrThrow({
        where: { originPoolId: poolId },
      });

      await ctx.prisma.party.update({
        where: { id: party.id },
        data: { startedAt: new Date(Date.now() - 13 * 60 * 60 * 1000) },
      });
      const second = await tick('test-cron-secret').expect(200);
      expect(second.body).toMatchObject({ parties: 0, ended: 1 });
    });
  });
});
