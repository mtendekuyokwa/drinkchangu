import type { IncomingMessage, ServerResponse } from 'node:http';
import { createApp } from '../src/app.factory.js';

type Handler = (req: IncomingMessage, res: ServerResponse) => void;

// Vercel keeps warm instances around, so build the Nest app once and reuse it.
let handler: Promise<Handler> | undefined;

async function build(): Promise<Handler> {
  const app = await createApp();
  await app.init();
  return app.getHttpAdapter().getInstance() as Handler;
}

export default async function vercelHandler(
  req: IncomingMessage,
  res: ServerResponse,
) {
  handler ??= build();
  (await handler)(req, res);
}
