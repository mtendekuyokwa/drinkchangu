import {
  crewSizeViolation,
  deckSpotsLeft,
  everyoneRatedEachOther,
  inviteViolation,
  joinRoute,
  publicSpotsViolation,
} from './social.rules.js';

describe('joinRoute', () => {
  const base = {
    invited: false,
    linkMatches: false,
    publicSpots: 3,
    deckJoined: 0,
  };

  it('lets invites and links in even when the deck spots are gone', () => {
    expect(joinRoute({ ...base, invited: true, deckJoined: 3 }).route).toBe(
      'INVITE',
    );
    expect(joinRoute({ ...base, linkMatches: true, deckJoined: 3 }).route).toBe(
      'LINK',
    );
  });

  it('gives people from the deck only the spots the host opened', () => {
    expect(joinRoute(base).route).toBe('DECK');
    expect(joinRoute({ ...base, deckJoined: 3 }).violation?.code).toBe(
      'NO_PUBLIC_SPOTS',
    );
    expect(joinRoute({ ...base, publicSpots: 0 }).violation?.code).toBe(
      'NO_PUBLIC_SPOTS',
    );
    expect(
      joinRoute({ ...base, publicSpots: null, deckJoined: 99 }).route,
    ).toBe('DECK');
  });
});

describe('deckSpotsLeft', () => {
  it('is the smaller of the open spots and the seats left', () => {
    expect(deckSpotsLeft({ publicSpots: 3, deckJoined: 1, spotsLeft: 5 })).toBe(
      2,
    );
    expect(deckSpotsLeft({ publicSpots: 3, deckJoined: 0, spotsLeft: 1 })).toBe(
      1,
    );
    expect(
      deckSpotsLeft({ publicSpots: null, deckJoined: 0, spotsLeft: 4 }),
    ).toBe(4);
    expect(deckSpotsLeft({ publicSpots: 0, deckJoined: 0, spotsLeft: 4 })).toBe(
      0,
    );
  });
});

describe('publicSpotsViolation', () => {
  it('allows 0 (friends only) up to every seat but the host', () => {
    expect(publicSpotsViolation(0, 6)).toBeNull();
    expect(publicSpotsViolation(5, 6)).toBeNull();
    expect(publicSpotsViolation(6, 6)?.code).toBe('BAD_PUBLIC_SPOTS');
    expect(publicSpotsViolation(null, 6)).toBeNull();
  });
});

describe('inviteViolation', () => {
  it('lets hosts invite friends into open pools only', () => {
    expect(
      inviteViolation({
        actorRole: 'HOST',
        poolStatus: 'OPEN',
        notFriends: [],
      }),
    ).toBeNull();
    expect(
      inviteViolation({
        actorRole: 'MEMBER',
        poolStatus: 'OPEN',
        notFriends: [],
      })?.code,
    ).toBe('NOT_HOST');
    expect(
      inviteViolation({
        actorRole: 'HOST',
        poolStatus: 'FUNDED',
        notFriends: [],
      })?.code,
    ).toBe('POOL_CLOSED');
    expect(
      inviteViolation({
        actorRole: 'HOST',
        poolStatus: 'OPEN',
        notFriends: ['x'],
      })?.code,
    ).toBe('NOT_FRIENDS');
  });
});

describe('everyoneRatedEachOther', () => {
  const rate = (raterId: string, subjectId: string, stars: number) => ({
    raterId,
    subjectId,
    stars,
  });
  const all4 = ['a', 'b', 'c'].flatMap((r) =>
    ['a', 'b', 'c'].filter((s) => s !== r).map((s) => rate(r, s, 4)),
  );

  it('is true only when every pair rated each other 4+', () => {
    expect(everyoneRatedEachOther(['a', 'b', 'c'], all4)).toBe(true);
    expect(
      everyoneRatedEachOther(
        ['a', 'b', 'c'],
        [...all4.slice(1), rate('a', 'b', 3)],
      ),
    ).toBe(false);
    expect(everyoneRatedEachOther(['a', 'b', 'c'], all4.slice(1))).toBe(false);
  });

  it('needs at least two people', () => {
    expect(everyoneRatedEachOther(['a'], [])).toBe(false);
  });
});

describe('crewSizeViolation', () => {
  it('keeps crews between 2 and 20', () => {
    expect(crewSizeViolation(2)).toBeNull();
    expect(crewSizeViolation(1)?.code).toBe('CREW_TOO_SMALL');
    expect(crewSizeViolation(21)?.code).toBe('CREW_TOO_BIG');
  });
});
