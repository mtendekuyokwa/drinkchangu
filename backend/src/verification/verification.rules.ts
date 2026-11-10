/**
 * Verification rules (docs/SPEC.md §6), as pure functions.
 */
import type {
  RejectReason,
  VerificationRequestStatus,
  VerificationStatus,
} from '../generated/prisma/enums.js';
import type { Violation } from '../pools/pool.rules.js';

/** Signed upload links stop working after this. */
export const UPLOAD_LINK_TTL_MS = 15 * 60 * 1000;
/** Admin photo links stop working after this. */
export const REVIEW_LINK_TTL_MS = 5 * 60 * 1000;
/** A "live" selfie must have been taken within this long before submitting. */
export const SELFIE_MAX_AGE_MS = 10 * 60 * 1000;
/** Allowed clock difference between the phone and the server. */
export const CLOCK_SKEW_MS = 2 * 60 * 1000;
export const MAX_ATTEMPTS_PER_WEEK = 3;
/** Uploads that were never submitted get their photos deleted after this. */
export const ABANDONED_AFTER_MS = 24 * 60 * 60 * 1000;

const v = (
  status: Violation['status'],
  code: string,
  message: string,
): Violation => ({
  status,
  code,
  message,
});

export function startViolation(input: {
  userStatus: VerificationStatus;
  hasPending: boolean;
  attemptsThisWeek: number;
}): Violation | null {
  if (input.userStatus === 'VERIFIED')
    return v(409, 'ALREADY_VERIFIED', "You're already verified.");
  if (input.hasPending)
    return v(409, 'ALREADY_PENDING', "We're already checking your photos.");
  if (input.attemptsThisWeek >= MAX_ATTEMPTS_PER_WEEK) {
    return v(
      409,
      'TOO_MANY_ATTEMPTS',
      'Too many tries this week. Try again in a few days.',
    );
  }
  return null;
}

export function submitViolation(input: {
  status: VerificationRequestStatus;
  requestCreatedAt: Date;
  idUploaded: boolean;
  selfieUploaded: boolean;
  selfieTakenAt: Date;
  now: Date;
}): Violation | null {
  if (input.status !== 'AWAITING_UPLOAD') {
    return v(409, 'ALREADY_SUBMITTED', 'These photos were already sent.');
  }
  if (!input.idUploaded)
    return v(409, 'MISSING_ID', 'Upload a photo of your ID first.');
  if (!input.selfieUploaded)
    return v(409, 'MISSING_SELFIE', 'Take your selfie first.');
  const taken = input.selfieTakenAt.getTime();
  const tooOld = input.now.getTime() - taken > SELFIE_MAX_AGE_MS;
  const beforeRequest =
    taken < input.requestCreatedAt.getTime() - CLOCK_SKEW_MS;
  const inFuture = taken > input.now.getTime() + CLOCK_SKEW_MS;
  if (tooOld || beforeRequest || inFuture) {
    return v(
      400,
      'SELFIE_NOT_LIVE',
      'Take a new selfie with the camera, then send it straight away.',
    );
  }
  return null;
}

export function reviewViolation(
  status: VerificationRequestStatus,
): Violation | null {
  if (status !== 'PENDING')
    return v(409, 'NOT_PENDING', 'This one has already been decided.');
  return null;
}

/** Someone shown to be under 18 is suspended, not just left unverified. */
export const bansAccount = (reason: RejectReason) => reason === 'UNDER_AGE';
