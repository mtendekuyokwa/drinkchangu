import { Injectable } from '@nestjs/common';
import { ThrottlerGuard } from '@nestjs/throttler';
import type { AuthedRequest } from '../auth/auth.types.js';

/**
 * Counts requests per signed-in person (their Firebase uid), or per IP for
 * public routes. Runs after the Firebase guard, so the uid is known.
 *
 * Limits live in memory, so on Vercel each warm instance counts separately.
 * That's fine as a speed bump; the business rules already cap the things that
 * matter for good (3 verification tries a week, 10 reports a day, 3 drink
 * alerts a day).
 */
@Injectable()
export class PerUserThrottlerGuard extends ThrottlerGuard {
  protected override async getTracker(
    req: Record<string, unknown>,
  ): Promise<string> {
    const uid = (req as unknown as Partial<AuthedRequest>).identity?.uid;
    const ip = typeof req['ip'] === 'string' ? req['ip'] : 'unknown';
    return uid ? `user:${uid}` : `ip:${ip}`;
  }
}

/** Stricter limits for routes that are easy to abuse. Use with @Throttle(...). */
export const strict = {
  /** Starting verification (each one mints signed upload links). */
  verification: { default: { limit: 5, ttl: 60 * 60 * 1000 } },
  reports: { default: { limit: 20, ttl: 60 * 1000 } },
  /** New profile photo uploads (each one mints a signed upload). */
  photos: { default: { limit: 20, ttl: 60 * 60 * 1000 } },
  venues: { default: { limit: 60, ttl: 60 * 60 * 1000 } },
  chatPing: { default: { limit: 30, ttl: 60 * 1000 } },
  publicPreview: { default: { limit: 60, ttl: 60 * 1000 } },
};
