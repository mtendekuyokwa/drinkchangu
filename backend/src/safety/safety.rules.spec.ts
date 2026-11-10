import {
  blockViolation,
  hiddenFrom,
  MAX_REPORTS_PER_DAY,
  reportViolation,
} from './safety.rules.js';

describe('safety rules', () => {
  it("doesn't let you block or report yourself", () => {
    expect(blockViolation('a', 'a')?.code).toBe('CANT_BLOCK_SELF');
    expect(blockViolation('a', 'b')).toBeNull();
    expect(
      reportViolation({
        reporterId: 'a',
        subjectId: 'a',
        reportsToday: 0,
        sharedPool: null,
      })?.code,
    ).toBe('CANT_REPORT_SELF');
  });

  it('limits reports per day and checks the pool was shared', () => {
    const base = {
      reporterId: 'a',
      subjectId: 'b',
      reportsToday: 0,
      sharedPool: null,
    };
    expect(reportViolation(base)).toBeNull();
    expect(
      reportViolation({ ...base, reportsToday: MAX_REPORTS_PER_DAY })?.code,
    ).toBe('TOO_MANY_REPORTS');
    expect(reportViolation({ ...base, sharedPool: false })?.code).toBe(
      'NOT_IN_POOL',
    );
    expect(reportViolation({ ...base, sharedPool: true })).toBeNull();
  });

  it('hides people in both directions', () => {
    const blocks = [
      { blockerId: 'me', blockedId: 'x' },
      { blockerId: 'y', blockedId: 'me' },
    ];
    expect([...hiddenFrom('me', blocks)].sort()).toEqual(['x', 'y']);
  });
});
