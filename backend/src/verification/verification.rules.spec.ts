import {
  bansAccount,
  reviewViolation,
  SELFIE_MAX_AGE_MS,
  startViolation,
  submitViolation,
} from './verification.rules.js';

const now = new Date('2026-11-10T12:00:00Z');
const minutesAgo = (m: number) => new Date(now.getTime() - m * 60_000);

describe('startViolation', () => {
  it('lets unverified and rejected people start', () => {
    expect(
      startViolation({
        userStatus: 'UNVERIFIED',
        hasPending: false,
        attemptsThisWeek: 0,
      }),
    ).toBeNull();
    expect(
      startViolation({
        userStatus: 'REJECTED',
        hasPending: false,
        attemptsThisWeek: 2,
      }),
    ).toBeNull();
  });

  it('refuses the verified, anyone already waiting, and too many tries', () => {
    expect(
      startViolation({
        userStatus: 'VERIFIED',
        hasPending: false,
        attemptsThisWeek: 0,
      })?.code,
    ).toBe('ALREADY_VERIFIED');
    expect(
      startViolation({
        userStatus: 'PENDING',
        hasPending: true,
        attemptsThisWeek: 1,
      })?.code,
    ).toBe('ALREADY_PENDING');
    expect(
      startViolation({
        userStatus: 'REJECTED',
        hasPending: false,
        attemptsThisWeek: 3,
      })?.code,
    ).toBe('TOO_MANY_ATTEMPTS');
  });
});

describe('submitViolation', () => {
  const base = {
    status: 'AWAITING_UPLOAD' as const,
    requestCreatedAt: minutesAgo(5),
    idUploaded: true,
    selfieUploaded: true,
    selfieTakenAt: minutesAgo(1),
    now,
  };

  it('accepts both photos with a fresh selfie', () => {
    expect(submitViolation(base)).toBeNull();
  });

  it('needs both photos', () => {
    expect(submitViolation({ ...base, idUploaded: false })?.code).toBe(
      'MISSING_ID',
    );
    expect(submitViolation({ ...base, selfieUploaded: false })?.code).toBe(
      'MISSING_SELFIE',
    );
  });

  it('only takes a selfie taken just now, after the request started', () => {
    expect(
      submitViolation({
        ...base,
        selfieTakenAt: new Date(now.getTime() - SELFIE_MAX_AGE_MS - 1),
      })?.code,
    ).toBe('SELFIE_NOT_LIVE');
    expect(
      submitViolation({
        ...base,
        requestCreatedAt: minutesAgo(2),
        selfieTakenAt: minutesAgo(9),
      })?.code,
    ).toBe('SELFIE_NOT_LIVE');
    expect(
      submitViolation({
        ...base,
        selfieTakenAt: new Date(now.getTime() + 5 * 60_000),
      })?.code,
    ).toBe('SELFIE_NOT_LIVE');
  });

  it('only submits once', () => {
    expect(submitViolation({ ...base, status: 'PENDING' })?.code).toBe(
      'ALREADY_SUBMITTED',
    );
  });
});

describe('review', () => {
  it('only decides pending requests', () => {
    expect(reviewViolation('PENDING')).toBeNull();
    expect(reviewViolation('APPROVED')?.code).toBe('NOT_PENDING');
  });

  it('suspends the account only for under-18s', () => {
    expect(bansAccount('UNDER_AGE')).toBe(true);
    expect(bansAccount('FACE_MISMATCH')).toBe(false);
  });
});
