/**
 * Party and round rules (docs/SPEC.md §5), as pure functions.
 * A pool becomes a party when its meetup starts. Each later round is a pool
 * with partyId set. Hosts and co-hosts post rounds; members suggest them.
 */
import type { MemberRole, PoolStatus } from '../generated/prisma/enums.js';
import {
  HOUR,
  MAX_PEOPLE,
  MIN_PEOPLE,
  type Violation,
} from '../pools/pool.rules.js';

/** The host can start the party up to 2 hours early ("we're all here"). */
export const EARLY_START_MS = 2 * HOUR;
/** Parties nobody ended are closed automatically after this long. */
export const AUTO_END_AFTER_MS = 12 * HOUR;
/** Rounds can be planned up to this far ahead. */
export const ROUND_MAX_AHEAD_MS = 12 * HOUR;

const v = (
  status: Violation['status'],
  code: string,
  message: string,
): Violation => ({
  status,
  code,
  message,
});

const isManager = (role: MemberRole | undefined) =>
  role === 'HOST' || role === 'COHOST';

/** Pools whose meetup time has arrived and that aren't a party (or round) yet. */
export function isDueToGoLive(
  pool: { status: PoolStatus; meetupAt: Date; partyId: string | null },
  now: Date,
): boolean {
  return (
    (pool.status === 'OPEN' || pool.status === 'FUNDED') && pool.meetupAt <= now
  );
}

export function startViolation(input: {
  actorRole: MemberRole | undefined;
  pool: { status: PoolStatus; meetupAt: Date; partyId: string | null };
  now: Date;
}): Violation | null {
  if (input.actorRole !== 'HOST')
    return v(403, 'NOT_HOST', 'Only the host can start the party.');
  if (input.pool.partyId)
    return v(409, 'ALREADY_PARTY', 'This is already part of a party.');
  if (input.pool.status !== 'OPEN' && input.pool.status !== 'FUNDED') {
    return v(409, 'POOL_CLOSED', "This pool can't start a party.");
  }
  if (input.now.getTime() < input.pool.meetupAt.getTime() - EARLY_START_MS) {
    return v(
      409,
      'TOO_EARLY',
      'You can start the party up to 2 hours before the meetup.',
    );
  }
  return null;
}

/** Hosts and co-hosts post rounds straight away; anyone else's goes to the host first. */
export function roundStatusFor(role: MemberRole): PoolStatus {
  return isManager(role) ? 'OPEN' : 'PROPOSED';
}

export function roundViolation(input: {
  actorRole: MemberRole | undefined;
  partyEnded: boolean;
  meetupAt: Date;
  maxPeople: number;
  pledgeMwk: number;
  priceMwk: number;
  now: Date;
}): Violation | null {
  if (!input.actorRole)
    return v(403, 'NOT_AT_PARTY', "You're not at this party.");
  if (input.partyEnded) return v(409, 'PARTY_ENDED', 'This party is over.');
  const lead = input.meetupAt.getTime() - input.now.getTime();
  if (lead < -60_000 || lead > ROUND_MAX_AHEAD_MS) {
    return v(
      400,
      'BAD_ROUND_TIME',
      'Pick a time between now and 12 hours from now.',
    );
  }
  if (input.maxPeople < MIN_PEOPLE || input.maxPeople > MAX_PEOPLE) {
    return v(
      400,
      'BAD_GROUP_SIZE',
      `A round is for ${MIN_PEOPLE} to ${MAX_PEOPLE} people.`,
    );
  }
  if (input.pledgeMwk <= 0 || input.pledgeMwk > input.priceMwk) {
    return v(
      400,
      'BAD_PLEDGE',
      'Chip in something, but not more than the round costs.',
    );
  }
  return null;
}

/** Confirming or declining a suggested round. */
export function reviewRoundViolation(input: {
  actorRole: MemberRole | undefined;
  round: { status: PoolStatus } | undefined;
}): Violation | null {
  if (!isManager(input.actorRole)) {
    return v(403, 'NOT_HOST', 'Only the host or co-host can confirm rounds.');
  }
  if (!input.round) return v(409, 'ROUND_NOT_FOUND', 'That round is gone.');
  if (input.round.status !== 'PROPOSED') {
    return v(409, 'NOT_PROPOSED', 'That round is already decided.');
  }
  return null;
}

/** Toggling "open to join", choosing a co-host and ending: the host only. */
export function hostOnlyViolation(input: {
  actorRole: MemberRole | undefined;
  partyEnded: boolean;
}): Violation | null {
  if (input.actorRole !== 'HOST')
    return v(403, 'NOT_HOST', 'Only the host can do that.');
  if (input.partyEnded) return v(409, 'PARTY_ENDED', 'This party is over.');
  return null;
}

export function cohostViolation(input: {
  actorRole: MemberRole | undefined;
  partyEnded: boolean;
  candidate: { role: MemberRole } | undefined;
}): Violation | null {
  const base = hostOnlyViolation(input);
  if (base) return base;
  if (!input.candidate)
    return v(409, 'NOT_AT_PARTY', "That person isn't at this party.");
  if (input.candidate.role === 'HOST')
    return v(409, 'ALREADY_HOST', "You're already the host.");
  return null;
}

export function isStale(
  party: { startedAt: Date; endedAt: Date | null },
  now: Date,
): boolean {
  return (
    party.endedAt === null &&
    now.getTime() - party.startedAt.getTime() >= AUTO_END_AFTER_MS
  );
}
