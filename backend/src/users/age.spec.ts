import { ageOn, isAdult } from './age.js';

const d = (iso: string) => new Date(`${iso}T00:00:00Z`);

describe('ageOn', () => {
  it('matches the onboarding mockup: born 14 Mar 1998 is 28 on 10 Nov 2026', () => {
    expect(ageOn(d('1998-03-14'), d('2026-11-10'))).toBe(28);
  });

  it('does not count the birthday until the day itself', () => {
    expect(ageOn(d('2008-11-11'), d('2026-11-10'))).toBe(17);
    expect(ageOn(d('2008-11-10'), d('2026-11-10'))).toBe(18);
  });
});

describe('isAdult', () => {
  it('lets in people who turn 18 today', () => {
    expect(isAdult(d('2008-11-10'), d('2026-11-10'))).toBe(true);
  });

  it('blocks people one day short of 18', () => {
    expect(isAdult(d('2008-11-11'), d('2026-11-10'))).toBe(false);
  });
});
