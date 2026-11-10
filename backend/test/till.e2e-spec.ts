import {
  createTestApp,
  inHours,
  resetDatabase,
  seedVenues,
  signUp,
  type TestContext,
} from './test-app.js';

// The "At the till" mockup: six people, 45,000 pledged for Gordon's.
const pledges: [string, number][] = [
  ['chikondi', 9_000],
  ['tawonga', 9_500],
  ['kondwani', 7_500],
  ['alinafe', 4_000],
  ['luka', 7_500],
  ['you', 7_500],
];

describe('At the till (e2e)', () => {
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
    for (const [uid] of pledges) await signUp(ctx, uid);
    venues = await seedVenues(ctx, 'chikondi');
    const [[host, hostPledge], ...rest] = pledges as [
      [string, number],
      ...[string, number][],
    ];
    const pool = await ctx
      .api(host)
      .post('/v1/pools', {
        venuePriceId: venues.gordons,
        meetAt: { kind: 'venue', venueId: venues.barId },
        meetupAt: inHours(1),
        maxPeople: 6,
        pledgeMwk: hostPledge,
      })
      .expect(201);
    poolId = pool.body.id;
    for (const [uid, amount] of rest) {
      await ctx
        .api(uid)
        .post(`/v1/pools/${poolId}/join`, { pledgeMwk: amount })
        .expect(201);
    }
  });

  const arrive = (...uids: string[]) =>
    Promise.all(
      uids.map((uid) =>
        ctx.api(uid).post(`/v1/pools/${poolId}/till/arrive`).expect(201),
      ),
    );
  const amounts = (body: {
    people: { name: string; amountMwk: number; noShow: boolean }[];
  }) =>
    Object.fromEntries(
      body.people.filter((p) => !p.noShow).map((p) => [p.name, p.amountMwk]),
    );

  it('runs the mockup night: price check, Luka missing, split, paid', async () => {
    await arrive('chikondi', 'tawonga', 'kondwani', 'alinafe', 'you');

    const memberTry = await ctx
      .api('tawonga')
      .put(`/v1/pools/${poolId}/till/price`, { tillPriceMwk: 46_500 })
      .expect(403);
    expect(memberTry.body.code).toBe('NOT_HOST');

    const priced = await ctx
      .api('chikondi')
      .put(`/v1/pools/${poolId}/till/price`, { tillPriceMwk: 46_500 })
      .expect(200);
    expect(priced.body).toMatchObject({
      totalMwk: 46_500,
      differenceMwk: 1_500,
      arrivedCount: 5,
      countedCount: 6,
    });
    expect(
      priced.body.people.every((p: { extraMwk: number }) => p.extraMwk === 250),
    ).toBe(true);

    // The confirmed till price goes back into the venue's price list, unverified.
    const listed = await ctx.prisma.venuePrice.findUniqueOrThrow({
      where: { id: venues.gordons },
    });
    expect(listed).toMatchObject({ priceMwk: 46_500, verified: false });

    const tooSoon = await ctx
      .api('chikondi')
      .post(`/v1/pools/${poolId}/till/paid`)
      .expect(409);
    expect(tooSoon.body.code).toBe('SOMEONE_MISSING');

    const split = await ctx
      .api('chikondi')
      .post(`/v1/pools/${poolId}/till/resolve`, { option: 'SPLIT' })
      .expect(201);
    expect(split.body.countedCount).toBe(5);
    expect(amounts(split.body)).toEqual({
      Chikondi: 10_800,
      Tawonga: 11_300,
      Kondwani: 9_300,
      Alinafe: 5_800,
      You: 9_300,
    });

    const paid = await ctx
      .api('chikondi')
      .post(`/v1/pools/${poolId}/till/paid`)
      .expect(201);
    expect(paid.body.paidAt).not.toBeNull();
    const logged = await ctx.prisma.poolMember.findMany({
      where: { poolId, paidAt: { not: null } },
    });
    expect(logged.reduce((sum, m) => sum + (m.paidMwk ?? 0), 0)).toBe(46_500);

    const again = await ctx
      .api('chikondi')
      .post(`/v1/pools/${poolId}/till/paid`)
      .expect(409);
    expect(again.body.code).toBe('ALREADY_PAID');
    // Luka, marked absent, can't check in afterwards.
    const late = await ctx
      .api('luka')
      .post(`/v1/pools/${poolId}/till/arrive`)
      .expect(409);
    expect(late.body.code).toBe('ALREADY_PAID');
  });

  it('swaps to a cheaper bottle at the same till, and everyone pays less', async () => {
    const swapped = await ctx
      .api('chikondi')
      .post(`/v1/pools/${poolId}/till/resolve`, {
        option: 'SWAP',
        venuePriceId: venues.malawiGin,
      })
      .expect(201);
    expect(swapped.body).toMatchObject({
      drink: { name: 'Malawi Gin' },
      totalMwk: 14_000,
    });
    const paying = swapped.body.people as {
      pledgeMwk: number;
      amountMwk: number;
    }[];
    expect(paying.reduce((s, p) => s + p.amountMwk, 0)).toBe(14_000);
    expect(paying.every((p) => p.amountMwk < p.pledgeMwk)).toBe(true);

    const elsewhere = await ctx
      .api('chikondi')
      .post(`/v1/pools/${poolId}/till/resolve`, {
        option: 'SWAP',
        venuePriceId: venues.lager,
      })
      .expect(400);
    expect(elsewhere.body.code).toBe('SWAP_SAME_TILL');
  });

  it('can wait 10 minutes or stop the pool from the till', async () => {
    const waiting = await ctx
      .api('chikondi')
      .post(`/v1/pools/${poolId}/till/resolve`, { option: 'WAIT' })
      .expect(201);
    expect(new Date(waiting.body.waitUntil).getTime()).toBeGreaterThan(
      Date.now() + 9 * 60_000,
    );

    await ctx
      .api('chikondi')
      .post(`/v1/pools/${poolId}/till/resolve`, { option: 'STOP' })
      .expect(201);
    const pool = await ctx.prisma.pool.findUniqueOrThrow({
      where: { id: poolId },
    });
    expect(pool.status).toBe('STOPPED');
  });

  it('keeps the till to members', async () => {
    await signUp(ctx, 'outsider');
    const res = await ctx
      .api('outsider')
      .get(`/v1/pools/${poolId}/till`)
      .expect(403);
    expect(res.body.code).toBe('NOT_A_MEMBER');
  });
});
