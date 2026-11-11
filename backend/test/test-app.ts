import { Test } from '@nestjs/testing';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { AppModule } from '../src/app.module.js';
import { configureApp } from '../src/app.factory.js';
import {
  FirebaseService,
  type FirebaseIdentity,
} from '../src/firebase/firebase.service.js';
import { PoolChatSync } from '../src/chat/pool-chat-sync.js';
import { PrismaService } from '../src/prisma/prisma.service.js';
import {
  ThrottlerStorage,
  type ThrottlerStorageService,
} from '@nestjs/throttler';
import { VerificationStorage } from '../src/storage/verification-storage.js';
import { ProfilePhotos } from '../src/storage/profile-photos.js';
import {
  PushSender,
  type PushMessage,
} from '../src/notifications/push-sender.js';

/** In tests the bearer token *is* the Firebase uid, e.g. "Bearer chikondi". */
export class FakeFirebase {
  readonly deletedUids: string[] = [];
  async deleteAuthUser(uid: string) {
    this.deletedUids.push(uid);
  }
  async verifyIdToken(token: string): Promise<FirebaseIdentity> {
    if (token === 'expired') throw new Error('expired');
    return {
      uid: token,
      name: `${token[0]!.toUpperCase()}${token.slice(1)} Banda`,
    };
  }
}

/** Records what would have been written to Firestore. */
export class FakeChatSync extends PoolChatSync {
  readonly chats = new Map<string, { members: string[]; closed: boolean }>();
  async syncMembers(poolId: string, members: string[], closed: boolean) {
    this.chats.set(poolId, { members: [...members].sort(), closed });
  }
}

/** Pretend Storage bucket: "uploading" a path just remembers it. */
export class FakeStorage extends VerificationStorage {
  readonly files = new Set<string>();
  async uploadTarget(path: string, contentType: string) {
    return {
      url: `https://storage.test/upload/${path}`,
      method: 'PUT' as const,
      headers: { 'Content-Type': contentType },
      fields: {},
    };
  }
  async readUrl(path: string) {
    return `https://storage.test/read/${path}`;
  }
  async exists(path: string) {
    return this.files.has(path);
  }
  async remove(path: string) {
    this.files.delete(path);
  }
  /** What the phone does with an upload link. */
  put(url: string) {
    this.files.add(url.replace('https://storage.test/upload/', ''));
  }
}

/** Pretend Cloudinary for profile photos. */
export class FakeProfilePhotos extends ProfilePhotos {
  readonly removed: string[] = [];
  async uploadTarget(userId: string) {
    return {
      url: 'https://photos.test/upload',
      method: 'POST' as const,
      headers: {},
      fields: { public_id: `profilePhotos/${userId}/test`, signature: 'sig' },
      fileField: 'file',
    };
  }
  async removeAll(userId: string) {
    this.removed.push(userId);
  }
}

/** Records pushes; tokens starting with "dead-" are reported as uninstalled. */
export class FakePush extends PushSender {
  readonly sent: { tokens: string[]; message: PushMessage }[] = [];
  async send(tokens: string[], message: PushMessage) {
    this.sent.push({ tokens, message });
    return { deadTokens: tokens.filter((t) => t.startsWith('dead-')) };
  }
}

export interface TestContext {
  app: INestApplication;
  prisma: PrismaService;
  chat: FakeChatSync;
  storage: FakeStorage;
  photos: FakeProfilePhotos;
  push: FakePush;
  firebase: FakeFirebase;
  /** Forget rate-limit counts (they otherwise carry over between tests in a file). */
  resetLimits: () => void;
  api: (uid?: string) => {
    get: (path: string) => request.Test;
    post: (path: string, body?: object) => request.Test;
    put: (path: string, body?: object) => request.Test;
    patch: (path: string, body?: object) => request.Test;
    delete: (path: string) => request.Test;
  };
}

export async function createTestApp(): Promise<TestContext> {
  const chat = new FakeChatSync();
  const storage = new FakeStorage();
  const photos = new FakeProfilePhotos();
  const push = new FakePush();
  const firebase = new FakeFirebase();
  const moduleRef = await Test.createTestingModule({ imports: [AppModule] })
    .overrideProvider(FirebaseService)
    .useValue(firebase)
    .overrideProvider(PoolChatSync)
    .useValue(chat)
    .overrideProvider(VerificationStorage)
    .useValue(storage)
    .overrideProvider(ProfilePhotos)
    .useValue(photos)
    .overrideProvider(PushSender)
    .useValue(push)
    .compile();
  const app = configureApp(moduleRef.createNestApplication());
  await app.init();
  const server = app.getHttpServer();

  const api = (uid?: string) => {
    const auth = (req: request.Test) =>
      unwrapEnvelope(uid ? req.set('Authorization', `Bearer ${uid}`) : req);
    return {
      get: (path: string) => auth(request(server).get(path)),
      post: (path: string, body: object = {}) =>
        auth(request(server).post(path)).send(body),
      put: (path: string, body: object = {}) =>
        auth(request(server).put(path)).send(body),
      patch: (path: string, body: object = {}) =>
        auth(request(server).patch(path)).send(body),
      delete: (path: string) => auth(request(server).delete(path)),
    };
  };
  const limits = app.get<ThrottlerStorageService>(ThrottlerStorage);
  return {
    app,
    prisma: app.get(PrismaService),
    chat,
    storage,
    photos,
    push,
    firebase,
    api,
    resetLimits: () => {
      // The throttler keeps a sliding window of hits in a private map next to
      // `storage`; both must go, or counts come straight back. Test-only.
      limits.storage.clear();
      const hits = (
        limits as unknown as { hitExpirations?: Map<string, unknown> }
      ).hitExpirations;
      if (!(hits instanceof Map))
        throw new Error('Throttler internals changed: update resetLimits');
      hits.clear();
    },
  };
}

/**
 * The API answers in the iMoSyS envelope ({ status, data, msg, code }). Tests
 * read the payload directly: success bodies become `data`, failures become
 * `{ code, message, issues }`. hardening.e2e-spec.ts checks the raw envelope.
 */
function unwrapEnvelope(req: request.Test): request.Test {
  req.on('response', (res: { body: unknown }) => {
    const body = res.body as Record<string, unknown> | null;
    if (!body || typeof body !== 'object' || !('status' in body) || !('msg' in body)) return;
    res.body =
      body['status'] === 1
        ? body['data']
        : { code: body['code'], message: body['msg'], issues: body['issues'] };
  });
  return req;
}

/** Wipes every table, children first. */
export async function resetDatabase(prisma: PrismaService) {
  await prisma.report.deleteMany();
  await prisma.notification.deleteMany();
  await prisma.deviceToken.deleteMany();
  await prisma.verificationRequest.deleteMany();
  await prisma.crewMember.deleteMany();
  await prisma.crew.deleteMany();
  await prisma.checkIn.deleteMany();
  await prisma.poolInvite.deleteMany();
  await prisma.poolSkip.deleteMany();
  await prisma.poolMember.deleteMany();
  await prisma.partyMember.deleteMany();
  await prisma.party.deleteMany();
  await prisma.pool.deleteMany();
  await prisma.priceConfirmation.deleteMany();
  await prisma.venuePrice.deleteMany();
  await prisma.venue.deleteMany();
  await prisma.block.deleteMany();
  await prisma.userFavouriteBrand.deleteMany();
  await prisma.userFavouriteCategory.deleteMany();
  await prisma.user.deleteMany();
}

export const AREA_47 = { lat: -13.9449, lng: 33.7967 };

/** Signs someone up and finishes onboarding (an adult gin and beer drinker in Area 47). */
export async function signUp(ctx: TestContext, uid: string) {
  await ctx.api(uid).get('/v1/me').expect(200);
  const res = await ctx
    .api(uid)
    .put('/v1/me/onboarding', {
      dateOfBirth: '1998-03-14',
      acceptedTerms: true,
      favouriteCategories: ['GIN', 'BEER'],
      favouriteBrands: ["Gordon's"],
      budget: 'MID',
      location: AREA_47,
    })
    .expect(200);
  return res.body as { id: string };
}

export const inHours = (h: number) =>
  new Date(Date.now() + h * 60 * 60 * 1000).toISOString();

/** Chipiku-style shop with Gordon's (45,000) and Malawi Gin (14,000), plus a bar to drink at. */
export async function seedVenues(ctx: TestContext, uid: string) {
  const shop = await ctx
    .api(uid)
    .post('/v1/venues', {
      name: 'Chipiku, Area 47',
      type: 'SHOP',
      ...AREA_47,
      prices: [
        {
          drinkName: "Gordon's London Dry Gin",
          category: 'GIN',
          sizeMl: 750,
          priceMwk: 45_000,
        },
        {
          drinkName: 'Malawi Gin',
          category: 'GIN',
          sizeMl: 750,
          priceMwk: 14_000,
        },
      ],
    })
    .expect(201);
  const bar = await ctx
    .api(uid)
    .post('/v1/venues', {
      name: 'Mafuno Lodge',
      type: 'BAR',
      lat: -13.95,
      lng: 33.8,
      prices: [
        {
          drinkName: 'Lager, crate of 12',
          category: 'BEER',
          sizeMl: 4_500,
          priceMwk: 30_000,
        },
      ],
    })
    .expect(201);
  const price = (
    venue: { prices: { id: string; drinkName: string }[] },
    name: string,
  ) => venue.prices.find((p) => p.drinkName === name)!.id;
  return {
    shopId: shop.body.id as string,
    barId: bar.body.id as string,
    gordons: price(shop.body, "Gordon's London Dry Gin"),
    malawiGin: price(shop.body, 'Malawi Gin'),
    lager: price(bar.body, 'Lager, crate of 12'),
  };
}

export async function userId(ctx: TestContext, uid: string) {
  return (
    await ctx.prisma.user.findUniqueOrThrow({ where: { firebaseUid: uid } })
  ).id;
}
