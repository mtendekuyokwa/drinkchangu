import { timingSafeEqual } from 'node:crypto';
import {
  Controller,
  Get,
  Headers,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Public } from '../auth/public.decorator.js';
import type { Env } from '../config/env.js';
import { PartiesService } from '../parties/parties.service.js';
import { VerificationService } from '../verification/verification.service.js';
import { NotificationJobs } from '../notifications/notification-jobs.service.js';

/**
 * Called by Vercel Cron (see vercel.json). Vercel sends
 * `Authorization: Bearer $CRON_SECRET`, so no Firebase token is involved.
 */
@Controller('cron')
export class CronController {
  constructor(
    private readonly config: ConfigService<Env, true>,
    private readonly parties: PartiesService,
    private readonly verification: VerificationService,
    private readonly notificationJobs: NotificationJobs,
  ) {}

  @Public()
  @Get('tick')
  async tick(@Headers('authorization') authorization: string | undefined) {
    this.authorize(authorization);
    const now = new Date();
    const started = await this.parties.goLiveDue(now);
    const stale = await this.parties.endStale(now);
    const photos = await this.verification.cleanUpAbandoned(now);
    const notified = await this.notificationJobs.run(now);
    return { ...started, ...stale, ...photos, ...notified };
  }

  private authorize(authorization: string | undefined) {
    const secret = this.config.get('CRON_SECRET', { infer: true });
    if (!secret) {
      throw new ServiceUnavailableException({
        code: 'CRON_DISABLED',
        message: 'CRON_SECRET is not set.',
      });
    }
    const expected = Buffer.from(`Bearer ${secret}`);
    const given = Buffer.from(authorization ?? '');
    if (given.length !== expected.length || !timingSafeEqual(given, expected)) {
      throw new UnauthorizedException({
        code: 'CRON_FORBIDDEN',
        message: 'Bad cron secret.',
      });
    }
  }
}
