/**
 * Invites, share links and crews (docs/SPEC.md §5b), as pure functions.
 */
import type {
  JoinRoute,
  MemberRole,
  PoolStatus,
} from '../generated/prisma/enums.js';
import type { Violation } from '../pools/pool.rules.js';

export const MAX_CREW_SIZE = 20;
/** "Drink again" needs everyone who came to have rated each other at least this. */
export const DRINK_AGAIN_MIN_STARS = 4;

const v = (
  status: Violation['status'],
  code: string,
  message: string,
): Violation => ({
  status,
  code,
  message,
});

/**
 * How someone gets into a pool. Invites and links skip the deck limit; people
 * from the deck only get the spots the host opened up (null = all of them).
 */
export function joinRoute(input: {
  invited: boolean;
  linkMatches: boolean;
  publicSpots: number | null;
  deckJoined: number;
}):
  | { route: JoinRoute; violation: null }
  | { route: null; violation: Violation } {
  if (input.invited) return { route: 'INVITE', violation: null };
  if (input.linkMatches) return { route: 'LINK', violation: null };
  if (input.publicSpots !== null && input.deckJoined >= input.publicSpots) {
    return {
      route: null,
      violation: v(
        409,
        'NO_PUBLIC_SPOTS',
        'The open spots are taken. The rest are for friends.',
      ),
    };
  }
  return { route: 'DECK', violation: null };
}

/** Spots a stranger in the deck could still take. */
export function deckSpotsLeft(input: {
  publicSpots: number | null;
  deckJoined: number;
  spotsLeft: number;
}): number {
  if (input.publicSpots === null) return input.spotsLeft;
  return Math.max(
    0,
    Math.min(input.spotsLeft, input.publicSpots - input.deckJoined),
  );
}

export function publicSpotsViolation(
  publicSpots: number | null,
  maxPeople: number,
): Violation | null {
  if (publicSpots === null) return null;
  if (
    !Number.isInteger(publicSpots) ||
    publicSpots < 0 ||
    publicSpots > maxPeople - 1
  ) {
    return v(
      400,
      'BAD_PUBLIC_SPOTS',
      `Open between 0 and ${maxPeople - 1} spots to people nearby.`,
    );
  }
  return null;
}

export function inviteViolation(input: {
  actorRole: MemberRole | undefined;
  poolStatus: PoolStatus;
  notFriends: string[];
}): Violation | null {
  if (input.actorRole !== 'HOST' && input.actorRole !== 'COHOST') {
    return v(403, 'NOT_HOST', 'Only the host can invite people.');
  }
  if (input.poolStatus !== 'OPEN') {
    return v(409, 'POOL_CLOSED', 'This pool is no longer taking people.');
  }
  if (input.notFriends.length > 0) {
    return v(
      403,
      'NOT_FRIENDS',
      'You can only invite people you have been out with.',
    );
  }
  return null;
}

/**
 * True when at least two people came and every one of them gave every other
 * one at least `minStars`. That's when the app offers "Save as a crew".
 */
export function everyoneRatedEachOther(
  attendeeIds: string[],
  checkIns: { raterId: string; subjectId: string; stars: number | null }[],
  minStars = DRINK_AGAIN_MIN_STARS,
): boolean {
  if (attendeeIds.length < 2) return false;
  return attendeeIds.every((rater) =>
    attendeeIds
      .filter((subject) => subject !== rater)
      .every((subject) =>
        checkIns.some(
          (c) =>
            c.raterId === rater &&
            c.subjectId === subject &&
            (c.stars ?? 0) >= minStars,
        ),
      ),
  );
}

export function crewSizeViolation(size: number): Violation | null {
  if (size < 2)
    return v(400, 'CREW_TOO_SMALL', 'A crew needs at least two people.');
  if (size > MAX_CREW_SIZE)
    return v(
      400,
      'CREW_TOO_BIG',
      `A crew can have up to ${MAX_CREW_SIZE} people.`,
    );
  return null;
}
