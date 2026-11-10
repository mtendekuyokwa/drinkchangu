/** Admin rules, as pure functions. */
import type { ReportStatus } from '../generated/prisma/enums.js';
import type { Violation } from '../pools/pool.rules.js';

const v = (
  status: Violation['status'],
  code: string,
  message: string,
): Violation => ({
  status,
  code,
  message,
});

export function banViolation(input: {
  adminId: string;
  targetId: string;
  targetIsAdmin: boolean;
  alreadyBanned: boolean;
}): Violation | null {
  if (input.adminId === input.targetId)
    return v(400, 'CANT_BAN_SELF', "You can't ban yourself.");
  if (input.targetIsAdmin)
    return v(400, 'CANT_BAN_ADMIN', 'Remove them from the admins first.');
  if (input.alreadyBanned)
    return v(409, 'ALREADY_BANNED', 'This account is already suspended.');
  return null;
}

export function resolveReportViolation(status: ReportStatus): Violation | null {
  return status === 'OPEN'
    ? null
    : v(409, 'ALREADY_RESOLVED', 'This report was already dealt with.');
}
