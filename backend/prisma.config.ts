import 'dotenv/config';
import { defineConfig } from 'prisma/config';

export default defineConfig({
  schema: 'prisma/schema.prisma',
  migrations: {
    path: 'prisma/migrations',
  },
  datasource: {
    // The Prisma CLI (migrate dev, studio) only works on local SQLite files, so it
    // can use its own URL while the app talks to a remote libSQL server.
    url: process.env['PRISMA_CLI_DATABASE_URL'] ?? process.env['DATABASE_URL'],
  },
});
