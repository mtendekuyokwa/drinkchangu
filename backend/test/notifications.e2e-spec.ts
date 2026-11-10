import {
  createTestApp,
  inHours,
  resetDatabase,
  seedVenues,
  signUp,
  userId,
  type TestContext,
} from './test-app.js';

const MIN = 60_000;

describe('Notifications (e2e)', () => {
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
    ctx.push.sent.length = 0;
    // Everyone signs up as a gin and beer fan in Area 47.
    for (const uid of ['chikondi', 'tawonga', 'kondwani', 'luka', 'admin']) {
      await signUp(ctx, uid);
      ids[uid] = await userId(ctx, uid);
    }
    venues = await seedVenues(ctx, 'chikondi');
  });

  const newPool = async (overrides: object = {}) =>
    (
      await ctx
        .api('chikondi')
        .post('/v1/pools', {
          venuePriceId: venues.gordons,
          meetAt: { kind: 'venue', venueId: venues.barId },
          meetupAt: inHours(4),
          maxPeople: 6,
          pledgeMwk: 9_000,
          ...overrides,
        })
        .expect(201)
    ).body.id as string;
  const inbox = async (uid: string) =>
    (await ctx.api(uid).get('/v1/me/notifications').expect(200)).body as {
      unread: number;
      drinkAlerts: { today: number; limit: number };
      items: {
        id: string;
        type: string;
        title: string;
        body: string;
        read: boolean;
      }[];
    };
  const types = async (uid: string) =>
    (await inbox(uid)).items.map((n) => n.type);
  const tick = () =>
    ctx
      .api()
      .get('/v1/cron/tick')
      .set('Authorization', 'Bearer test-cron-secret')
      .expect(200);
  const age = (poolId: string, ms: number) =>
    ctx.prisma.pool.update({
      where: { id: poolId },
      data: { createdAt: new Date(Date.now() - ms) },
    });

  describe('devices and the inbox', () => {
    it('pushes to registered phones and forgets uninstalled ones', async () => {
      await ctx
        .api('chikondi')
        .put('/v1/me/devices', {
          token: 'phone-token-chikondi-000000',
          platform: 'ANDROID',
        })
        .expect(204);
      await ctx
        .api('chikondi')
        .put('/v1/me/devices', {
          token: 'dead-token-chikondi-000000',
          platform: 'ANDROID',
        })
        .expect(204);
      const pool = await newPool();
      await ctx
        .api('luka')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 5_000 })
        .expect(201);

      const push = ctx.push.sent.find(
        (p) => p.message.data['type'] === 'POOL_JOINED',
      )!;
      expect(push.tokens.sort()).toEqual([
        'dead-token-chikondi-000000',
        'phone-token-chikondi-000000',
      ]);
      expect(push.message).toMatchObject({
        title: "Luka joined your Gordon's London Dry Gin pool",
        data: { poolId: pool },
      });
      expect(await ctx.prisma.deviceToken.count()).toBe(1);
    });

    it('marks some or all as read', async () => {
      const pool = await newPool();
      await ctx
        .api('luka')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 5_000 })
        .expect(201);
      await ctx
        .api('tawonga')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 5_000 })
        .expect(201);
      const before = await inbox('chikondi');
      expect(before.unread).toBe(2);
      await ctx
        .api('chikondi')
        .post('/v1/me/notifications/read', { ids: [before.items[0]!.id] })
        .expect(204);
      expect((await inbox('chikondi')).unread).toBe(1);
      await ctx
        .api('chikondi')
        .post('/v1/me/notifications/read', {})
        .expect(204);
      expect((await inbox('chikondi')).unread).toBe(0);
    });
  });

  describe('pool events', () => {
    it('says "Glass full!" to everyone, once', async () => {
      const pool = await newPool();
      await ctx
        .api('tawonga')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 36_000 })
        .expect(201);
      expect(await types('chikondi')).toContain('POOL_FUNDED');
      expect(await types('tawonga')).toEqual(['POOL_FUNDED']);

      await ctx.api('tawonga').post(`/v1/pools/${pool}/leave`).expect(201);
      await ctx
        .api('kondwani')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 36_000 })
        .expect(201);
      expect(
        (await types('chikondi')).filter((t) => t === 'POOL_FUNDED'),
      ).toHaveLength(1);
    });

    it('tells members when the host stops the pool, with the reason', async () => {
      const pool = await newPool();
      await ctx
        .api('luka')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 5_000 })
        .expect(201);
      await ctx
        .api('chikondi')
        .post(`/v1/pools/${pool}/stop`, { reason: 'VENUE_CLOSED' })
        .expect(201);
      const stopped = (await inbox('luka')).items.find(
        (n) => n.type === 'POOL_STOPPED',
      )!;
      expect(stopped.body).toBe('The venue is closed. No money changed hands.');
      expect(await types('chikondi')).not.toContain('POOL_STOPPED');
    });

    it('tells people they were invited or removed', async () => {
      await ctx.prisma.poolMember.create({
        data: { poolId: await newPool(), userId: ids['luka']!, pledgeMwk: 1 },
      }); // makes Luka a friend
      const pool = await newPool({ invite: { userIds: [ids['luka']] } });
      expect((await inbox('luka')).items[0]).toMatchObject({
        type: 'POOL_INVITE',
        title: "Chikondi invited you: Gordon's London Dry Gin",
      });

      await ctx
        .api('luka')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 5_000 })
        .expect(201);
      await ctx
        .api('chikondi')
        .delete(`/v1/pools/${pool}/members/${ids['luka']}`)
        .expect(200);
      expect(await types('luka')).toContain('POOL_REMOVED');
    });

    it('pings the chat, but not more than once every 2 minutes', async () => {
      const pool = await newPool();
      await ctx
        .api('luka')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 5_000 })
        .expect(201);
      await ctx
        .api('luka')
        .post(`/v1/pools/${pool}/chat/ping`, { preview: 'Running 5 min late' })
        .expect(204);
      await ctx
        .api('luka')
        .post(`/v1/pools/${pool}/chat/ping`, { preview: 'Start without me' })
        .expect(204);
      const chats = (await inbox('chikondi')).items.filter(
        (n) => n.type === 'CHAT_MESSAGE',
      );
      expect(chats).toHaveLength(1);
      expect(chats[0]!.body).toBe('Luka: Running 5 min late');
      expect(await types('luka')).not.toContain('CHAT_MESSAGE');
      await ctx
        .api('tawonga')
        .post(`/v1/pools/${pool}/chat/ping`, { preview: 'hi' })
        .expect(403);
    });

    it('tells verified-or-not results and asks for a check-in when the party ends', async () => {
      const started = await ctx
        .api('luka')
        .post('/v1/me/verification')
        .expect(201);
      ctx.storage.put(started.body.uploads.id.url);
      ctx.storage.put(started.body.uploads.selfie.url);
      await ctx
        .api('luka')
        .post(`/v1/me/verification/${started.body.id}/submit`, {
          selfieTakenAt: new Date().toISOString(),
        })
        .expect(201);
      await ctx
        .api('admin')
        .post(`/v1/admin/verifications/${started.body.id}/approve`)
        .expect(201);
      expect((await inbox('luka')).items[0]).toMatchObject({
        type: 'VERIFICATION_RESULT',
        title: "You're verified",
      });

      const pool = await newPool({ meetupAt: inHours(1) });
      await ctx
        .api('luka')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 5_000 })
        .expect(201);
      const party = (
        await ctx.api('chikondi').post(`/v1/pools/${pool}/start`).expect(201)
      ).body;
      await ctx
        .api('luka')
        .post(`/v1/parties/${party.id}/rounds`, {
          venuePriceId: venues.lager,
          pledgeMwk: 3_000,
        })
        .expect(201);
      expect(await types('chikondi')).toContain('ROUND_SUGGESTED');
      await ctx.api('chikondi').post(`/v1/parties/${party.id}/end`).expect(201);
      expect(await types('luka')).toContain('CHECKIN_PROMPT');
    });
  });

  describe('scheduled', () => {
    it('reminds an hour before and warns before the free-leave cutoff, once each', async () => {
      const soon = await newPool({
        meetupAt: new Date(Date.now() + 50 * MIN).toISOString(),
      });
      await ctx
        .api('luka')
        .post(`/v1/pools/${soon}/join`, { pledgeMwk: 5_000 })
        .expect(201);
      const later = await newPool({
        meetupAt: new Date(Date.now() + 130 * MIN).toISOString(),
      });
      await ctx
        .api('tawonga')
        .post(`/v1/pools/${later}/join`, { pledgeMwk: 5_000 })
        .expect(201);

      await tick();
      await tick();
      expect(
        (await types('luka')).filter((t) => t === 'MEETUP_REMINDER'),
      ).toHaveLength(1);
      expect(
        (await types('tawonga')).filter((t) => t === 'LEAVE_CUTOFF'),
      ).toHaveLength(1);
      expect(await types('chikondi')).not.toContain('LEAVE_CUTOFF'); // the host can't leave anyway
    });

    describe('drink alerts', () => {
      it('gives the crew a head start, then verified fans, then everyone nearby', async () => {
        await ctx.prisma.user.update({
          where: { id: ids['tawonga'] },
          data: { verificationStatus: 'VERIFIED' },
        });
        const pool = await newPool();

        await tick();
        expect(await types('tawonga')).toEqual([]); // still the crew's head start

        await age(pool, 3 * MIN);
        await tick();
        const alert = (await inbox('tawonga')).items[0]!;
        expect(alert).toMatchObject({
          type: 'DRINK_ALERT',
          title: 'Someone wants gin, 0.1 km away',
        });
        expect(alert.body).toContain(
          "Gordon's London Dry Gin at Chipiku, Area 47",
        );
        expect(await types('kondwani')).toEqual([]); // unverified: not yet

        await age(pool, 11 * MIN);
        await tick();
        expect(await types('kondwani')).toEqual(['DRINK_ALERT']);
        expect(
          (await types('tawonga')).filter((t) => t === 'DRINK_ALERT'),
        ).toHaveLength(1);
        expect(await types('chikondi')).not.toContain('DRINK_ALERT');
      });

      it('respects muting, distance, the daily limit, friends-only pools and other drinks', async () => {
        await ctx
          .api('tawonga')
          .patch('/v1/me', { alertsEnabled: false })
          .expect(200);
        await ctx
          .api('kondwani')
          .put('/v1/me/location', { lat: -15.78, lng: 35.0 })
          .expect(204); // Blantyre
        await ctx.prisma.notification.createMany({
          data: [1, 2, 3].map((n) => ({
            userId: ids['luka']!,
            type: 'DRINK_ALERT' as const,
            title: `t${n}`,
            body: 'b',
          })),
        });
        await ctx
          .api('admin')
          .patch('/v1/me', { favouriteCategories: ['WHISKY'] })
          .expect(200);

        const open = await newPool();
        const friendsOnly = await newPool({ publicSpots: 0 });
        for (const pool of [open, friendsOnly]) await age(pool, 11 * MIN);
        await tick();
        await tick();

        for (const uid of ['tawonga', 'kondwani', 'admin'])
          expect(await types(uid)).not.toContain('DRINK_ALERT');
        expect((await inbox('luka')).drinkAlerts).toEqual({
          today: 3,
          limit: 3,
        });
      });
    });
  });
});
