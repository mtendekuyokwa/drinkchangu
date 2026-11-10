import { HOUR } from '../pools/pool.rules.js';
import {
  cohostViolation,
  hostOnlyViolation,
  isDueToGoLive,
  isStale,
  reviewRoundViolation,
  roundStatusFor,
  roundViolation,
  startViolation,
} from './party.rules.js';

const now = new Date('2026-11-10T17:00:00Z');
const pool = (overrides = {}) => ({
  status: 'FUNDED' as const,
  meetupAt: now,
  partyId: null,
  ...overrides,
});

describe('going live', () => {
  it('is due once the meetup time arrives, funded or not', () => {
    expect(isDueToGoLive(pool(), now)).toBe(true);
    expect(isDueToGoLive(pool({ status: 'OPEN' }), now)).toBe(true);
    expect(
      isDueToGoLive(pool({ meetupAt: new Date(now.getTime() + 60_000) }), now),
    ).toBe(false);
    expect(isDueToGoLive(pool({ status: 'STOPPED' }), now)).toBe(false);
  });

  it('lets the host start up to 2 hours early, and nobody else', () => {
    const early = pool({ meetupAt: new Date(now.getTime() + HOUR) });
    expect(startViolation({ actorRole: 'HOST', pool: early, now })).toBeNull();
    expect(
      startViolation({ actorRole: 'MEMBER', pool: early, now })?.code,
    ).toBe('NOT_HOST');
    expect(
      startViolation({
        actorRole: 'HOST',
        pool: pool({ meetupAt: new Date(now.getTime() + 3 * HOUR) }),
        now,
      })?.code,
    ).toBe('TOO_EARLY');
    expect(
      startViolation({ actorRole: 'HOST', pool: pool({ partyId: 'p1' }), now })
        ?.code,
    ).toBe('ALREADY_PARTY');
  });
});

describe('rounds', () => {
  const base = {
    actorRole: 'MEMBER' as const,
    partyEnded: false,
    meetupAt: new Date(now.getTime() + HOUR),
    maxPeople: 8,
    pledgeMwk: 3_000,
    priceMwk: 30_000,
    now,
  };

  it('posts host and co-host rounds directly and holds member suggestions', () => {
    expect(roundStatusFor('HOST')).toBe('OPEN');
    expect(roundStatusFor('COHOST')).toBe('OPEN');
    expect(roundStatusFor('MEMBER')).toBe('PROPOSED');
  });

  it('accepts a sensible round and rejects bad ones', () => {
    expect(roundViolation(base)).toBeNull();
    expect(roundViolation({ ...base, actorRole: undefined })?.code).toBe(
      'NOT_AT_PARTY',
    );
    expect(roundViolation({ ...base, partyEnded: true })?.code).toBe(
      'PARTY_ENDED',
    );
    expect(
      roundViolation({ ...base, meetupAt: new Date(now.getTime() + 13 * HOUR) })
        ?.code,
    ).toBe('BAD_ROUND_TIME');
    expect(roundViolation({ ...base, pledgeMwk: 40_000 })?.code).toBe(
      'BAD_PLEDGE',
    );
  });

  it('lets only managers review suggestions that are still pending', () => {
    const proposed = { status: 'PROPOSED' as const };
    expect(
      reviewRoundViolation({ actorRole: 'COHOST', round: proposed }),
    ).toBeNull();
    expect(
      reviewRoundViolation({ actorRole: 'MEMBER', round: proposed })?.code,
    ).toBe('NOT_HOST');
    expect(
      reviewRoundViolation({ actorRole: 'HOST', round: { status: 'OPEN' } })
        ?.code,
    ).toBe('NOT_PROPOSED');
  });
});

describe('host controls', () => {
  it('keeps open-to-join, co-host and ending for the host', () => {
    expect(
      hostOnlyViolation({ actorRole: 'HOST', partyEnded: false }),
    ).toBeNull();
    expect(
      hostOnlyViolation({ actorRole: 'COHOST', partyEnded: false })?.code,
    ).toBe('NOT_HOST');
    expect(
      hostOnlyViolation({ actorRole: 'HOST', partyEnded: true })?.code,
    ).toBe('PARTY_ENDED');
  });

  it('only makes someone at the party co-host', () => {
    expect(
      cohostViolation({
        actorRole: 'HOST',
        partyEnded: false,
        candidate: { role: 'MEMBER' },
      }),
    ).toBeNull();
    expect(
      cohostViolation({
        actorRole: 'HOST',
        partyEnded: false,
        candidate: undefined,
      })?.code,
    ).toBe('NOT_AT_PARTY');
  });

  it('ends forgotten parties after 12 hours', () => {
    expect(
      isStale(
        { startedAt: new Date(now.getTime() - 12 * HOUR), endedAt: null },
        now,
      ),
    ).toBe(true);
    expect(
      isStale(
        { startedAt: new Date(now.getTime() - 11 * HOUR), endedAt: null },
        now,
      ),
    ).toBe(false);
  });
});
