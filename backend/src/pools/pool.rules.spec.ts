import {
  compareFeed,
  freeToLeaveUntil,
  HOUR,
  joinViolation,
  leaveOutcome,
  percentFull,
  pledgeChangeViolation,
  pledgedTotal,
  removeViolation,
  statusForPledges,
  stopViolation,
  validateNewPool,
  type MemberFacts,
  type PoolFacts,
} from './pool.rules.js';

// The Gordon's Gin pool from the mockups: 45,000 MWK, 6 people, tonight at 7.
const now = new Date('2026-11-10T12:00:00Z');
const meetupAt = new Date('2026-11-10T17:00:00Z');
const pool = (overrides: Partial<PoolFacts> = {}): PoolFacts => ({
  status: 'OPEN',
  meetupAt,
  maxPeople: 6,
  priceMwk: 45_000,
  verifiedOnly: false,
  ...overrides,
});
const member = (
  userId: string,
  pledgeMwk: number,
  overrides: Partial<MemberFacts> = {},
): MemberFacts => ({
  userId,
  role: 'MEMBER',
  pledgeMwk,
  paidAt: null,
  ...overrides,
});
const crew = [
  member('chikondi', 9_000, { role: 'HOST' }),
  member('tawonga', 9_500),
  member('kondwani', 7_500),
  member('alinafe', 4_000),
]; // 30,000 pledged
const codeOf = (v: { code: string } | null) => v?.code ?? null;

describe('totals', () => {
  it('adds up pledges and rounds the percentage', () => {
    expect(pledgedTotal(crew)).toBe(30_000);
    expect(percentFull(31_500, 45_000)).toBe(70);
    expect(percentFull(50_000, 45_000)).toBe(100);
  });
});

describe('validateNewPool', () => {
  const base = {
    meetupAt,
    maxPeople: 6,
    hostPledgeMwk: 9_000,
    priceMwk: 45_000,
    meetAtPrivate: false,
    verifiedOnly: false,
    now,
  };

  it('accepts a normal pool', () => {
    expect(validateNewPool(base)).toBeNull();
  });

  it('needs at least 15 minutes and at most 3 days of notice', () => {
    expect(
      codeOf(
        validateNewPool({
          ...base,
          meetupAt: new Date(now.getTime() + 10 * 60_000),
        }),
      ),
    ).toBe('MEETUP_TOO_SOON');
    expect(
      codeOf(
        validateNewPool({
          ...base,
          meetupAt: new Date(now.getTime() + 73 * HOUR),
        }),
      ),
    ).toBe('MEETUP_TOO_FAR');
  });

  it('keeps the group between 2 and 20', () => {
    expect(codeOf(validateNewPool({ ...base, maxPeople: 1 }))).toBe(
      'BAD_GROUP_SIZE',
    );
    expect(codeOf(validateNewPool({ ...base, maxPeople: 21 }))).toBe(
      'BAD_GROUP_SIZE',
    );
  });

  it('allows a private place only for verified-only pools', () => {
    expect(codeOf(validateNewPool({ ...base, meetAtPrivate: true }))).toBe(
      'PRIVATE_NEEDS_VERIFIED',
    );
    expect(
      validateNewPool({ ...base, meetAtPrivate: true, verifiedOnly: true }),
    ).toBeNull();
  });
});

describe('joinViolation', () => {
  const join = (overrides: Partial<Parameters<typeof joinViolation>[0]> = {}) =>
    joinViolation({
      pool: pool(),
      activeMembers: crew,
      userId: 'luka',
      userVerified: false,
      pledgeMwk: 7_500,
      now,
      ...overrides,
    });

  it('lets an unverified person join an open pool with any amount', () => {
    expect(join()).toBeNull();
    expect(join({ pledgeMwk: 1 })).toBeNull(); // no minimum
  });

  it('refuses duplicates, full, funded, closed and started pools', () => {
    expect(codeOf(join({ userId: 'tawonga' }))).toBe('ALREADY_IN');
    expect(codeOf(join({ pool: pool({ maxPeople: 4 }) }))).toBe('POOL_FULL');
    expect(codeOf(join({ pool: pool({ status: 'FUNDED' }) }))).toBe(
      'POOL_FUNDED',
    );
    expect(codeOf(join({ pool: pool({ status: 'STOPPED' }) }))).toBe(
      'POOL_CLOSED',
    );
    expect(codeOf(join({ now: meetupAt }))).toBe('POOL_STARTED');
  });

  it('asks unverified people to verify for verified-only pools', () => {
    const verifiedOnly = pool({ verifiedOnly: true });
    expect(codeOf(join({ pool: verifiedOnly }))).toBe('VERIFICATION_REQUIRED');
    expect(join({ pool: verifiedOnly, userVerified: true })).toBeNull();
  });

  it("doesn't let a pledge go past the price", () => {
    expect(codeOf(join({ pledgeMwk: 15_001 }))).toBe('PLEDGE_TOO_HIGH');
    expect(join({ pledgeMwk: 15_000 })).toBeNull();
    expect(codeOf(join({ pledgeMwk: 0 }))).toBe('BAD_PLEDGE');
  });
});

describe('pledgeChangeViolation', () => {
  const change = (newPledgeMwk: number, at: Date) =>
    pledgeChangeViolation({
      pool: pool(),
      member: member('kondwani', 7_500),
      otherMembersPledged: 22_500,
      newPledgeMwk,
      now: at,
    });

  it('allows raising at any time, up to the price', () => {
    expect(
      change(9_000, new Date(meetupAt.getTime() - 30 * 60_000)),
    ).toBeNull();
    expect(codeOf(change(22_501, now))).toBe('PLEDGE_TOO_HIGH');
  });

  it('allows lowering only until 2 hours before', () => {
    expect(change(5_000, now)).toBeNull();
    expect(codeOf(change(5_000, freeToLeaveUntil(meetupAt)))).toBe(
      'LOWER_AFTER_CUTOFF',
    );
  });
});

describe('leaveOutcome', () => {
  it('is free before the cutoff and late after it', () => {
    expect(
      leaveOutcome({ pool: pool(), member: member('luka', 7_500), now }),
    ).toEqual({
      violation: null,
      late: false,
    });
    expect(
      leaveOutcome({
        pool: pool(),
        member: member('luka', 7_500),
        now: freeToLeaveUntil(meetupAt),
      }),
    ).toEqual({ violation: null, late: true });
  });

  it("doesn't let the host walk out; they stop the pool instead", () => {
    const outcome = leaveOutcome({ pool: pool(), member: crew[0]!, now });
    expect(codeOf(outcome.violation)).toBe('HOST_CANNOT_LEAVE');
  });
});

describe('removeViolation', () => {
  const host = { role: 'HOST' as const };
  it('lets the host remove an unpaid member before the meetup', () => {
    expect(
      removeViolation({
        actor: host,
        target: member('luka', 7_500),
        pool: pool(),
        now,
      }),
    ).toBeNull();
  });

  it('blocks removal by members, of the host, after the start, or once paid', () => {
    expect(
      codeOf(
        removeViolation({
          actor: { role: 'MEMBER' },
          target: member('luka', 1),
          pool: pool(),
          now,
        }),
      ),
    ).toBe('NOT_HOST');
    expect(
      codeOf(
        removeViolation({ actor: host, target: crew[0], pool: pool(), now }),
      ),
    ).toBe('CANNOT_REMOVE_HOST');
    expect(
      codeOf(
        removeViolation({
          actor: host,
          target: member('luka', 1),
          pool: pool(),
          now: meetupAt,
        }),
      ),
    ).toBe('MEETUP_STARTED');
    expect(
      codeOf(
        removeViolation({
          actor: host,
          target: member('luka', 1, { paidAt: now }),
          pool: pool(),
          now,
        }),
      ),
    ).toBe('MEMBER_PAID');
  });
});

describe('stopViolation', () => {
  it('lets only the host stop, and only once', () => {
    expect(
      stopViolation({
        actor: { role: 'HOST' },
        pool: pool({ status: 'LIVE' }),
      }),
    ).toBeNull();
    expect(
      codeOf(stopViolation({ actor: { role: 'COHOST' }, pool: pool() })),
    ).toBe('NOT_HOST');
    expect(
      codeOf(
        stopViolation({
          actor: { role: 'HOST' },
          pool: pool({ status: 'STOPPED' }),
        }),
      ),
    ).toBe('POOL_CLOSED');
  });
});

describe('statusForPledges', () => {
  it('flips between OPEN and FUNDED as money comes and goes', () => {
    expect(statusForPledges('OPEN', 45_000, 45_000)).toBe('FUNDED');
    expect(statusForPledges('FUNDED', 37_500, 45_000)).toBe('OPEN');
    expect(statusForPledges('LIVE', 10, 45_000)).toBe('LIVE');
  });
});

describe('compareFeed', () => {
  const card = (overrides: Partial<Parameters<typeof compareFeed>[0]>) => ({
    hostVerified: false,
    matchesFavourite: false,
    meetupAt,
    distanceKm: 1,
    ...overrides,
  });

  it('puts verified hosts first, then favourites, then soonest, then closest', () => {
    const sorted = [
      card({ distanceKm: 3 }),
      card({ matchesFavourite: true }),
      card({ hostVerified: true }),
      card({ meetupAt: new Date(meetupAt.getTime() - HOUR) }),
      card({ distanceKm: 0.5 }),
    ].sort(compareFeed);
    expect(sorted[0]!.hostVerified).toBe(true);
    expect(sorted[1]!.matchesFavourite).toBe(true);
    expect(sorted[2]!.meetupAt.getTime()).toBe(meetupAt.getTime() - HOUR);
    expect(sorted[3]!.distanceKm).toBe(0.5);
    expect(sorted[4]!.distanceKm).toBe(3);
  });
});
