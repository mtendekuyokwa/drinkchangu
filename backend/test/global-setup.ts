import { execSync } from 'node:child_process';
import { rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

/**
 * Each e2e run gets its own brand-new SQLite file in the OS temp folder, so a
 * plain `prisma db push` is enough (nothing to reset) and dev data is never touched.
 */
export default function setup() {
  const file = join(
    tmpdir(),
    `drinkchangu-e2e-${process.pid}-${Date.now()}.db`,
  );
  const url = `file:${file}`;
  execSync(`npx prisma db push --url "${url}"`, {
    stdio: 'inherit',
    env: { ...process.env, DATABASE_URL: url },
  });
  // Test workers start after this and inherit the variable.
  process.env['DATABASE_URL'] = url;

  return () => rmSync(file, { force: true });
}
