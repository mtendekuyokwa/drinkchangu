import './network.js';
import 'reflect-metadata';
import { NestFactory } from '@nestjs/core';
import type { INestApplication } from '@nestjs/common';
import type { NestExpressApplication } from '@nestjs/platform-express';
import helmet from 'helmet';
import { AppModule } from './app.module.js';
import { ApiExceptionFilter, EnvelopeInterceptor } from './common/envelope.js';

export const API_PREFIX = 'v1';

/** Shared app setup, used by the local server, the Vercel handler and the e2e tests. */
export function configureApp(app: INestApplication): INestApplication {
  // Behind Vercel's proxy: trust X-Forwarded-For so rate limits see real IPs.
  (app as NestExpressApplication).set('trust proxy', 1);
  app.use(helmet());
  app.setGlobalPrefix(API_PREFIX, { exclude: ['health'] });
  app.enableCors();
  // The iMoSyS envelope: { status, data, msg } (+ code on errors).
  app.useGlobalInterceptors(new EnvelopeInterceptor());
  app.useGlobalFilters(new ApiExceptionFilter());
  return app;
}

export async function createApp(): Promise<INestApplication> {
  const app = await NestFactory.create(AppModule);
  return configureApp(app);
}
