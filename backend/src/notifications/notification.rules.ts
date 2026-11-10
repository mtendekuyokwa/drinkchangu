/**
 * When and how often to notify (docs/SPEC.md §9), as pure functions.
 */
import { HOUR, LEAVE_CUTOFF_MS } from '../pools/pool.rules.js';

/** "Someone wants gin near you": at most this many a day per person. */
export const DAILY_ALERT_LIMIT = 3;
/** The crew's invites go out first; nearby verified fans hear after this. */
export const CREW_HEAD_START_MS = 2 * 60 * 1000;
/** Unverified fans hear after this (the verification perk). */
export const UNVERIFIED_DELAY_MS = 10 * 60 * 1000;
/** One chat push per person per pool in this window. */
export const CHAT_THROTTLE_MS = 2 * 60 * 1000;
export const REMINDER_BEFORE_MS = HOUR;
/** "Last chance to back out for free" goes out in the 15 minutes before the cutoff. */
export const CUTOFF_NOTICE_WINDOW_MS = 15 * 60 * 1000;
export const DAY_MS = 24 * HOUR;

export type AlertAudience = 'VERIFIED' | 'EVERYONE';

/** Which drink-alert wave is due for a pool, if any. */
export function alertWaveDue(
  stage: number,
  createdAt: Date,
  now: Date,
): AlertAudience | null {
  const age = now.getTime() - createdAt.getTime();
  if (stage === 0 && age >= CREW_HEAD_START_MS) return 'VERIFIED';
  if (stage === 1 && age >= UNVERIFIED_DELAY_MS) return 'EVERYONE';
  return null;
}

export const underDailyLimit = (alertsInLastDay: number) =>
  alertsInLastDay < DAILY_ALERT_LIMIT;

export function reminderDue(
  meetupAt: Date,
  sentAt: Date | null,
  now: Date,
): boolean {
  return (
    sentAt === null &&
    meetupAt.getTime() - now.getTime() <= REMINDER_BEFORE_MS &&
    meetupAt > now
  );
}

/**
 * SEND inside the 15 minutes before the free-leave cutoff. Once the cutoff has
 * passed it's too late to be useful, so SKIP (and mark it handled).
 */
export function cutoffNotice(
  meetupAt: Date,
  sentAt: Date | null,
  now: Date,
): 'SEND' | 'SKIP' | 'WAIT' {
  if (sentAt !== null) return 'WAIT';
  const untilCutoff = meetupAt.getTime() - LEAVE_CUTOFF_MS - now.getTime();
  if (untilCutoff > CUTOFF_NOTICE_WINDOW_MS) return 'WAIT';
  return untilCutoff > 0 ? 'SEND' : 'SKIP';
}

const MALAWI = 'Africa/Blantyre';
const dayKey = (d: Date) => d.toLocaleDateString('en-CA', { timeZone: MALAWI });

/** "tonight 7:00 PM", "tomorrow 8:00 PM", "Sat 8:00 PM" in Malawi time. */
export function formatWhen(when: Date, now: Date): string {
  const time = when.toLocaleTimeString('en-US', {
    timeZone: MALAWI,
    hour: 'numeric',
    minute: '2-digit',
  });
  const tomorrow = new Date(now.getTime() + DAY_MS);
  if (dayKey(when) === dayKey(now)) {
    const hour = Number(
      when.toLocaleTimeString('en-GB', {
        timeZone: MALAWI,
        hour: '2-digit',
        hour12: false,
      }),
    );
    return `${hour >= 17 ? 'tonight' : 'today'} ${time}`;
  }
  if (dayKey(when) === dayKey(tomorrow)) return `tomorrow ${time}`;
  const weekday = when.toLocaleDateString('en-US', {
    timeZone: MALAWI,
    weekday: 'short',
  });
  return `${weekday} ${time}`;
}

export const drinkWord = (category: string) =>
  ({
    GIN: 'gin',
    WHISKY: 'whisky',
    BEER: 'beer',
    WINE: 'wine',
    VODKA: 'vodka',
    BRANDY: 'brandy',
  })[category] ?? 'a drink';
