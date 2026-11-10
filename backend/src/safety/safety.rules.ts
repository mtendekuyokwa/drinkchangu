/** Blocking and reporting rules (docs/SPEC.md §7), as pure functions. */
import type { Violation } from '../pools/pool.rules.js';

export const MAX_REPORTS_PER_DAY = 10;

const v = (
  status: Violation['status'],
  code: string,
  message: string,
): Violation => ({
  status,
  code,
  message,
});

export function blockViolation(
  selfId: string,
  targetId: string,
): Violation | null {
  return selfId === targetId
    ? v(400, 'CANT_BLOCK_SELF', "You can't block yourself.")
    : null;
}

export function reportViolation(input: {
  reporterId: string;
  subjectId: string;
  reportsToday: number;
  sharedPool: boolean | null;
}): Violation | null {
  if (input.reporterId === input.subjectId)
    return v(400, 'CANT_REPORT_SELF', "You can't report yourself.");
  if (input.reportsToday >= MAX_REPORTS_PER_DAY) {
    return v(
      409,
      'TOO_MANY_REPORTS',
      "You've sent a lot of reports today. We're looking at them.",
    );
  }
  if (input.sharedPool === false) {
    return v(400, 'NOT_IN_POOL', "You weren't both in that pool.");
  }
  return null;
}

/** Ids hidden from `userId`: everyone they blocked and everyone who blocked them. */
export function hiddenFrom(
  userId: string,
  blocks: { blockerId: string; blockedId: string }[],
): Set<string> {
  return new Set(
    blocks.map((b) => (b.blockerId === userId ? b.blockedId : b.blockerId)),
  );
}
