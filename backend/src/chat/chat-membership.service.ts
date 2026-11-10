import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import type { PoolStatus } from '../generated/prisma/enums.js';
import { PoolChatSync } from './pool-chat-sync.js';

const CLOSED: PoolStatus[] = ['STOPPED', 'ENDED'];
const firebaseUid = {
  select: { user: { select: { firebaseUid: true } } },
} as const;

/**
 * Works out who belongs in a chat and pushes that list to Firestore.
 * A pool's chat lives at poolChats/{poolId}. When the pool becomes a party,
 * the same chat carries on for the whole party (every round), keyed by the
 * pool the party started from.
 */
@Injectable()
export class ChatMembership {
  constructor(
    private readonly prisma: PrismaService,
    private readonly sync: PoolChatSync,
  ) {}

  async syncPool(poolId: string): Promise<void> {
    const pool = await this.prisma.pool.findUnique({
      where: { id: poolId },
      select: {
        id: true,
        status: true,
        partyId: true,
        members: { where: { status: 'ACTIVE' }, ...firebaseUid },
      },
    });
    if (!pool) return;
    if (pool.partyId) return this.syncParty(pool.partyId);
    await this.sync.syncMembers(
      pool.id,
      pool.members.map((m) => m.user.firebaseUid),
      CLOSED.includes(pool.status),
    );
  }

  async syncParty(partyId: string): Promise<void> {
    const party = await this.prisma.party.findUnique({
      where: { id: partyId },
      select: {
        originPoolId: true,
        endedAt: true,
        members: { where: { status: 'ACTIVE' }, ...firebaseUid },
      },
    });
    if (!party) return;
    await this.sync.syncMembers(
      party.originPoolId,
      party.members.map((m) => m.user.firebaseUid),
      party.endedAt !== null,
    );
  }
}
