import { z } from 'zod';

const csv = z
  .string()
  .default('')
  .transform((value) =>
    value
      .split(',')
      .map((part) => part.trim())
      .filter(Boolean),
  );

export const envSchema = z.object({
  NODE_ENV: z
    .enum(['development', 'test', 'production'])
    .default('development'),
  PORT: z.coerce.number().int().positive().default(3000),
  DATABASE_URL: z.string().min(1),
  DATABASE_AUTH_TOKEN: z.string().optional(),
  FIREBASE_PROJECT_ID: z.string().optional(),
  FIREBASE_CLIENT_EMAIL: z.string().optional(),
  FIREBASE_PRIVATE_KEY: z
    .string()
    .optional()
    .transform((key) => key?.replace(/\\n/g, '\n')),
  ADMIN_FIREBASE_UIDS: csv,
  CRON_SECRET: z.string().optional(),
  /** Requests per person per minute across the whole API. */
  RATE_LIMIT_PER_MINUTE: z.coerce.number().int().positive().default(120),
  /** Private bucket for verification photos, e.g. drinkchangu.appspot.com */
  FIREBASE_STORAGE_BUCKET: z.string().optional(),
  /**
   * Cloudinary account for photos, from its dashboard:
   * cloudinary://<api_key>:<api_secret>@<cloud_name>. When set, verification
   * and profile photos go to Cloudinary instead of Firebase Storage.
   */
  CLOUDINARY_URL: z
    .string()
    .regex(/^cloudinary:\/\/[^:]+:[^@]+@.+$/, 'cloudinary://key:secret@cloud')
    .optional(),
  /** Base for share links, e.g. https://drinkchangu.app/p/4xk9m2p */
  PUBLIC_WEB_URL: z.url().default('https://drinkchangu.app'),
});

export type Env = z.infer<typeof envSchema>;

/** Used by ConfigModule: fail fast at boot with a readable list of what's wrong. */
export function validateEnv(raw: Record<string, unknown>): Env {
  const result = envSchema.safeParse(raw);
  if (!result.success) {
    const problems = result.error.issues
      .map((issue) => `  ${issue.path.join('.')}: ${issue.message}`)
      .join('\n');
    throw new Error(`Invalid environment:\n${problems}`);
  }
  return result.data;
}
