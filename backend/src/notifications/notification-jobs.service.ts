import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import type { Prisma } from '../generated/prisma/client.js';
import { haversineKm, withinBox } from '../common/geo.js';
import { LEAVE_CUTOFF_MS } from '../pools/pool.rules.js';
import { Notifier } from './notifier.service.js';
import {
  alertWaveDue,
  CREW_HEAD_START_MS,
  CUTOFF_NOTICE_WINDOW_MS,
  cutoffNotice,
  DAY_MS,
  drinkWord,
  formatWhen,
  REMINDER_BEFORE_MS,
  reminderDue,
  underDailyLimit,
  type AlertAudience,
} from './notification.rules.js';

/** The furthest anyone can set their alert radius. */
const MAX_RADIUS_KM = 50;

const alertPoolInclude = {
  buyAt: true,
  members: { where: { status: 'ACTIVE' }, select: { userId: true } },
  invites: { select: { userId: true } },
  party: { select: { openToJoin: true, endedAt: true } },
} as const satisfies Prisma.PoolInclude;
type AlertPool = Prisma.PoolGetPayload<{ include: typeof alertPoolInclude }>;

/** Everything the scheduled job sends: reminders, cutoff notices, drink alerts. */
@Injectable()
export class NotificationJobs {
  constructor(
    private readonly prisma: PrismaService,
    private readonly notifier: Notifier,
  ) {}

  async run(now = new Date()) {
    return {
      reminders: await this.reminders(now),
      cutoffNotices: await this.cutoffNotices(now),
      drinkAlerts: await this.drinkAlerts(now),
    };
  }

  /** "Gordon's Gin at 7:00 PM. Meet at Chipiku." an hour before. */
  private async reminders(now: Date) {
    const pools = await this.prisma.pool.findMany({
      where: {
        status: { in: ['OPEN', 'FUNDED'] },
        reminderSentAt: null,
        meetupAt: {
          gt: now,
          lte: new Date(now.getTime() + REMINDER_BEFORE_MS),
        },
      },
      include: {
        buyAt: true,
        members: { where: { status: 'ACTIVE' }, select: { userId: true } },
      },
    });
    for (const pool of pools.filter((p) =>
      reminderDue(p.meetupAt, p.reminderSentAt, now),
    )) {
      await this.prisma.pool.update({
        where: { id: pool.id },
        data: { reminderSentAt: now },
      });
      await this.notifier.send(
        pool.members.map((m) => m.userId),
        {
          type: 'MEETUP_REMINDER',
          title: `${pool.drinkName}, ${formatWhen(pool.meetupAt, now)}`,
          body: `Meet at ${pool.buyAt.name}. Tap "I'm here" when you arrive.`,
          poolId: pool.id,
        },
      );
    }
    return pools.length;
  }

  /** "Last chance to back out for free" just before the 2-hour cutoff. */
  private async cutoffNotices(now: Date) {
    const pools = await this.prisma.pool.findMany({
      where: {
        status: { in: ['OPEN', 'FUNDED'] },
        cutoffSentAt: null,
        meetupAt: {
          lte: new Date(
            now.getTime() + LEAVE_CUTOFF_MS + CUTOFF_NOTICE_WINDOW_MS,
          ),
        },
      },
      include: {
        members: {
          where: { status: 'ACTIVE', role: { not: 'HOST' } },
          select: { userId: true },
        },
      },
    });
    let sent = 0;
    for (const pool of pools) {
      const action = cutoffNotice(pool.meetupAt, pool.cutoffSentAt, now);
      if (action === 'WAIT') continue;
      await this.prisma.pool.update({
        where: { id: pool.id },
        data: { cutoffSentAt: now },
      });
      if (action === 'SKIP') continue;
      sent += 1;
      await this.notifier.send(
        pool.members.map((m) => m.userId),
        {
          type: 'LEAVE_CUTOFF',
          title: `Still in for ${pool.drinkName}?`,
          body: 'Last chance to back out for free. After that it counts as a no-show.',
          poolId: pool.id,
        },
      );
    }
    return sent;
  }

  /**
   * "Someone wants gin, 1.2 km away". The crew's invites go out at once;
   * verified fans nearby hear after 2 minutes; everyone else after 10.
   */
  private async drinkAlerts(now: Date) {
    const pools = await this.prisma.pool.findMany({
      where: {
        status: 'OPEN',
        alertStage: { lt: 2 },
        meetupAt: { gt: now },
        createdAt: { lte: new Date(now.getTime() - CREW_HEAD_START_MS) },
        OR: [{ publicSpots: null }, { publicSpots: { gt: 0 } }],
      },
      include: alertPoolInclude,
      take: 50,
    });
    let alerted = 0;
    for (const pool of pools) {
      const wave = alertWaveDue(pool.alertStage, pool.createdAt, now);
      if (!wave) continue;
      await this.prisma.pool.update({
        where: { id: pool.id },
        data: { alertStage: wave === 'VERIFIED' ? 1 : 2 },
      });
      if (pool.party && (!pool.party.openToJoin || pool.party.endedAt))
        continue;
      alerted += await this.alertFans(pool, wave, now);
    }
    return alerted;
  }

  private async alertFans(pool: AlertPool, wave: AlertAudience, now: Date) {
    const involved = [
      pool.hostId,
      ...pool.members.map((m) => m.userId),
      ...pool.invites.map((i) => i.userId),
    ];
    const blocks = await this.prisma.block.findMany({
      where: { OR: [{ blockerId: pool.hostId }, { blockedId: pool.hostId }] },
    });
    const excluded = [
      ...involved,
      ...blocks.flatMap((b) => [b.blockerId, b.blockedId]),
    ];

    const candidates = await this.prisma.user.findMany({
      where: {
        id: { notIn: excluded },
        onboardedAt: { not: null },
        bannedAt: null,
        alertsEnabled: true,
        verificationStatus:
          wave === 'VERIFIED' ? 'VERIFIED' : { not: 'VERIFIED' },
        favouriteCategories: { some: { category: pool.category } },
        ...withinBox(pool, MAX_RADIUS_KM),
      },
      select: { id: true, lat: true, lng: true, radiusKm: true },
    });
    const nearby = candidates
      .map((u) => ({
        id: u.id,
        km: haversineKm({ lat: u.lat!, lng: u.lng! }, pool),
        radius: u.radiusKm,
      }))
      .filter((u) => u.km <= u.radius);
    if (nearby.length === 0) return 0;

    const today = await this.prisma.notification.groupBy({
      by: ['userId'],
      where: {
        userId: { in: nearby.map((u) => u.id) },
        type: 'DRINK_ALERT',
        createdAt: { gt: new Date(now.getTime() - DAY_MS) },
      },
      _count: { _all: true },
    });
    const used = new Map(today.map((t) => [t.userId, t._count._all]));
    const recipients = nearby.filter((u) =>
      underDailyLimit(used.get(u.id) ?? 0),
    );

    const spots = Math.max(0, pool.maxPeople - pool.members.length);
    for (const person of recipients) {
      const km = Math.max(0.1, Math.round(person.km * 10) / 10);
      await this.notifier.send([person.id], {
        type: 'DRINK_ALERT',
        title: pool.partyId
          ? `Live party ${km} km away: next round is ${drinkWord(pool.category)}`
          : `Someone wants ${drinkWord(pool.category)}, ${km} km away`,
        body: `${pool.drinkName} at ${pool.buyAt.name}, ${formatWhen(pool.meetupAt, now)} · ${spots} ${spots === 1 ? 'spot' : 'spots'}`,
        poolId: pool.id,
      });
    }
    return recipients.length;
  }
}
