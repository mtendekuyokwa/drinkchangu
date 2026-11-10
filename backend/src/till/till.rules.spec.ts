import {
  paidViolation,
  resolveViolation,
  tillShares,
  tillViolation,
} from './till.rules.js';

// The gin pool from the "At the till" mockup: 45,000 pledged by six people.
const crew = [
  { userId: 'chikondi', pledgeMwk: 9_000 },
  { userId: 'tawonga', pledgeMwk: 9_500 },
  { userId: 'kondwani', pledgeMwk: 7_500 },
  { userId: 'alinafe', pledgeMwk: 4_000 },
  { userId: 'luka', pledgeMwk: 7_500 },
  { userId: 'you', pledgeMwk: 7_500 },
];
const total = (shares: { amountMwk: number }[]) =>
  shares.reduce((s, x) => s + x.amountMwk, 0);

describe('tillShares', () => {
  it('splits a price rise evenly: 46,500 vs 45,000 is +250 each', () => {
    const shares = tillShares(crew, 46_500);
    expect(shares.every((s) => s.extraMwk === 250)).toBe(true);
    expect(total(shares)).toBe(46_500);
  });

  it("splits a missing person's share among the five who came", () => {
    const present = crew.filter((c) => c.userId !== 'luka');
    const shares = tillShares(present, 46_500);
    // 7,750 (Luka's 7,500 + his 250) over 5 = 1,550 more each on top of the 250.
    expect(shares.every((s) => s.extraMwk === 1_800)).toBe(true);
    expect(total(shares)).toBe(46_500);
  });

  it('keeps the total exact when it does not divide evenly', () => {
    const shares = tillShares(crew, 45_001);
    expect(total(shares)).toBe(45_001);
    expect(shares.filter((s) => s.extraMwk === 1)).toHaveLength(1);
  });

  it('lowers everyone in proportion when swapping to a cheaper bottle', () => {
    const shares = tillShares(crew, 28_000);
    expect(total(shares)).toBe(28_000);
    expect(
      shares.every((s) => s.amountMwk > 0 && s.amountMwk < s.pledgeMwk),
    ).toBe(true);
    const alinafe = shares.find((s) => s.userId === 'alinafe')!;
    const tawonga = shares.find((s) => s.userId === 'tawonga')!;
    expect(alinafe.amountMwk).toBeLessThan(tawonga.amountMwk);
  });

  it('returns nothing when nobody is paying', () => {
    expect(tillShares([], 10_000)).toEqual([]);
  });
});

describe('tillViolation', () => {
  const pool = { status: 'FUNDED' as const, paidAt: null };
  it('lets members act and keeps manager actions for hosts', () => {
    expect(
      tillViolation({ member: { role: 'MEMBER', noShow: false }, pool }),
    ).toBeNull();
    expect(
      tillViolation({
        member: { role: 'MEMBER', noShow: false },
        pool,
        managerOnly: true,
      })?.code,
    ).toBe('NOT_HOST');
    expect(
      tillViolation({
        member: { role: 'COHOST', noShow: false },
        pool,
        managerOnly: true,
      }),
    ).toBeNull();
  });

  it('refuses outsiders, closed pools, settled tills and no-shows', () => {
    expect(tillViolation({ member: undefined, pool })?.code).toBe(
      'NOT_A_MEMBER',
    );
    expect(
      tillViolation({
        member: { role: 'HOST', noShow: false },
        pool: { status: 'STOPPED', paidAt: null },
      })?.code,
    ).toBe('POOL_CLOSED');
    expect(
      tillViolation({
        member: { role: 'HOST', noShow: false },
        pool: { ...pool, paidAt: new Date() },
      })?.code,
    ).toBe('ALREADY_PAID');
    expect(
      tillViolation({ member: { role: 'MEMBER', noShow: true }, pool })?.code,
    ).toBe('MARKED_NO_SHOW');
  });
});

describe('resolveViolation and paidViolation', () => {
  it('needs someone missing and someone present to split', () => {
    expect(
      resolveViolation({
        option: 'SPLIT',
        missingCount: 0,
        arrivedCount: 5,
        swapPriceVenueMatches: null,
      })?.code,
    ).toBe('NOBODY_MISSING');
    expect(
      resolveViolation({
        option: 'SPLIT',
        missingCount: 1,
        arrivedCount: 0,
        swapPriceVenueMatches: null,
      })?.code,
    ).toBe('NOBODY_HERE');
    expect(
      resolveViolation({
        option: 'SPLIT',
        missingCount: 1,
        arrivedCount: 5,
        swapPriceVenueMatches: null,
      }),
    ).toBeNull();
  });

  it('only swaps to a drink at the same till', () => {
    expect(
      resolveViolation({
        option: 'SWAP',
        missingCount: 0,
        arrivedCount: 1,
        swapPriceVenueMatches: false,
      })?.code,
    ).toBe('SWAP_SAME_TILL');
    expect(
      resolveViolation({
        option: 'SWAP',
        missingCount: 0,
        arrivedCount: 1,
        swapPriceVenueMatches: true,
      }),
    ).toBeNull();
  });

  it('settles only when everyone counted is at the till', () => {
    expect(paidViolation({ missingCount: 1, arrivedCount: 5 })?.code).toBe(
      'SOMEONE_MISSING',
    );
    expect(paidViolation({ missingCount: 0, arrivedCount: 0 })?.code).toBe(
      'NOBODY_HERE',
    );
    expect(paidViolation({ missingCount: 0, arrivedCount: 6 })).toBeNull();
  });
});
