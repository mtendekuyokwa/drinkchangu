import { Injectable, Logger } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import type { User } from '../generated/prisma/client.js';
import { fail } from '../common/violation.js';
import { FirebaseService } from '../firebase/firebase.service.js';
import { ChatMembership } from '../chat/chat-membership.service.js';
import { Notifier } from '../notifications/notifier.service.js';
import { VerificationStorage } from '../storage/verification-storage.js';
import { ProfilePhotos } from '../storage/profile-photos.js';
import { deleteViolation } from './account.rules.js';

/**
 * "Delete my account". The person is anonymised rather than removed, so other
 * people's pool history and payment records still add up, but nothing that
 * identifies them is kept.
 */
@Injectable()
export class AccountService {
  private readonly logger = new Logger(AccountService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly firebase: FirebaseService,
    private readonly chat: ChatMembership,
    private readonly notifier: Notifier,
    private readonly storage: VerificationStorage,
    private readonly profilePhotos: ProfilePhotos,
  ) {}

  async delete(user: User, confirm: string, now = new Date()) {
    const hostingLiveParty = await this.prisma.party.count({
      where: { hostId: user.id, endedAt: null },
    });
    const problem = deleteViolation({
      confirm,
      hostingLiveParty: hostingLiveParty > 0,
    });
    if (problem) fail(problem);

    const hosted = await this.prisma.pool.findMany({
      where: { hostId: user.id, status: { in: ['OPEN', 'FUNDED'] } },
      include: {
        members: { where: { status: 'ACTIVE' }, select: { userId: true } },
      },
    });
    const joined = await this.prisma.poolMember.findMany({
      where: {
        userId: user.id,
        status: 'ACTIVE',
        pool: { status: { in: ['OPEN', 'FUNDED', 'LIVE'] } },
      },
      select: { poolId: true },
    });
    const photos = await this.prisma.verificationRequest.findMany({
      where: { userId: user.id, filesDeletedAt: null },
    });

    await this.prisma.$transaction([
      this.prisma.pool.updateMany({
        where: { id: { in: hosted.map((p) => p.id) } },
        data: {
          status: 'STOPPED',
          stopReason: 'SOMETHING_CAME_UP',
          stoppedAt: now,
        },
      }),
      this.prisma.poolMember.updateMany({
        where: { userId: user.id, poolId: { in: joined.map((j) => j.poolId) } },
        data: { status: 'LEFT', leftAt: now },
      }),
      this.prisma.partyMember.updateMany({
        where: { userId: user.id },
        data: { status: 'LEFT', leftAt: now },
      }),
      this.prisma.poolInvite.deleteMany({ where: { userId: user.id } }),
      this.prisma.deviceToken.deleteMany({ where: { userId: user.id } }),
      this.prisma.notification.deleteMany({ where: { userId: user.id } }),
      this.prisma.userFavouriteCategory.deleteMany({
        where: { userId: user.id },
      }),
      this.prisma.userFavouriteBrand.deleteMany({ where: { userId: user.id } }),
      this.prisma.crew.deleteMany({ where: { ownerId: user.id } }),
      this.prisma.crewMember.deleteMany({ where: { userId: user.id } }),
      this.prisma.block.deleteMany({
        where: { OR: [{ blockerId: user.id }, { blockedId: user.id }] },
      }),
      this.prisma.checkIn.deleteMany({ where: { raterId: user.id } }),
      this.prisma.user.update({
        where: { id: user.id },
        data: {
          // A new uid means signing in again with the same Google account starts fresh.
          firebaseUid: `deleted:${user.id}`,
          name: 'Deleted user',
          photoUrl: null,
          bio: null,
          dateOfBirth: null,
          budget: null,
          lat: null,
          lng: null,
          alertsEnabled: false,
          onboardedAt: null,
          verificationStatus: 'UNVERIFIED',
          deletedAt: now,
        },
      }),
    ]);

    for (const pool of hosted) {
      await this.chat.syncPool(pool.id);
      await this.notifier.send(
        pool.members.map((m) => m.userId).filter((id) => id !== user.id),
        {
          type: 'POOL_STOPPED',
          title: `The ${pool.drinkName} pool was stopped`,
          body: 'The host left Drinkchangu. No money changed hands.',
          poolId: pool.id,
        },
      );
    }
    for (const { poolId } of joined) await this.chat.syncPool(poolId);

    // Best effort: the account is already anonymised even if these fail.
    for (const request of photos) {
      await Promise.all([
        this.storage.remove(request.idPath),
        this.storage.remove(request.selfiePath),
      ])
        .then(() =>
          this.prisma.verificationRequest.update({
            where: { id: request.id },
            data: { filesDeletedAt: now },
          }),
        )
        .catch((error: unknown) =>
          this.logger.error(
            `Photo cleanup failed for ${request.id}`,
            error as Error,
          ),
        );
    }
    await this.profilePhotos
      .removeAll(user.id)
      .catch((error: unknown) =>
        this.logger.error(
          `Profile photo cleanup failed for ${user.id}`,
          error as Error,
        ),
      );
    await this.firebase
      .deleteAuthUser(user.firebaseUid)
      .catch((error: unknown) =>
        this.logger.error('Firebase user deletion failed', error as Error),
      );
  }
}
