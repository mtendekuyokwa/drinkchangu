import { Injectable, Logger } from '@nestjs/common';
import { FieldValue } from 'firebase-admin/firestore';
import { FirebaseService } from '../firebase/firebase.service.js';

/**
 * Chat messages live in Firestore (real-time listeners), but who's in a pool
 * lives in our database. After every membership change we copy the member list
 * onto the pool's chat document so Firestore security rules can check it:
 *
 *   match /poolChats/{poolId}/messages/{id} {
 *     allow read, create: if request.auth.uid in
 *       get(/databases/$(database)/documents/poolChats/$(poolId)).data.memberUids
 *       && !get(...).data.closed;
 *   }
 */
export abstract class PoolChatSync {
  abstract syncMembers(
    poolId: string,
    memberFirebaseUids: string[],
    closed: boolean,
  ): Promise<void>;
}

@Injectable()
export class FirestorePoolChatSync extends PoolChatSync {
  private readonly logger = new Logger(FirestorePoolChatSync.name);

  constructor(private readonly firebase: FirebaseService) {
    super();
  }

  async syncMembers(
    poolId: string,
    memberFirebaseUids: string[],
    closed: boolean,
  ): Promise<void> {
    try {
      await this.firebase.firestore().collection('poolChats').doc(poolId).set(
        {
          memberUids: memberFirebaseUids,
          closed,
          updatedAt: FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
    } catch (error) {
      // The database is the source of truth; a failed sync must not undo a join.
      // The next membership change (or a retry job) writes the full list again.
      this.logger.error(`Chat sync failed for pool ${poolId}`, error as Error);
    }
  }
}
