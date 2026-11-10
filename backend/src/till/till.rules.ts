/**
 * "At the till" rules (docs/SPEC.md §4, At the till), as pure functions.
 * Everyone meets at the buy-at venue, taps "I'm here", and the app works out
 * exactly what each person pays.
 */
import type {
  MemberRole,
  PoolStatus,
  TillOption,
} from '../generated/prisma/enums.js';
import type { Violation } from '../pools/pool.rules.js';

export const TILL_WAIT_MS = 10 * 60 * 1000;

const v = (
  status: Violation['status'],
  code: string,
  message: string,
): Violation => ({
  status,
  code,
  message,
});

export interface Share {
  userId: string;
  pledgeMwk: number;
  amountMwk: number;
  /** amount - pledge: positive means topping up, negative means paying less. */
  extraMwk: number;
}

/**
 * Splits `totalMwk` across the people paying.
 * - Costs more than pledged (price went up, someone's missing, pool was short):
 *   the difference is split evenly, e.g. 1,500 over 6 people = +250 each.
 * - Costs less (swapped to a cheaper bottle): everyone pays less in proportion
 *   to what they pledged, so nobody goes below zero.
 * Amounts always add up to exactly `totalMwk`.
 */
export function tillShares(
  payers: { userId: string; pledgeMwk: number }[],
  totalMwk: number,
): Share[] {
  if (payers.length === 0) return [];
  const pledged = payers.reduce((sum, p) => sum + p.pledgeMwk, 0);
  const diff = totalMwk - pledged;

  let amounts: number[];
  if (diff >= 0 || pledged === 0) {
    const base = Math.floor(diff / payers.length);
    let leftover = diff - base * payers.length;
    amounts = payers.map((p) => p.pledgeMwk + base + (leftover-- > 0 ? 1 : 0));
  } else {
    // Largest-remainder rounding keeps the total exact.
    const exact = payers.map((p) => (p.pledgeMwk / pledged) * totalMwk);
    amounts = exact.map(Math.floor);
    let leftover = totalMwk - amounts.reduce((a, b) => a + b, 0);
    const order = exact
      .map((value, index) => ({ index, remainder: value - Math.floor(value) }))
      .sort((a, b) => b.remainder - a.remainder);
    for (const { index } of order) {
      if (leftover-- <= 0) break;
      amounts[index]! += 1;
    }
  }
  return payers.map((p, i) => ({
    userId: p.userId,
    pledgeMwk: p.pledgeMwk,
    amountMwk: amounts[i]!,
    extraMwk: amounts[i]! - p.pledgeMwk,
  }));
}

const ACTIVE_TILL: PoolStatus[] = ['OPEN', 'FUNDED', 'LIVE'];

/** Anything a member does at the till. */
export function tillViolation(input: {
  member: { role: MemberRole; noShow: boolean } | undefined;
  pool: { status: PoolStatus; paidAt: Date | null };
  managerOnly?: boolean;
}): Violation | null {
  if (!input.member) return v(403, 'NOT_A_MEMBER', "You're not in this pool.");
  if (!ACTIVE_TILL.includes(input.pool.status)) {
    return v(409, 'POOL_CLOSED', 'This pool is over.');
  }
  if (input.pool.paidAt)
    return v(409, 'ALREADY_PAID', 'The till is already settled.');
  if (input.managerOnly && input.member.role === 'MEMBER') {
    return v(403, 'NOT_HOST', 'Only the host or co-host can do that.');
  }
  if (input.member.noShow) {
    return v(
      409,
      'MARKED_NO_SHOW',
      'You were marked as not coming to this one.',
    );
  }
  return null;
}

export function resolveViolation(input: {
  option: TillOption;
  missingCount: number;
  arrivedCount: number;
  swapPriceVenueMatches: boolean | null;
}): Violation | null {
  if (input.option === 'SPLIT') {
    if (input.missingCount === 0)
      return v(409, 'NOBODY_MISSING', "Everyone's here.");
    if (input.arrivedCount === 0) {
      return v(
        409,
        'NOBODY_HERE',
        'At least one person has to be at the till.',
      );
    }
  }
  if (input.option === 'SWAP' && input.swapPriceVenueMatches !== true) {
    return v(
      400,
      'SWAP_SAME_TILL',
      'Swap to a drink listed at the same place.',
    );
  }
  return null;
}

/** "We've paid" needs everyone who's still counted to be at the till. */
export function paidViolation(input: {
  missingCount: number;
  arrivedCount: number;
}): Violation | null {
  if (input.arrivedCount === 0)
    return v(409, 'NOBODY_HERE', 'Nobody is at the till yet.');
  if (input.missingCount > 0) {
    return v(
      409,
      'SOMEONE_MISSING',
      "Someone isn't here yet. Wait, split their share, or swap.",
    );
  }
  return null;
}
