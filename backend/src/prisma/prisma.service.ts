import { Injectable, OnModuleDestroy } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PrismaLibSql } from '@prisma/adapter-libsql';
import { PrismaClient } from '../generated/prisma/client.js';
import type { Env } from '../config/env.js';

/** The client handed to `prisma.$transaction(async (tx) => ...)` callbacks. */
export type Tx = Parameters<Parameters<PrismaService['$transaction']>[0]>[0];

/**
 * One Prisma client per process. The libSQL adapter talks to a local SQLite
 * file in development and to Turso over HTTP in production, with no code changes.
 */
@Injectable()
export class PrismaService extends PrismaClient implements OnModuleDestroy {
  constructor(config: ConfigService<Env, true>) {
    super({
      adapter: new PrismaLibSql({
        url: config.get('DATABASE_URL', { infer: true }),
        authToken: config.get('DATABASE_AUTH_TOKEN', { infer: true }),
      }),
    });
  }

  async onModuleDestroy(): Promise<void> {
    await this.$disconnect();
  }
}
