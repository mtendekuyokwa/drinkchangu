import { Injectable, Logger } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import type { NotificationType } from '../generated/prisma/enums.js';
import { PushSender } from './push-sender.js';

export interface NotificationInput {
  type: NotificationType;
  title: string;
  body: string;
  poolId?: string;
  partyId?: string;
}

/**
 * Saves a notification for each person (for the in-app list) and pushes it to
 * their phones. It never throws: a failed push must not undo a join or a payment.
 */
@Injectable()
export class Notifier {
  private readonly logger = new Logger(Notifier.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly push: PushSender,
  ) {}

  async send(
    userIds: string[],
    notification: NotificationInput,
  ): Promise<void> {
    const recipients = [...new Set(userIds)];
    if (recipients.length === 0) return;
    try {
      await this.prisma.notification.createMany({
        data: recipients.map((userId) => ({ userId, ...notification })),
      });
      const devices = await this.prisma.deviceToken.findMany({
        where: { userId: { in: recipients } },
        select: { token: true },
      });
      if (devices.length === 0) return;
      const { deadTokens } = await this.push.send(
        devices.map((d) => d.token),
        {
          title: notification.title,
          body: notification.body,
          data: {
            type: notification.type,
            ...(notification.poolId && { poolId: notification.poolId }),
            ...(notification.partyId && { partyId: notification.partyId }),
          },
        },
      );
      if (deadTokens.length > 0) {
        await this.prisma.deviceToken.deleteMany({
          where: { token: { in: deadTokens } },
        });
      }
    } catch (error) {
      this.logger.error(`Could not send ${notification.type}`, error as Error);
    }
  }
}
