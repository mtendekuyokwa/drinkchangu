/**
 * The pool rules from docs/SPEC.md, as pure functions. No database, no clock:
 * callers pass `now`, which keeps every rule easy to test.
 *
 * Each check returns a Violation (why it's not allowed) or null (go ahead).
 */
import type { MemberRole, PoolStatus } from '../generated/prisma/enums.js';

export const HOUR = 60 * 60 * 1000;
export const LEAVE_CUTOFF_MS = 2 * HOUR;
export const MIN_LEAD_MS = 15 * 60 * 1000;
export const MAX_DAYS_AHEAD = 3;
export const MIN_PEOPLE = 2;
export const MAX_PEOPLE = 20;
export const SKIP_COOLDOWN_MS = 6 * HOUR;

export interface Violation {
  code: string;
  message: string;
  /** HTTP status the API should answer with. */
  status: 400 | 403 | 409;
}

const violation = (
  status: Violation['status'],
  code: string,
  message: string,
): Violation => ({
  status,
  code,
  message,
});

const CLOSED: PoolStatus[] = ['STOPPED', 'ENDED'];

export interface PoolFacts {
  status: PoolStatus;
  meetupAt: Date;
  maxPeople: number;
  priceMwk: number;
  verifiedOnly: boolean;
}

export interface MemberFacts {
  userId: string;
  role: MemberRole;
  pledgeMwk: number;
  paidAt: Date | null;
}

export const pledgedTotal = (members: Pick<MemberFacts, 'pledgeMwk'>[]) =>
  members.reduce((sum, member) => sum + member.pledgeMwk, 0);

export const percentFull = (pledged: number, price: number) =>
  price <= 0 ? 0 : Math.min(100, Math.round((pledged / price) * 100));

/** Free to back out (or lower a pledge) until 2 hours before the meetup. */
export const freeToLeaveUntil = (meetupAt: Date) =>
  new Date(meetupAt.getTime() - LEAVE_CUTOFF_MS);

export function validateNewPool(input: {
  meetupAt: Date;
  maxPeople: number;
  hostPledgeMwk: number;
  priceMwk: number;
  meetAtPrivate: boolean;
  verifiedOnly: boolean;
  now: Date;
}): Violation | null {
  const lead = input.meetupAt.getTime() - input.now.getTime();
  if (lead < MIN_LEAD_MS) {
    return violation(
      400,
      'MEETUP_TOO_SOON',
      'Pick a time at least 15 minutes from now.',
    );
  }
  if (lead > MAX_DAYS_AHEAD * 24 * HOUR) {
    return violation(
      400,
      'MEETUP_TOO_FAR',
      'Pools can be planned up to 3 days ahead.',
    );
  }
  if (input.maxPeople < MIN_PEOPLE || input.maxPeople > MAX_PEOPLE) {
    return violation(
      400,
      'BAD_GROUP_SIZE',
      `A pool is for ${MIN_PEOPLE} to ${MAX_PEOPLE} people.`,
    );
  }
  if (input.hostPledgeMwk <= 0 || input.hostPledgeMwk > input.priceMwk) {
    return violation(
      400,
      'BAD_PLEDGE',
      'Chip in something, but not more than the drink costs.',
    );
  }
  if (input.meetAtPrivate && !input.verifiedOnly) {
    return violation(
      400,
      'PRIVATE_NEEDS_VERIFIED',
      'Private places are for verified-only pools.',
    );
  }
  return null;
}

export function joinViolation(input: {
  pool: PoolFacts;
  activeMembers: MemberFacts[];
  userId: string;
  userVerified: boolean;
  pledgeMwk: number;
  now: Date;
}): Violation | null {
  const { pool, activeMembers } = input;
  if (activeMembers.some((member) => member.userId === input.userId)) {
    return violation(409, 'ALREADY_IN', "You're already in this pool.");
  }
  if (pool.status === 'FUNDED') {
    return violation(409, 'POOL_FUNDED', 'This glass is already full.');
  }
  if (pool.status !== 'OPEN') {
    return violation(
      409,
      'POOL_CLOSED',
      'This pool is no longer taking people.',
    );
  }
  if (input.now >= pool.meetupAt) {
    return violation(409, 'POOL_STARTED', 'This pool has already started.');
  }
  if (activeMembers.length >= pool.maxPeople) {
    return violation(409, 'POOL_FULL', 'No spots left.');
  }
  if (pool.verifiedOnly && !input.userVerified) {
    return violation(
      403,
      'VERIFICATION_REQUIRED',
      'This pool is for verified people only.',
    );
  }
  return pledgeAmountViolation(
    input.pledgeMwk,
    pool.priceMwk - pledgedTotal(activeMembers),
  );
}

export function pledgeChangeViolation(input: {
  pool: PoolFacts;
  member: MemberFacts;
  otherMembersPledged: number;
  newPledgeMwk: number;
  now: Date;
}): Violation | null {
  const { pool, member } = input;
  if (CLOSED.includes(pool.status)) {
    return violation(409, 'POOL_CLOSED', 'This pool is over.');
  }
  const lowering = input.newPledgeMwk < member.pledgeMwk;
  if (lowering && input.now >= freeToLeaveUntil(pool.meetupAt)) {
    return violation(
      409,
      'LOWER_AFTER_CUTOFF',
      'You can only raise your pledge within 2 hours of the meetup.',
    );
  }
  return pledgeAmountViolation(
    input.newPledgeMwk,
    pool.priceMwk - input.otherMembersPledged,
  );
}

/** No minimum (any amount helps), but no pledging past the price either. */
function pledgeAmountViolation(
  pledgeMwk: number,
  remainingMwk: number,
): Violation | null {
  if (!Number.isInteger(pledgeMwk) || pledgeMwk <= 0) {
    return violation(400, 'BAD_PLEDGE', 'Chip in a whole amount above zero.');
  }
  if (pledgeMwk > remainingMwk) {
    return violation(
      409,
      'PLEDGE_TOO_HIGH',
      `Only ${remainingMwk.toLocaleString('en-US')} MWK is left to cover.`,
    );
  }
  return null;
}

export type LeaveOutcome =
  { violation: Violation } | { violation: null; late: boolean };

export function leaveOutcome(input: {
  pool: PoolFacts;
  member: MemberFacts;
  now: Date;
}): LeaveOutcome {
  if (input.member.role === 'HOST') {
    return {
      violation: violation(
        409,
        'HOST_CANNOT_LEAVE',
        'Hosts stop the pool instead of leaving it.',
      ),
    };
  }
  if (CLOSED.includes(input.pool.status) || input.pool.status === 'LIVE') {
    return {
      violation: violation(
        409,
        'POOL_CLOSED',
        'This pool has already started or ended.',
      ),
    };
  }
  return {
    violation: null,
    late: input.now >= freeToLeaveUntil(input.pool.meetupAt),
  };
}

/** Hosts and co-hosts can remove someone before the meetup, and before that person has paid. */
export function removeViolation(input: {
  actor: Pick<MemberFacts, 'role'> | undefined;
  target: MemberFacts | undefined;
  pool: PoolFacts;
  now: Date;
}): Violation | null {
  if (!input.actor || input.actor.role === 'MEMBER') {
    return violation(403, 'NOT_HOST', 'Only the host can remove people.');
  }
  if (!input.target) {
    return violation(409, 'NOT_A_MEMBER', "That person isn't in this pool.");
  }
  if (input.target.role === 'HOST') {
    return violation(409, 'CANNOT_REMOVE_HOST', "The host can't be removed.");
  }
  if (input.now >= input.pool.meetupAt) {
    return violation(
      409,
      'MEETUP_STARTED',
      "The meetup has started, so you can't remove people now.",
    );
  }
  if (input.target.paidAt) {
    return violation(
      409,
      'MEMBER_PAID',
      "They've already paid, so they can't be removed.",
    );
  }
  return null;
}

/** Only the person who created the pool can stop it, at any time before it's over. */
export function stopViolation(input: {
  actor: Pick<MemberFacts, 'role'> | undefined;
  pool: PoolFacts;
}): Violation | null {
  if (input.actor?.role !== 'HOST') {
    return violation(403, 'NOT_HOST', 'Only the host can stop this pool.');
  }
  if (CLOSED.includes(input.pool.status)) {
    return violation(409, 'POOL_CLOSED', 'This pool is already over.');
  }
  return null;
}

/** OPEN <-> FUNDED as pledges come and go. Other statuses are left alone. */
export function statusForPledges(
  current: PoolStatus,
  pledged: number,
  price: number,
): PoolStatus {
  if (current === 'OPEN' && pledged >= price) return 'FUNDED';
  if (current === 'FUNDED' && pledged < price) return 'OPEN';
  return current;
}

export interface FeedCandidate {
  hostVerified: boolean;
  matchesFavourite: boolean;
  meetupAt: Date;
  distanceKm: number;
}

/**
 * Deck order: verified hosts first (the verification perk), then drinks the
 * viewer likes, then the soonest meetup, then the closest.
 */
export function compareFeed(a: FeedCandidate, b: FeedCandidate): number {
  if (a.hostVerified !== b.hostVerified) return a.hostVerified ? -1 : 1;
  if (a.matchesFavourite !== b.matchesFavourite)
    return a.matchesFavourite ? -1 : 1;
  const soonest = a.meetupAt.getTime() - b.meetupAt.getTime();
  if (soonest !== 0) return soonest;
  return a.distanceKm - b.distanceKm;
}
