import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { hiddenFrom } from '../safety/safety.rules.js';

/**
 * Friends are people you've been in a pool with (stopped pools don't count),
 * plus anyone in a crew with you. Only friends can be invited or put in a crew,
 * which keeps invites from turning into spam.
 */
@Injectable()
export class FriendsService {
  constructor(private readonly prisma: PrismaService) {}

  async list(userId: string) {
    const [shared, crewmates, blocks] = await Promise.all([
      this.prisma.poolMember.findMany({
        where: {
          userId: { not: userId },
          status: 'ACTIVE',
          pool: {
            status: { not: 'STOPPED' },
            members: { some: { userId, status: 'ACTIVE' } },
          },
        },
        select: {
          user: {
            select: {
              id: true,
              name: true,
              photoUrl: true,
              verificationStatus: true,
            },
          },
          pool: { select: { meetupAt: true } },
        },
      }),
      this.prisma.crewMember.findMany({
        where: {
          userId: { not: userId },
          crew: { members: { some: { userId } } },
        },
        select: {
          user: {
            select: {
              id: true,
              name: true,
              photoUrl: true,
              verificationStatus: true,
            },
          },
        },
      }),
      this.prisma.block.findMany({
        where: { OR: [{ blockerId: userId }, { blockedId: userId }] },
      }),
    ]);
    const hidden = hiddenFrom(userId, blocks);

    const friends = new Map<
      string,
      {
        id: string;
        name: string;
        photoUrl: string | null;
        verified: boolean;
        poolsTogether: number;
        lastTogetherAt: Date | null;
      }
    >();
    const ensure = (u: (typeof crewmates)[number]['user']) => {
      const existing = friends.get(u.id);
      if (existing) return existing;
      const created = {
        id: u.id,
        name: u.name,
        photoUrl: u.photoUrl,
        verified: u.verificationStatus === 'VERIFIED',
        poolsTogether: 0,
        lastTogetherAt: null as Date | null,
      };
      friends.set(u.id, created);
      return created;
    };
    for (const row of shared) {
      const friend = ensure(row.user);
      friend.poolsTogether += 1;
      if (!friend.lastTogetherAt || row.pool.meetupAt > friend.lastTogetherAt) {
        friend.lastTogetherAt = row.pool.meetupAt;
      }
    }
    for (const row of crewmates) ensure(row.user);

    return [...friends.values()]
      .filter((f) => !hidden.has(f.id))
      .sort(
        (a, b) =>
          (b.lastTogetherAt?.getTime() ?? 0) -
          (a.lastTogetherAt?.getTime() ?? 0),
      );
  }

  /** The ids in `candidateIds` that are NOT friends of `userId`. */
  async notFriends(userId: string, candidateIds: string[]): Promise<string[]> {
    const friendIds = new Set((await this.list(userId)).map((f) => f.id));
    return [...new Set(candidateIds)].filter((id) => !friendIds.has(id));
  }
}
