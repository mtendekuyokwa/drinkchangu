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

describe('Friends, invites, share links and crews (e2e)', () => {
  let ctx: TestContext;
  let venues: Awaited<ReturnType<typeof seedVenues>>;
  const ids: Record<string, string> = {};

  beforeAll(async () => {
    ctx = await createTestApp();
  });
  afterAll(async () => {
    await ctx.app.close();
  });

  /** Chikondi, Tawonga and Kondwani have been out together before; the stranger hasn't. */
  beforeEach(async () => {
    await resetDatabase(ctx.prisma);
    for (const uid of [
      'chikondi',
      'tawonga',
      'kondwani',
      'stranger',
      'another',
    ]) {
      await signUp(ctx, uid);
      ids[uid] = await userId(ctx, uid);
    }
    venues = await seedVenues(ctx, 'chikondi');
    const earlier = await newPool({ maxPeople: 6 });
    await ctx
      .api('tawonga')
      .post(`/v1/pools/${earlier}/join`, { pledgeMwk: 5_000 })
      .expect(201);
    await ctx
      .api('kondwani')
      .post(`/v1/pools/${earlier}/join`, { pledgeMwk: 5_000 })
      .expect(201);
    // That night has been and gone.
    await ctx.prisma.pool.update({
      where: { id: earlier },
      data: {
        status: 'ENDED',
        meetupAt: new Date(Date.now() - 24 * 60 * 60 * 1000),
      },
    });
  });

  const newPool = async (overrides: object = {}, host = 'chikondi') =>
    (
      await ctx
        .api(host)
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
  const deck = (uid: string) =>
    ctx
      .api(uid)
      .get(`/v1/pools/feed?lat=${AREA_47.lat}&lng=${AREA_47.lng}`)
      .expect(200);

  it('treats people you have been in a pool with as friends', async () => {
    const res = await ctx.api('chikondi').get('/v1/me/friends').expect(200);
    expect(res.body.map((f: { name: string }) => f.name).sort()).toEqual([
      'Kondwani',
      'Tawonga',
    ]);
    expect(res.body[0].poolsTogether).toBe(1);
  });

  describe('bring your crew', () => {
    it('makes a friends-only pool: invited friends join, strangers never see it', async () => {
      const pool = await newPool({
        publicSpots: 0,
        invite: { userIds: [ids['tawonga']] },
      });

      expect((await deck('stranger')).body).toHaveLength(0);
      const invites = await ctx
        .api('tawonga')
        .get('/v1/me/invites')
        .expect(200);
      expect(invites.body).toHaveLength(1);
      expect(invites.body[0]).toMatchObject({
        invitedBy: { name: 'Chikondi' },
        pool: { id: pool, people: { friendsOnly: true } },
      });

      await ctx
        .api('tawonga')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 9_000 })
        .expect(201);
      const member = await ctx.prisma.poolMember.findUniqueOrThrow({
        where: { poolId_userId: { poolId: pool, userId: ids['tawonga']! } },
      });
      expect(member.joinedVia).toBe('INVITE');

      const stranger = await ctx
        .api('stranger')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 1_000 })
        .expect(409);
      expect(stranger.body.code).toBe('NO_PUBLIC_SPOTS');
    });

    it('only lets you invite friends', async () => {
      const res = await ctx.api('chikondi').post('/v1/pools', {
        venuePriceId: venues.gordons,
        meetAt: { kind: 'venue', venueId: venues.barId },
        meetupAt: inHours(4),
        maxPeople: 6,
        pledgeMwk: 9_000,
        invite: { userIds: [ids['stranger']] },
      });
      expect(res.status).toBe(403);
      expect(res.body.code).toBe('NOT_FRIENDS');

      const pool = await newPool();
      const later = await ctx
        .api('chikondi')
        .post(`/v1/pools/${pool}/invites`, { userIds: [ids['stranger']] })
        .expect(403);
      expect(later.body.code).toBe('NOT_FRIENDS');
      const notHost = await ctx
        .api('tawonga')
        .post(`/v1/pools/${pool}/invites`, { userIds: [ids['kondwani']] })
        .expect(403);
      expect(notHost.body.code).toBe('NOT_HOST');
    });

    it('caps how many people come from the deck and then hides the pool', async () => {
      const pool = await newPool({ publicSpots: 1 });
      expect((await deck('stranger')).body[0].people.deckSpotsLeft).toBe(1);
      await ctx
        .api('stranger')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 2_000 })
        .expect(201);

      expect((await deck('another')).body).toHaveLength(0);
      const res = await ctx
        .api('another')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 2_000 })
        .expect(409);
      expect(res.body.code).toBe('NO_PUBLIC_SPOTS');
      // Friends can still be invited into the remaining seats.
      await ctx
        .api('chikondi')
        .post(`/v1/pools/${pool}/invites`, { userIds: [ids['kondwani']] })
        .expect(201);
      await ctx
        .api('kondwani')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 2_000 })
        .expect(201);
    });

    it('lets people decline an invite', async () => {
      const pool = await newPool({ invite: { userIds: [ids['tawonga']] } });
      await ctx
        .api('tawonga')
        .post(`/v1/pools/${pool}/invites/decline`)
        .expect(204);
      expect(
        (await ctx.api('tawonga').get('/v1/me/invites').expect(200)).body,
      ).toHaveLength(0);
      const again = await ctx
        .api('tawonga')
        .post(`/v1/pools/${pool}/invites/decline`)
        .expect(409);
      expect(again.body.code).toBe('NO_INVITE');
    });
  });

  describe('share links', () => {
    it('shares a link with a public preview that names nobody', async () => {
      const pool = await newPool({ publicSpots: 0 });
      const share = await ctx
        .api('chikondi')
        .get(`/v1/pools/${pool}/share`)
        .expect(200);
      expect(share.body.url).toBe(
        `https://drinkchangu.app/p/${share.body.code}`,
      );
      expect(share.body.message).toContain(
        "Gordon's London Dry Gin, 5 spots left",
      );

      const preview = await ctx
        .api()
        .get(`/v1/share/${share.body.code}`)
        .expect(200);
      expect(preview.body).toMatchObject({
        drink: { name: "Gordon's London Dry Gin" },
        percentFull: 20,
        spotsLeft: 5,
      });
      expect(JSON.stringify(preview.body)).not.toContain('Chikondi');

      await ctx.api().get('/v1/share/not-a-code!').expect(404);
      const outsider = await ctx
        .api('stranger')
        .get(`/v1/pools/${pool}/share`)
        .expect(403);
      expect(outsider.body.code).toBe('NOT_A_MEMBER');
    });

    it('lets someone with the link join a friends-only pool, and makes them friends', async () => {
      const pool = await newPool({ publicSpots: 0 });
      const { code } = (
        await ctx.api('chikondi').get(`/v1/pools/${pool}/share`).expect(200)
      ).body;

      const opened = await ctx
        .api('stranger')
        .get(`/v1/pools/by-code/${code}`)
        .expect(200);
      expect(opened.body).toMatchObject({ id: pool, shareCode: code });

      const wrong = await ctx
        .api('stranger')
        .post(`/v1/pools/${pool}/join`, {
          pledgeMwk: 2_000,
          shareCode: 'zzzzzzz',
        })
        .expect(409);
      expect(wrong.body.code).toBe('NO_PUBLIC_SPOTS');
      await ctx
        .api('stranger')
        .post(`/v1/pools/${pool}/join`, { pledgeMwk: 2_000, shareCode: code })
        .expect(201);

      const friends = await ctx
        .api('chikondi')
        .get('/v1/me/friends')
        .expect(200);
      expect(friends.body.map((f: { name: string }) => f.name)).toContain(
        'Stranger',
      );
    });
  });

  describe('crews', () => {
    it('creates, renames, grows and shrinks a crew; only friends can be added', async () => {
      const notFriend = await ctx
        .api('chikondi')
        .post('/v1/crews', { name: 'Gin Club', memberIds: [ids['stranger']] })
        .expect(403);
      expect(notFriend.body.code).toBe('NOT_FRIENDS');

      const crew = (
        await ctx
          .api('chikondi')
          .post('/v1/crews', { name: 'Gin Club', memberIds: [ids['tawonga']] })
          .expect(201)
      ).body;
      expect(crew.members.map((m: { name: string }) => m.name)).toEqual([
        'Chikondi',
        'Tawonga',
      ]);

      const updated = await ctx
        .api('chikondi')
        .patch(`/v1/crews/${crew.id}`, {
          name: 'Friday Gin Crew',
          addMemberIds: [ids['kondwani']],
        })
        .expect(200);
      expect(updated.body).toMatchObject({
        name: 'Friday Gin Crew',
        isOwner: true,
      });
      expect(updated.body.members).toHaveLength(3);

      const notOwner = await ctx
        .api('tawonga')
        .patch(`/v1/crews/${crew.id}`, { name: 'Mine now' })
        .expect(403);
      expect(notOwner.body.code).toBe('NOT_OWNER');

      await ctx.api('kondwani').post(`/v1/crews/${crew.id}/leave`).expect(204);
      const tawongaCrews = await ctx
        .api('tawonga')
        .get('/v1/me/crews')
        .expect(200);
      expect(tawongaCrews.body[0].members).toHaveLength(2);
      expect(tawongaCrews.body[0].lastOutAt).not.toBeNull();

      await ctx.api('chikondi').delete(`/v1/crews/${crew.id}`).expect(204);
      expect(
        (await ctx.api('tawonga').get('/v1/me/crews').expect(200)).body,
      ).toHaveLength(0);
    });

    it('starts a round with the whole crew invited', async () => {
      const crew = (
        await ctx
          .api('chikondi')
          .post('/v1/crews', {
            name: 'Gin Club',
            memberIds: [ids['tawonga'], ids['kondwani']],
          })
          .expect(201)
      ).body;
      // Tawonga starts it: everyone else in the crew gets the invite.
      const pool = await newPool(
        { publicSpots: 0, invite: { crewId: crew.id } },
        'tawonga',
      );
      for (const uid of ['chikondi', 'kondwani']) {
        const invites = await ctx.api(uid).get('/v1/me/invites').expect(200);
        expect(
          invites.body.map((i: { pool: { id: string } }) => i.pool.id),
        ).toContain(pool);
      }
    });

    describe('drink again', () => {
      let pool: string;
      beforeEach(async () => {
        pool = await newPool({ meetupAt: inHours(1) });
        for (const uid of ['tawonga', 'kondwani']) {
          await ctx
            .api(uid)
            .post(`/v1/pools/${pool}/join`, { pledgeMwk: 5_000 })
            .expect(201);
        }
        for (const uid of ['chikondi', 'tawonga', 'kondwani']) {
          await ctx.api(uid).post(`/v1/pools/${pool}/till/arrive`).expect(201);
        }
        await ctx.api('chikondi').post(`/v1/pools/${pool}/start`).expect(201);
      });
      const rateAll = async (stars: number) => {
        for (const rater of ['chikondi', 'tawonga', 'kondwani']) {
          const reports = ['chikondi', 'tawonga', 'kondwani']
            .filter((s) => s !== rater)
            .map((s) => ({ userId: ids[s], came: true, stars }));
          await ctx
            .api(rater)
            .put(`/v1/pools/${pool}/checkin`, { reports })
            .expect(200);
        }
      };

      it('offers to save the crew when everyone rated each other 4+', async () => {
        await rateAll(5);
        const offer = await ctx
          .api('kondwani')
          .get(`/v1/pools/${pool}/drink-again`)
          .expect(200);
        expect(offer.body.eligible).toBe(true);
        expect(offer.body.people).toHaveLength(3);

        const crew = await ctx
          .api('kondwani')
          .post(`/v1/pools/${pool}/save-crew`, { name: 'The Mafuno crew' })
          .expect(201);
        expect(crew.body).toMatchObject({
          name: 'The Mafuno crew',
          isOwner: true,
        });
        expect(crew.body.members).toHaveLength(3);
      });

      it("doesn't offer it when someone gave less than 4 stars", async () => {
        await rateAll(5);
        await ctx
          .api('tawonga')
          .put(`/v1/pools/${pool}/checkin`, {
            reports: [{ userId: ids['kondwani'], came: true, stars: 3 }],
          })
          .expect(200);
        expect(
          (
            await ctx
              .api('kondwani')
              .get(`/v1/pools/${pool}/drink-again`)
              .expect(200)
          ).body.eligible,
        ).toBe(false);
        const res = await ctx
          .api('kondwani')
          .post(`/v1/pools/${pool}/save-crew`, { name: 'Nope' })
          .expect(409);
        expect(res.body.code).toBe('NOT_ELIGIBLE');
      });
    });
  });
});
