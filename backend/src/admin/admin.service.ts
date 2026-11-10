import { Injectable, NotFoundException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PrismaService } from '../prisma/prisma.service.js';
import type { Prisma, User } from '../generated/prisma/client.js';
import type { ReportStatus, VenueType } from '../generated/prisma/enums.js';
import type { Env } from '../config/env.js';
import { fail } from '../common/violation.js';
import { ChatMembership } from '../chat/chat-membership.service.js';
import { Notifier } from '../notifications/notifier.service.js';
import { ReputationService } from '../reputation/reputation.service.js';
import { ageOn } from '../users/age.js';
import { banViolation, resolveReportViolation } from './admin.rules.js';

const DAY_MS = 24 * 60 * 60 * 1000;
const person = { select: { id: true, name: true, photoUrl: true } } as const;

@Injectable()
export class AdminService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly config: ConfigService<Env, true>,
    private readonly chat: ChatMembership,
    private readonly notifier: Notifier,
    private readonly reputation: ReputationService,
  ) {}

  /** Dashboard home: the numbers that need attention. */
  async stats(now = new Date()) {
    const since = new Date(now.getTime() - DAY_MS);
    const [
      users,
      onboarded,
      verified,
      banned,
      pendingVerifications,
      openReports,
      poolsOpen,
      poolsToday,
      partiesLive,
      unverifiedVenues,
    ] = await Promise.all([
      this.prisma.user.count(),
      this.prisma.user.count({ where: { onboardedAt: { not: null } } }),
      this.prisma.user.count({ where: { verificationStatus: 'VERIFIED' } }),
      this.prisma.user.count({ where: { bannedAt: { not: null } } }),
      this.prisma.verificationRequest.count({ where: { status: 'PENDING' } }),
      this.prisma.report.count({ where: { status: 'OPEN' } }),
      this.prisma.pool.count({ where: { status: { in: ['OPEN', 'FUNDED'] } } }),
      this.prisma.pool.count({ where: { createdAt: { gt: since } } }),
      this.prisma.party.count({ where: { endedAt: null } }),
      this.prisma.venue.count({ where: { verified: false } }),
    ]);
    return {
      users: { total: users, onboarded, verified, banned },
      queues: { pendingVerifications, openReports, unverifiedVenues },
      pools: { open: poolsOpen, createdLast24h: poolsToday, partiesLive },
    };
  }

  // ---- Reports --------------------------------------------------------------

  async reports(status: ReportStatus) {
    const reports = await this.prisma.report.findMany({
      where: { status },
      include: { reporter: person, subject: person, resolvedBy: person },
      orderBy: { createdAt: status === 'OPEN' ? 'asc' : 'desc' },
      take: 100,
    });
    const pools = await this.prisma.pool.findMany({
      where: {
        id: {
          in: reports
            .map((r) => r.poolId)
            .filter((id): id is string => id !== null),
        },
      },
      select: { id: true, drinkName: true, meetupAt: true },
    });
    const reportCounts = await this.prisma.report.groupBy({
      by: ['subjectId'],
      where: { subjectId: { in: reports.map((r) => r.subjectId) } },
      _count: { _all: true },
    });
    return reports.map((r) => ({
      id: r.id,
      reason: r.reason,
      note: r.note,
      status: r.status,
      createdAt: r.createdAt,
      reporter: r.reporter,
      subject: {
        ...r.subject,
        reportsAboutThem:
          reportCounts.find((c) => c.subjectId === r.subjectId)?._count._all ??
          0,
      },
      pool: pools.find((p) => p.id === r.poolId) ?? null,
      resolution: r.resolution,
      resolvedBy: r.resolvedBy,
      resolvedAt: r.resolvedAt,
    }));
  }

  async resolveReport(
    admin: User,
    reportId: string,
    input: { outcome: 'DISMISSED' | 'ACTIONED'; note?: string; ban?: boolean },
    now = new Date(),
  ) {
    const report = await this.prisma.report.findUnique({
      where: { id: reportId },
    });
    if (!report)
      throw new NotFoundException({
        code: 'REPORT_NOT_FOUND',
        message: 'That report is gone.',
      });
    const problem = resolveReportViolation(report.status);
    if (problem) fail(problem);
    if (input.outcome === 'ACTIONED' && input.ban) {
      await this.ban(
        admin,
        report.subjectId,
        input.note ?? `Report ${report.reason.toLowerCase()}`,
        now,
      );
    }
    await this.prisma.report.update({
      where: { id: reportId },
      data: {
        status: input.outcome,
        resolution: input.note ?? null,
        resolvedById: admin.id,
        resolvedAt: now,
      },
    });
    return (await this.reports(input.outcome)).find((r) => r.id === reportId);
  }

  // ---- Users ----------------------------------------------------------------

  async searchUsers(q: string | undefined) {
    const users = await this.prisma.user.findMany({
      where: q ? { name: { contains: q } } : {},
      orderBy: { createdAt: 'desc' },
      take: 50,
      select: {
        id: true,
        name: true,
        photoUrl: true,
        verificationStatus: true,
        bannedAt: true,
        createdAt: true,
      },
    });
    return users;
  }

  async user(userId: string, now = new Date()) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      include: { favouriteCategories: true },
    });
    if (!user)
      throw new NotFoundException({
        code: 'USER_NOT_FOUND',
        message: 'No such person.',
      });
    const [reportsAbout, reportsMade, poolsJoined, poolsHosted, reputation] =
      await Promise.all([
        this.prisma.report.count({ where: { subjectId: userId } }),
        this.prisma.report.count({ where: { reporterId: userId } }),
        this.prisma.poolMember.count({ where: { userId } }),
        this.prisma.pool.count({ where: { hostId: userId } }),
        this.reputation.summary(userId),
      ]);
    return {
      id: user.id,
      name: user.name,
      photoUrl: user.photoUrl,
      bio: user.bio,
      age: user.dateOfBirth ? ageOn(user.dateOfBirth, now) : null,
      verificationStatus: user.verificationStatus,
      favouriteCategories: user.favouriteCategories.map((f) => f.category),
      joinedAt: user.createdAt,
      onboarded: user.onboardedAt !== null,
      banned: user.bannedAt
        ? { at: user.bannedAt, reason: user.banReason }
        : null,
      isAdmin: this.isAdmin(user.firebaseUid),
      counts: { reportsAbout, reportsMade, poolsJoined, poolsHosted },
      ...reputation,
    };
  }

  /**
   * Suspends an account: their open pools stop (members are told), they leave
   * pools they joined, and their phones stop getting pushes.
   */
  async ban(admin: User, userId: string, reason: string, now = new Date()) {
    const target = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!target)
      throw new NotFoundException({
        code: 'USER_NOT_FOUND',
        message: 'No such person.',
      });
    const problem = banViolation({
      adminId: admin.id,
      targetId: userId,
      targetIsAdmin: this.isAdmin(target.firebaseUid),
      alreadyBanned: target.bannedAt !== null,
    });
    if (problem) fail(problem);

    const hosted = await this.prisma.pool.findMany({
      where: { hostId: userId, status: { in: ['OPEN', 'FUNDED'] } },
      include: {
        members: { where: { status: 'ACTIVE' }, select: { userId: true } },
      },
    });
    const joined = await this.prisma.poolMember.findMany({
      where: {
        userId,
        status: 'ACTIVE',
        role: { not: 'HOST' },
        pool: { status: { in: ['OPEN', 'FUNDED'] } },
      },
      select: { poolId: true },
    });
    await this.prisma.$transaction([
      this.prisma.user.update({
        where: { id: userId },
        data: { bannedAt: now, banReason: reason },
      }),
      this.prisma.pool.updateMany({
        where: { id: { in: hosted.map((p) => p.id) } },
        data: {
          status: 'STOPPED',
          stopReason: 'SOMETHING_CAME_UP',
          stoppedAt: now,
        },
      }),
      this.prisma.poolMember.updateMany({
        where: { userId, poolId: { in: joined.map((j) => j.poolId) } },
        data: { status: 'LEFT', leftAt: now },
      }),
      this.prisma.deviceToken.deleteMany({ where: { userId } }),
    ]);
    for (const pool of hosted) {
      await this.chat.syncPool(pool.id);
      await this.notifier.send(
        pool.members.map((m) => m.userId).filter((id) => id !== userId),
        {
          type: 'POOL_STOPPED',
          title: `The ${pool.drinkName} pool was stopped`,
          body: "The host's account was suspended. No money changed hands.",
          poolId: pool.id,
        },
      );
    }
    for (const { poolId } of joined) await this.chat.syncPool(poolId);
    return this.user(userId, now);
  }

  async unban(userId: string) {
    await this.prisma.user.update({
      where: { id: userId },
      data: { bannedAt: null, banReason: null },
    });
    return this.user(userId);
  }

  // ---- Venues and prices ----------------------------------------------------

  async venues(input: { verified?: boolean; q?: string }) {
    return this.prisma.venue.findMany({
      where: {
        ...(input.verified !== undefined && { verified: input.verified }),
        ...(input.q && { name: { contains: input.q } }),
      },
      include: { prices: { orderBy: { drinkName: 'asc' } }, createdBy: person },
      orderBy: { createdAt: 'desc' },
      take: 100,
    });
  }

  async updateVenue(
    venueId: string,
    data: {
      name?: string;
      type?: VenueType;
      area?: string | null;
      lat?: number;
      lng?: number;
      verified?: boolean;
    },
  ) {
    await this.requireVenue(venueId);
    return this.prisma.venue.update({
      where: { id: venueId },
      data,
      include: { prices: true },
    });
  }

  async deleteVenue(venueId: string) {
    await this.requireVenue(venueId);
    const inUse = await this.prisma.pool.count({
      where: { OR: [{ buyAtVenueId: venueId }, { meetAtVenueId: venueId }] },
    });
    if (inUse > 0) {
      fail({
        status: 409,
        code: 'VENUE_IN_USE',
        message: 'Pools use this venue. Edit it instead.',
      });
    }
    await this.prisma.venue.delete({ where: { id: venueId } });
  }

  async updatePrice(
    priceId: string,
    data: Prisma.VenuePriceUpdateInput,
    now = new Date(),
  ) {
    const price = await this.prisma.venuePrice.findUnique({
      where: { id: priceId },
    });
    if (!price)
      throw new NotFoundException({
        code: 'PRICE_NOT_FOUND',
        message: 'That price is gone.',
      });
    return this.prisma.venuePrice.update({
      where: { id: priceId },
      data: { ...data, ...(data.verified === true && { confirmedAt: now }) },
    });
  }

  async deletePrice(priceId: string) {
    await this.prisma.venuePrice.deleteMany({ where: { id: priceId } });
  }

  private async requireVenue(venueId: string) {
    const exists = await this.prisma.venue.count({ where: { id: venueId } });
    if (!exists)
      throw new NotFoundException({
        code: 'VENUE_NOT_FOUND',
        message: 'That place is gone.',
      });
  }

  private isAdmin(firebaseUid: string) {
    return this.config
      .get('ADMIN_FIREBASE_UIDS', { infer: true })
      .includes(firebaseUid);
  }
}
