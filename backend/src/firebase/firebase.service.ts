import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { cert, getApps, initializeApp, type App } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, type Firestore } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { getMessaging, type Messaging } from 'firebase-admin/messaging';
import type { Env } from '../config/env.js';

export interface FirebaseIdentity {
  uid: string;
  name?: string;
  email?: string;
  picture?: string;
}

/**
 * Thin wrapper over firebase-admin so the rest of the app (and the tests) never
 * touch the SDK directly. The app is created lazily on first use, which keeps
 * cold starts on Vercel fast for routes that don't need Firebase.
 */
@Injectable()
export class FirebaseService {
  private app?: App;

  constructor(private readonly config: ConfigService<Env, true>) {}

  async verifyIdToken(token: string): Promise<FirebaseIdentity> {
    const decoded = await getAuth(this.getApp()).verifyIdToken(token);
    return {
      uid: decoded.uid,
      name: decoded['name'] as string | undefined,
      email: decoded.email,
      picture: decoded.picture,
    };
  }

  /** Removes the sign-in itself (used when someone deletes their account). */
  async deleteAuthUser(uid: string): Promise<void> {
    await getAuth(this.getApp()).deleteUser(uid);
  }

  firestore(): Firestore {
    return getFirestore(this.getApp());
  }

  messaging(): Messaging {
    return getMessaging(this.getApp());
  }

  bucket(): ReturnType<ReturnType<typeof getStorage>['bucket']> {
    return getStorage(this.getApp()).bucket(
      this.config.get('FIREBASE_STORAGE_BUCKET', { infer: true }),
    );
  }

  private getApp(): App {
    if (this.app) return this.app;
    const existing = getApps()[0];
    if (existing) {
      this.app = existing;
      return existing;
    }
    const projectId = this.config.get('FIREBASE_PROJECT_ID', { infer: true });
    const clientEmail = this.config.get('FIREBASE_CLIENT_EMAIL', {
      infer: true,
    });
    const privateKey = this.config.get('FIREBASE_PRIVATE_KEY', { infer: true });
    this.app =
      projectId && clientEmail && privateKey
        ? initializeApp({
            credential: cert({ projectId, clientEmail, privateKey }),
          })
        : initializeApp(); // Falls back to Application Default Credentials.
    return this.app;
  }
}
