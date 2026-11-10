import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { APP_GUARD } from '@nestjs/core';
import { ThrottlerModule } from '@nestjs/throttler';
import { ConfigService } from '@nestjs/config';
import type { Env } from './config/env.js';
import { PerUserThrottlerGuard } from './common/throttle.js';
import { validateEnv } from './config/env.js';
import { PrismaModule } from './prisma/prisma.module.js';
import { FirebaseModule } from './firebase/firebase.module.js';
import { FirebaseAuthGuard } from './auth/auth.guard.js';
import { HealthController } from './health/health.controller.js';
import { UsersModule } from './users/users.module.js';
import { VenuesModule } from './venues/venues.module.js';
import { PoolsModule } from './pools/pools.module.js';
import { PartiesModule } from './parties/parties.module.js';
import { TillModule } from './till/till.module.js';
import { CronModule } from './cron/cron.module.js';
import { ReputationModule } from './reputation/reputation.module.js';
import { CrewsModule } from './crews/crews.module.js';
import { VerificationModule } from './verification/verification.module.js';
import { NotificationsModule } from './notifications/notifications.module.js';
import { SafetyModule } from './safety/safety.module.js';
import { AdminModule } from './admin/admin.module.js';
import { AccountModule } from './account/account.module.js';

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      cache: true,
      validate: validateEnv,
    }),
    ThrottlerModule.forRootAsync({
      inject: [ConfigService],
      useFactory: (config: ConfigService<Env, true>) => ({
        throttlers: [
          {
            name: 'default',
            ttl: 60_000,
            limit: config.get('RATE_LIMIT_PER_MINUTE', { infer: true }),
          },
        ],
      }),
    }),
    PrismaModule,
    FirebaseModule,
    UsersModule,
    VenuesModule,
    PoolsModule,
    PartiesModule,
    TillModule,
    CronModule,
    ReputationModule,
    CrewsModule,
    VerificationModule,
    NotificationsModule,
    SafetyModule,
    AdminModule,
    AccountModule,
  ],
  controllers: [HealthController],
  // Order matters: sign-in first, so the rate limiter can count per person.
  providers: [
    { provide: APP_GUARD, useClass: FirebaseAuthGuard },
    { provide: APP_GUARD, useClass: PerUserThrottlerGuard },
  ],
})
export class AppModule {}
