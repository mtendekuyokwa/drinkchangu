import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import type { User } from '../generated/prisma/client.js';
import type { DevicePlatform } from '../generated/prisma/enums.js';
import { fail } from '../common/violation.js';
import { Notifier } from './notifier.service.js';
import {
  CHAT_THROTTLE_MS,
  DAILY_ALERT_LIMIT,
  DAY_MS,
} from './notification.rules.js';

@Injectable()
export class NotificationsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly notifier: Notifier,
  ) {}

  /** The phone's FCM token. A token moves to whoever signed in on that phone last. */
  async registerDevice(
    user: User,
    token: string,
    platform: DevicePlatform,
    now = new Date(),
  ) {
    await this.prisma.deviceToken.upsert({
      where: { token },
      create: { token, userId: user.id, platform },
      update: { userId: user.id, platform, lastSeenAt: now },
    });
  }

  async removeDevice(user: User, token: string) {
    await this.prisma.deviceToken.deleteMany({
      where: { token, userId: user.id },
    });
  }

  /** "What's pouring": newest first, with unread count and today's drink alerts. */
  async list(user: User, before?: Date, now = new Date()) {
    const [items, unread, alertsToday] = await Promise.all([
      this.prisma.notification.findMany({
        where: {
          userId: user.id,
          ...(before && { createdAt: { lt: before } }),
        },
        orderBy: { createdAt: 'desc' },
        take: 50,
      }),
      this.prisma.notification.count({
        where: { userId: user.id, readAt: null },
      }),
      this.prisma.notification.count({
        where: {
          userId: user.id,
          type: 'DRINK_ALERT',
          createdAt: { gt: new Date(now.getTime() - DAY_MS) },
        },
      }),
    ]);
    return {
      unread,
      drinkAlerts: { today: alertsToday, limit: DAILY_ALERT_LIMIT },
      items: items.map((n) => ({
        id: n.id,
        type: n.type,
        title: n.title,
        body: n.body,
        poolId: n.poolId,
        partyId: n.partyId,
        read: n.readAt !== null,
        createdAt: n.createdAt,
      })),
    };
  }

  async markRead(user: User, ids: string[] | undefined, now = new Date()) {
    await this.prisma.notification.updateMany({
      where: { userId: user.id, readAt: null, ...(ids && { id: { in: ids } }) },
      data: { readAt: now },
    });
  }

  /**
   * Chat lives in Firestore, so the sender's app calls this after posting a
   * message. Everyone else in the chat gets a push, at most one per pool every
   * 2 minutes so a lively chat doesn't buzz phones nonstop.
   */
  async chatMessage(
    sender: User,
    poolId: string,
    preview: string,
    now = new Date(),
  ) {
    const pool = await this.prisma.pool.findUnique({
      where: { id: poolId },
      include: {
        members: { where: { status: 'ACTIVE' }, select: { userId: true } },
        party: {
          include: {
            members: { where: { status: 'ACTIVE' }, select: { userId: true } },
          },
        },
      },
    });
    if (!pool)
      throw new NotFoundException({
        code: 'POOL_NOT_FOUND',
        message: 'That pool is gone.',
      });
    const people = (pool.party?.members ?? pool.members).map((m) => m.userId);
    if (!people.includes(sender.id)) {
      fail({
        status: 403,
        code: 'NOT_A_MEMBER',
        message: "You're not in this chat.",
      });
    }
    const chatId = pool.party?.originPoolId ?? pool.id;
    const recentlyPinged = await this.prisma.notification.findMany({
      where: {
        poolId: chatId,
        type: 'CHAT_MESSAGE',
        createdAt: { gt: new Date(now.getTime() - CHAT_THROTTLE_MS) },
      },
      select: { userId: true },
    });
    const skip = new Set([sender.id, ...recentlyPinged.map((n) => n.userId)]);
    const text = preview.length > 100 ? `${preview.slice(0, 97)}...` : preview;
    await this.notifier.send(
      people.filter((id) => !skip.has(id)),
      {
        type: 'CHAT_MESSAGE',
        title: pool.drinkName,
        body: `${sender.name}: ${text}`,
        poolId: chatId,
      },
    );
  }
}
