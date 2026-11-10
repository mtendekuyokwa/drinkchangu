/**
 * Check-in, reliability and rating rules (docs/SPEC.md §7), as pure functions.
 */
import type { MemberStatus, PoolStatus } from '../generated/prisma/enums.js';
import type { Violation } from '../pools/pool.rules.js';

/** Check-ins stay open for a week after the meetup. */
export const CHECKIN_WINDOW_MS = 7 * 24 * 60 * 60 * 1000;
/** Averages are hidden until there are enough ratings that nobody can work out who gave which. */
export const MIN_RATINGS_TO_SHOW = 3;

const v = (
  status: Violation['status'],
  code: string,
  message: string,
): Violation => ({
  status,
  code,
  message,
});

/** A meetup "happened" once it went live (or ended). Stopped pools never count. */
export const HAPPENED: PoolStatus[] = ['LIVE', 'ENDED'];

export function checkInViolation(input: {
  pool: { status: PoolStatus; meetupAt: Date };
  rater: { status: MemberStatus; noShow: boolean } | undefined;
  now: Date;
}): Violation | null {
  if (!input.rater || input.rater.status !== 'ACTIVE') {
    return v(403, 'NOT_A_MEMBER', "You weren't in this pool.");
  }
  if (!HAPPENED.includes(input.pool.status)) {
    return v(
      409,
      'NOT_HAPPENED',
      'You can check in once the meetup has started.',
    );
  }
  if (input.now.getTime() - input.pool.meetupAt.getTime() > CHECKIN_WINDOW_MS) {
    return v(409, 'CHECKIN_CLOSED', 'Check-ins close a week after the meetup.');
  }
  if (input.rater.noShow) {
    return v(
      409,
      'MARKED_NO_SHOW',
      "You were marked as not coming, so you can't rate this one.",
    );
  }
  return null;
}

export function reportViolation(input: {
  raterId: string;
  subjectId: string;
  subjectInPool: boolean;
  came: boolean;
  stars: number | undefined;
}): Violation | null {
  if (input.raterId === input.subjectId)
    return v(400, 'CANT_RATE_SELF', "You can't rate yourself.");
  if (!input.subjectInPool)
    return v(400, 'NOT_A_MEMBER', "That person wasn't in this pool.");
  if (!input.came && input.stars !== undefined) {
    return v(
      400,
      'NO_STARS_FOR_NO_SHOW',
      "People who didn't come can't be rated.",
    );
  }
  if (
    input.stars !== undefined &&
    (!Number.isInteger(input.stars) || input.stars < 1 || input.stars > 5)
  ) {
    return v(400, 'BAD_STARS', 'Stars go from 1 to 5.');
  }
  return null;
}

export type Attendance = 'SHOWED' | 'NO_SHOW' | 'UNKNOWN';

/**
 * Did this person show up? Hard facts win over opinions:
 * leaving inside the 2-hour cutoff or being marked absent at the till is a
 * no-show; tapping "I'm here" at the till is a show. Otherwise the crew's
 * check-ins decide by majority, and a tie (or silence) doesn't count either way.
 */
export function attendance(input: {
  leftLate: boolean;
  noShow: boolean;
  arrived: boolean;
  reports: { came: boolean }[];
}): Attendance {
  if (input.leftLate || input.noShow) return 'NO_SHOW';
  if (input.arrived) return 'SHOWED';
  const yes = input.reports.filter((r) => r.came).length;
  const no = input.reports.length - yes;
  if (yes > no) return 'SHOWED';
  if (no > yes) return 'NO_SHOW';
  return 'UNKNOWN';
}

export interface Reliability {
  showed: number;
  /** Meetups where we know either way. */
  total: number;
}

export function reliability(outcomes: Attendance[]): Reliability {
  const known = outcomes.filter((o) => o !== 'UNKNOWN');
  return {
    showed: known.filter((o) => o === 'SHOWED').length,
    total: known.length,
  };
}

export interface Rating {
  /** One decimal place, or null while there are fewer than MIN_RATINGS_TO_SHOW. */
  average: number | null;
  count: number;
}

export function rating(sum: number, count: number): Rating {
  return {
    average:
      count >= MIN_RATINGS_TO_SHOW ? Math.round((sum / count) * 10) / 10 : null,
    count,
  };
}

/** "crew ★ 4.8" on a card: the average of the members' visible averages. */
export function crewAverage(ratings: Rating[]): number | null {
  const shown = ratings
    .map((r) => r.average)
    .filter((a): a is number => a !== null);
  if (shown.length === 0) return null;
  return (
    Math.round((shown.reduce((s, a) => s + a, 0) / shown.length) * 10) / 10
  );
}
