import {
  attendance,
  checkInViolation,
  CHECKIN_WINDOW_MS,
  crewAverage,
  rating,
  reliability,
  reportViolation,
} from './reputation.rules.js';

const meetupAt = new Date('2026-11-10T17:00:00Z');
const later = new Date('2026-11-11T09:00:00Z');
const active = { status: 'ACTIVE' as const, noShow: false };

describe('checkInViolation', () => {
  it('opens once the meetup happened, for a week, for people who came', () => {
    expect(
      checkInViolation({
        pool: { status: 'ENDED', meetupAt },
        rater: active,
        now: later,
      }),
    ).toBeNull();
    expect(
      checkInViolation({
        pool: { status: 'LIVE', meetupAt },
        rater: active,
        now: later,
      }),
    ).toBeNull();
  });

  it('refuses outsiders, stopped or future pools, late check-ins and no-shows', () => {
    const code = (x: Parameters<typeof checkInViolation>[0]) =>
      checkInViolation(x)?.code;
    expect(
      code({
        pool: { status: 'ENDED', meetupAt },
        rater: undefined,
        now: later,
      }),
    ).toBe('NOT_A_MEMBER');
    expect(
      code({
        pool: { status: 'ENDED', meetupAt },
        rater: { status: 'LEFT', noShow: false },
        now: later,
      }),
    ).toBe('NOT_A_MEMBER');
    expect(
      code({
        pool: { status: 'STOPPED', meetupAt },
        rater: active,
        now: later,
      }),
    ).toBe('NOT_HAPPENED');
    expect(
      code({ pool: { status: 'FUNDED', meetupAt }, rater: active, now: later }),
    ).toBe('NOT_HAPPENED');
    expect(
      code({
        pool: { status: 'ENDED', meetupAt },
        rater: active,
        now: new Date(meetupAt.getTime() + CHECKIN_WINDOW_MS + 1),
      }),
    ).toBe('CHECKIN_CLOSED');
    expect(
      code({
        pool: { status: 'ENDED', meetupAt },
        rater: { status: 'ACTIVE', noShow: true },
        now: later,
      }),
    ).toBe('MARKED_NO_SHOW');
  });
});

describe('reportViolation', () => {
  const base = {
    raterId: 'a',
    subjectId: 'b',
    subjectInPool: true,
    came: true,
    stars: 5,
  };
  it('accepts a normal rating and a plain no-show', () => {
    expect(reportViolation(base)).toBeNull();
    expect(
      reportViolation({ ...base, came: false, stars: undefined }),
    ).toBeNull();
  });

  it('refuses self-ratings, strangers, rating no-shows and bad stars', () => {
    expect(reportViolation({ ...base, subjectId: 'a' })?.code).toBe(
      'CANT_RATE_SELF',
    );
    expect(reportViolation({ ...base, subjectInPool: false })?.code).toBe(
      'NOT_A_MEMBER',
    );
    expect(reportViolation({ ...base, came: false })?.code).toBe(
      'NO_STARS_FOR_NO_SHOW',
    );
    expect(reportViolation({ ...base, stars: 6 })?.code).toBe('BAD_STARS');
    expect(reportViolation({ ...base, stars: 0 })?.code).toBe('BAD_STARS');
  });
});

describe('attendance', () => {
  const none = { leftLate: false, noShow: false, arrived: false, reports: [] };
  it('trusts the till and late leaves over what people say', () => {
    expect(
      attendance({ ...none, leftLate: true, reports: [{ came: true }] }),
    ).toBe('NO_SHOW');
    expect(
      attendance({ ...none, noShow: true, reports: [{ came: true }] }),
    ).toBe('NO_SHOW');
    expect(
      attendance({ ...none, arrived: true, reports: [{ came: false }] }),
    ).toBe('SHOWED');
  });

  it('otherwise goes with the majority, and a tie counts for nothing', () => {
    expect(
      attendance({
        ...none,
        reports: [{ came: true }, { came: true }, { came: false }],
      }),
    ).toBe('SHOWED');
    expect(
      attendance({ ...none, reports: [{ came: false }, { came: false }] }),
    ).toBe('NO_SHOW');
    expect(
      attendance({ ...none, reports: [{ came: true }, { came: false }] }),
    ).toBe('UNKNOWN');
    expect(attendance(none)).toBe('UNKNOWN');
  });
});

describe('scores', () => {
  it('counts only meetups we know about: "showed 10 of 11"', () => {
    const outcomes = [
      ...Array(10).fill('SHOWED'),
      'NO_SHOW',
      'UNKNOWN',
    ] as const;
    expect(reliability([...outcomes])).toEqual({ showed: 10, total: 11 });
  });

  it('hides the average until there are 3 ratings', () => {
    expect(rating(10, 2)).toEqual({ average: null, count: 2 });
    expect(rating(49, 10)).toEqual({ average: 4.9, count: 10 });
  });

  it('averages the crew over people who have a visible rating', () => {
    expect(crewAverage([rating(49, 10), rating(47, 10), rating(5, 1)])).toBe(
      4.8,
    );
    expect(crewAverage([rating(5, 1)])).toBeNull();
  });
});
