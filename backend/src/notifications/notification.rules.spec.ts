import { HOUR } from '../pools/pool.rules.js';
import {
  alertWaveDue,
  cutoffNotice,
  drinkWord,
  formatWhen,
  reminderDue,
  underDailyLimit,
} from './notification.rules.js';

// 12:00 in Malawi (UTC+2) on Tuesday 10 Nov 2026.
const now = new Date('2026-11-10T10:00:00Z');
const later = (ms: number) => new Date(now.getTime() + ms);
const MIN = 60_000;

describe('drink alert waves', () => {
  it('gives the crew a head start, then verified fans, then everyone', () => {
    expect(alertWaveDue(0, later(-1 * MIN), now)).toBeNull();
    expect(alertWaveDue(0, later(-2 * MIN), now)).toBe('VERIFIED');
    expect(alertWaveDue(1, later(-5 * MIN), now)).toBeNull();
    expect(alertWaveDue(1, later(-10 * MIN), now)).toBe('EVERYONE');
    expect(alertWaveDue(2, later(-60 * MIN), now)).toBeNull();
  });

  it('allows three a day', () => {
    expect(underDailyLimit(2)).toBe(true);
    expect(underDailyLimit(3)).toBe(false);
  });
});

describe('reminders', () => {
  it('reminds once, within the hour before the meetup', () => {
    expect(reminderDue(later(61 * MIN), null, now)).toBe(false);
    expect(reminderDue(later(59 * MIN), null, now)).toBe(true);
    expect(reminderDue(later(59 * MIN), now, now)).toBe(false);
    expect(reminderDue(later(-1 * MIN), null, now)).toBe(false);
  });

  it('warns about the free-leave cutoff just before it, and skips it once passed', () => {
    expect(cutoffNotice(later(2 * HOUR + 30 * MIN), null, now)).toBe('WAIT');
    expect(cutoffNotice(later(2 * HOUR + 10 * MIN), null, now)).toBe('SEND');
    expect(cutoffNotice(later(HOUR), null, now)).toBe('SKIP');
    expect(cutoffNotice(later(2 * HOUR + 10 * MIN), now, now)).toBe('WAIT');
  });
});

describe('formatWhen', () => {
  it('speaks Malawi time', () => {
    expect(formatWhen(new Date('2026-11-10T17:00:00Z'), now)).toBe(
      'tonight 7:00 PM',
    );
    expect(formatWhen(new Date('2026-11-10T11:30:00Z'), now)).toBe(
      'today 1:30 PM',
    );
    expect(formatWhen(new Date('2026-11-11T18:00:00Z'), now)).toBe(
      'tomorrow 8:00 PM',
    );
    expect(formatWhen(new Date('2026-11-14T18:00:00Z'), now)).toBe(
      'Sat 8:00 PM',
    );
  });

  it('names drinks in plain words', () => {
    expect(drinkWord('GIN')).toBe('gin');
    expect(drinkWord('OTHER')).toBe('a drink');
  });
});
