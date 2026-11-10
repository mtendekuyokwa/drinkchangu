import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import type { User } from '../generated/prisma/client.js';
import { fail } from '../common/violation.js';
import {
  attendance,
  checkInViolation,
  HAPPENED,
  rating,
  reliability,
  reportViolation,
  type Rating,
  type Reliability,
} from './reputation.rules.js';
import type { CheckInInput } from './reputation.schemas.js';

export interface Reputation {
  rating: Rating;
  reliability: Reliability;
}
export type ReputationMap = Map<string, Reputation>;

const EMPTY: Reputation = {
  rating: rating(0, 0),
  reliability: { showed: 0, total: 0 },
};

@Injectable()
export class ReputationService {
  constructor(private readonly prisma: PrismaService) {}

  /** Ratings and "showed X of Y" for many people at once (deck cards, crews). */
  async summaries(userIds: string[]): Promise<ReputationMap> {
    const ids = [...new Set(userIds)];
    const result: ReputationMap = new Map(ids.map((id) => [id, EMPTY]));
    if (ids.length === 0) return result;

    const [stars, memberships] = await Promise.all([
      this.prisma.checkIn.groupBy({
        by: ['subjectId'],
        where: { subjectId: { in: ids }, stars: { not: null } },
        _sum: { stars: true },
        _count: { stars: true },
      }),
      this.prisma.poolMember.findMany({
        where: {
          userId: { in: ids },
          pool: { status: { in: HAPPENED } },
          OR: [{ status: 'ACTIVE' }, { status: 'LEFT', leftLate: true }],
        },
        select: {
          userId: true,
          poolId: true,
          leftLate: true,
          noShow: true,
          arrivedAt: true,
        },
      }),
    ]);
    const reports = await this.prisma.checkIn.findMany({
      where: {
        subjectId: { in: ids },
        poolId: { in: [...new Set(memberships.map((m) => m.poolId))] },
      },
      select: { poolId: true, subjectId: true, came: true },
    });

    for (const id of ids) {
      const outcomes = memberships
        .filter((m) => m.userId === id)
        .map((m) =>
          attendance({
            leftLate: m.leftLate,
            noShow: m.noShow,
            arrived: m.arrivedAt !== null,
            reports: reports.filter(
              (r) => r.poolId === m.poolId && r.subjectId === id,
            ),
          }),
        );
      const mine = stars.find((s) => s.subjectId === id);
      result.set(id, {
        rating: rating(mine?._sum.stars ?? 0, mine?._count.stars ?? 0),
        reliability: reliability(outcomes),
      });
    }
    return result;
  }

  async summary(userId: string): Promise<Reputation> {
    return (await this.summaries([userId])).get(userId) ?? EMPTY;
  }

  /** Who actually came to this pool, by the same rules as the reliability score. */
  async attendeeIds(poolId: string): Promise<string[]> {
    const [members, reports] = await Promise.all([
      this.prisma.poolMember.findMany({
        where: {
          poolId,
          OR: [{ status: 'ACTIVE' }, { status: 'LEFT', leftLate: true }],
        },
        select: { userId: true, leftLate: true, noShow: true, arrivedAt: true },
      }),
      this.prisma.checkIn.findMany({
        where: { poolId },
        select: { subjectId: true, came: true },
      }),
    ]);
    return members
      .filter(
        (m) =>
          attendance({
            leftLate: m.leftLate,
            noShow: m.noShow,
            arrived: m.arrivedAt !== null,
            reports: reports.filter((r) => r.subjectId === m.userId),
          }) === 'SHOWED',
      )
      .map((m) => m.userId);
  }

  /** The "How was the crew?" screen: everyone else in the pool, and what you said so far. */
  async sheet(viewer: User, poolId: string, now = new Date()) {
    const pool = await this.load(poolId);
    const me = pool.members.find((m) => m.userId === viewer.id);
    const problem = checkInViolation({ pool, rater: me, now });
    if (problem) fail(problem);

    const mine = await this.prisma.checkIn.findMany({
      where: { poolId, raterId: viewer.id },
    });
    return {
      poolId,
      drink: { name: pool.drinkName, category: pool.category },
      meetupAt: pool.meetupAt,
      people: pool.members
        .filter((m) => m.userId !== viewer.id && m.status === 'ACTIVE')
        .map((m) => {
          const report = mine.find((r) => r.subjectId === m.userId);
          return {
            id: m.user.id,
            name: m.user.name,
            photoUrl: m.user.photoUrl,
            role: m.role,
            pledgeMwk: m.pledgeMwk,
            /** Set when the till already knows: no need to ask. */
            knownFromTill: m.noShow
              ? ('NO_SHOW' as const)
              : m.arrivedAt
                ? ('SHOWED' as const)
                : null,
            myReport: report
              ? { came: report.came, stars: report.stars }
              : null,
          };
        }),
      me: await this.summary(viewer.id),
    };
  }

  /** Save (or change) what you said about each person. */
  async submit(
    viewer: User,
    poolId: string,
    input: CheckInInput,
    now = new Date(),
  ) {
    const pool = await this.load(poolId);
    const me = pool.members.find((m) => m.userId === viewer.id);
    const problem = checkInViolation({ pool, rater: me, now });
    if (problem) fail(problem);

    const inPool = new Set(
      pool.members.filter((m) => m.status === 'ACTIVE').map((m) => m.userId),
    );
    for (const report of input.reports) {
      const bad = reportViolation({
        raterId: viewer.id,
        subjectId: report.userId,
        subjectInPool: inPool.has(report.userId),
        came: report.came,
        stars: report.stars,
      });
      if (bad) fail(bad);
    }
    await this.prisma.$transaction(
      input.reports.map((report) =>
        this.prisma.checkIn.upsert({
          where: {
            poolId_raterId_subjectId: {
              poolId,
              raterId: viewer.id,
              subjectId: report.userId,
            },
          },
          create: {
            poolId,
            raterId: viewer.id,
            subjectId: report.userId,
            came: report.came,
            stars: report.stars ?? null,
          },
          update: { came: report.came, stars: report.stars ?? null },
        }),
      ),
    );
    return this.sheet(viewer, poolId, now);
  }

  private async load(poolId: string) {
    const pool = await this.prisma.pool.findUnique({
      where: { id: poolId },
      include: {
        members: {
          where: { status: { in: ['ACTIVE', 'LEFT'] } },
          include: {
            user: { select: { id: true, name: true, photoUrl: true } },
          },
          orderBy: { joinedAt: 'asc' },
        },
      },
    });
    if (!pool)
      throw new NotFoundException({
        code: 'POOL_NOT_FOUND',
        message: 'That pool is gone.',
      });
    return pool;
  }
}
