/**
 * Applies prisma/migrations/* to a remote libSQL database (the ngrok dev server
 * or Turso), in order, once each. `prisma migrate deploy` only works on local
 * SQLite files, so this does the same job over the network.
 *
 *   npm run db:deploy:remote          # uses DATABASE_URL + DATABASE_AUTH_TOKEN
 *   npm run db:deploy:remote -- --dry-run
 *
 * Applied migrations are recorded in the `_drinkchangu_migrations` table.
 */
import 'dotenv/config';
import '../src/network.js';
import { createClient } from '@libsql/client';
import { createHash } from 'node:crypto';
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

const url = process.env['DATABASE_URL'];
if (!url || url.startsWith('file:')) {
  throw new Error(
    'DATABASE_URL is a local file. Use `npm run db:deploy` for local databases.',
  );
}
const dryRun = process.argv.includes('--dry-run');
const client = createClient({
  url,
  authToken: process.env['DATABASE_AUTH_TOKEN'],
});
const dir = 'prisma/migrations';

async function main() {
  await client.execute(`CREATE TABLE IF NOT EXISTS _drinkchangu_migrations (
    name TEXT PRIMARY KEY,
    checksum TEXT NOT NULL,
    applied_at TEXT NOT NULL
  )`);
  const applied = new Map(
    (
      await client.execute('SELECT name, checksum FROM _drinkchangu_migrations')
    ).rows.map((r) => [r['name'] as string, r['checksum'] as string]), // both TEXT columns
  );

  const folders = readdirSync(dir, { withFileTypes: true })
    .filter((entry) => entry.isDirectory())
    .map((entry) => entry.name)
    .sort();

  let count = 0;
  for (const name of folders) {
    const sql = readFileSync(join(dir, name, 'migration.sql'), 'utf8');
    const checksum = createHash('sha256').update(sql).digest('hex');
    const previous = applied.get(name);
    if (previous) {
      if (previous !== checksum) {
        throw new Error(
          `${name} changed after it was applied. Write a new migration instead.`,
        );
      }
      continue;
    }
    console.log(`${dryRun ? 'Would apply' : 'Applying'} ${name}`);
    if (dryRun) continue;
    await client.executeMultiple(sql);
    await client.execute({
      sql: 'INSERT INTO _drinkchangu_migrations (name, checksum, applied_at) VALUES (?, ?, ?)',
      args: [name, checksum, new Date().toISOString()],
    });
    count += 1;
  }
  console.log(
    count === 0 && !dryRun ? 'Already up to date.' : `Done (${count} applied).`,
  );
}

main()
  .finally(() => client.close())
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
