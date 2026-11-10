import { defineConfig } from 'vitest/config';

export default defineConfig({
  resolve: { tsconfigPaths: true },
  test: {
    globals: true,
    root: './',
    include: ['test/**/*.e2e-spec.ts'],
    globalSetup: ['./test/global-setup.ts'],
    // One SQLite file shared by the suite, so run files one after another.
    fileParallelism: false,
    hookTimeout: 60_000,
    env: { NODE_ENV: 'test', CRON_SECRET: 'test-cron-secret',
      ADMIN_FIREBASE_UIDS: 'admin',
      RATE_LIMIT_PER_MINUTE: '1000',
    },
  },
});
