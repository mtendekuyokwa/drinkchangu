import { banViolation, resolveReportViolation } from './admin.rules.js';

describe('admin rules', () => {
  const base = {
    adminId: 'a',
    targetId: 'b',
    targetIsAdmin: false,
    alreadyBanned: false,
  };
  it('bans ordinary accounts once', () => {
    expect(banViolation(base)).toBeNull();
    expect(banViolation({ ...base, alreadyBanned: true })?.code).toBe(
      'ALREADY_BANNED',
    );
  });

  it('never bans yourself or another admin', () => {
    expect(banViolation({ ...base, targetId: 'a' })?.code).toBe(
      'CANT_BAN_SELF',
    );
    expect(banViolation({ ...base, targetIsAdmin: true })?.code).toBe(
      'CANT_BAN_ADMIN',
    );
  });

  it('resolves a report only once', () => {
    expect(resolveReportViolation('OPEN')).toBeNull();
    expect(resolveReportViolation('DISMISSED')?.code).toBe('ALREADY_RESOLVED');
  });
});
