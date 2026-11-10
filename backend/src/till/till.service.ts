import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import type { Prisma, User } from '../generated/prisma/client.js';
import { fail } from '../common/violation.js';
import { VenuesService } from '../venues/venues.service.js';
import { PoolsService } from '../pools/pools.service.js';
import { Notifier } from '../notifications/notifier.service.js';
import { stopViolation } from '../pools/pool.rules.js';
import {
  paidViolation,
  resolveViolation,
  TILL_WAIT_MS,
  tillShares,
  tillViolation,
} from './till.rules.js';
import type { ResolveInput } from './till.schemas.js';

const tillInclude = {
  members: {
    where: { status: 'ACTIVE' },
    include: { user: { select: { id: true, name: true, photoUrl: true } } },
    orderBy: { joinedAt: 'asc' },
  },
} as const satisfies Prisma.PoolInclude;
type TillPool = Prisma.PoolGetPayload<{ include: typeof tillInclude }>;

@Injectable()
export class TillService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly venues: VenuesService,
    private readonly pools: PoolsService,
    private readonly notifier: Notifier,
  ) {}

  /** The "At the till" screen: who's here, the price, and what each person pays. */
  async summary(viewer: User, poolId: string) {
    const pool = await this.load(poolId);
    if (!pool.members.some((m) => m.userId === viewer.id)) {
      fail({
        status: 403,
        code: 'NOT_A_MEMBER',
        message: "You're not in this pool.",
      });
    }
    return toSummary(pool);
  }

  /** "I'm here". */
  async arrive(viewer: User, poolId: string, now = new Date()) {
    const pool = await this.load(poolId);
    this.check(pool, viewer, false);
    await this.prisma.poolMember.update({
      where: { poolId_userId: { poolId, userId: viewer.id } },
      data: { arrivedAt: now },
    });
    return toSummary(await this.load(poolId));
  }

  /**
   * Host/co-host: "Till says 46,500". The difference is split across everyone,
   * and the till price is reported to the venue's price list.
   */
  async setPrice(viewer: User, poolId: string, tillPriceMwk: number) {
    const pool = await this.load(poolId);
    this.check(pool, viewer, true);
    await this.prisma.pool.update({
      where: { id: poolId },
      data: { tillPriceMwk },
    });
    await this.venues.reportPrice(viewer.id, pool.buyAtVenueId, {
      drinkName: pool.drinkName,
      category: pool.category,
      sizeMl: pool.sizeMl,
      priceMwk: tillPriceMwk,
    });
    return toSummary(await this.load(poolId));
  }

  /** Host/co-host: someone's missing or the drink changed. Everyone sees the choice. */
  async resolve(
    viewer: User,
    poolId: string,
    input: ResolveInput,
    now = new Date(),
  ) {
    const pool = await this.load(poolId);
    this.check(pool, viewer, true);
    const counted = pool.members.filter((m) => !m.noShow);
    const missing = counted.filter((m) => !m.arrivedAt);

    let swapPrice: Awaited<
      ReturnType<PrismaService['venuePrice']['findUnique']>
    > = null;
    if (input.option === 'SWAP') {
      swapPrice = await this.prisma.venuePrice.findUnique({
        where: { id: input.venuePriceId },
      });
      if (!swapPrice) {
        throw new NotFoundException({
          code: 'PRICE_NOT_FOUND',
          message: 'Pick a drink from the list.',
        });
      }
    }
    const problem = resolveViolation({
      option: input.option,
      missingCount: missing.length,
      arrivedCount: counted.length - missing.length,
      swapPriceVenueMatches: swapPrice
        ? swapPrice.venueId === pool.buyAtVenueId
        : null,
    });
    if (problem) fail(problem);

    switch (input.option) {
      case 'SPLIT':
        await this.prisma.poolMember.updateMany({
          where: { poolId, userId: { in: missing.map((m) => m.userId) } },
          data: { noShow: true },
        });
        break;
      case 'WAIT':
        await this.prisma.pool.update({
          where: { id: poolId },
          data: { tillWaitUntil: new Date(now.getTime() + TILL_WAIT_MS) },
        });
        await this.notifier.send(
          missing.map((m) => m.userId),
          {
            type: 'TILL_WAITING',
            title: 'Your crew is at the till',
            body: `They're waiting 10 minutes for you to pay for ${pool.drinkName}.`,
            poolId,
          },
        );
        break;
      case 'SWAP':
        await this.prisma.pool.update({
          where: { id: poolId },
          data: {
            venuePriceId: swapPrice!.id,
            drinkName: swapPrice!.drinkName,
            category: swapPrice!.category,
            sizeMl: swapPrice!.sizeMl,
            priceMwk: swapPrice!.priceMwk,
            tillPriceMwk: null,
          },
        });
        break;
      case 'STOP': {
        const stopProblem = stopViolation({
          actor: pool.members.find((m) => m.userId === viewer.id),
          pool,
        });
        if (stopProblem) fail(stopProblem);
        await this.pools.stop(
          viewer,
          poolId,
          { reason: 'NOT_ENOUGH_PEOPLE' },
          now,
        );
        break;
      }
    }
    return toSummary(await this.load(poolId));
  }

  /** Host/co-host: "We've paid". Logs what each person paid. */
  async paid(viewer: User, poolId: string, now = new Date()) {
    const pool = await this.load(poolId);
    this.check(pool, viewer, true);
    const counted = pool.members.filter((m) => !m.noShow);
    const problem = paidViolation({
      missingCount: counted.filter((m) => !m.arrivedAt).length,
      arrivedCount: counted.filter((m) => m.arrivedAt).length,
    });
    if (problem) fail(problem);

    const shares = tillShares(counted, pool.tillPriceMwk ?? pool.priceMwk);
    await this.prisma.$transaction([
      ...shares.map((share) =>
        this.prisma.poolMember.update({
          where: { poolId_userId: { poolId, userId: share.userId } },
          data: { paidAt: now, paidMwk: share.amountMwk },
        }),
      ),
      this.prisma.pool.update({ where: { id: poolId }, data: { paidAt: now } }),
    ]);
    return toSummary(await this.load(poolId));
  }

  private check(pool: TillPool, viewer: User, managerOnly: boolean) {
    const problem = tillViolation({
      member: pool.members.find((m) => m.userId === viewer.id),
      pool,
      managerOnly,
    });
    if (problem) fail(problem);
  }

  private async load(poolId: string): Promise<TillPool> {
    const pool = await this.prisma.pool.findUnique({
      where: { id: poolId },
      include: tillInclude,
    });
    if (!pool)
      throw new NotFoundException({
        code: 'POOL_NOT_FOUND',
        message: 'That pool is gone.',
      });
    return pool;
  }
}

function toSummary(pool: TillPool) {
  const counted = pool.members.filter((m) => !m.noShow);
  const totalMwk = pool.tillPriceMwk ?? pool.priceMwk;
  const shares = new Map(
    tillShares(counted, totalMwk).map((s) => [s.userId, s]),
  );
  const pledged = counted.reduce((sum, m) => sum + m.pledgeMwk, 0);
  return {
    poolId: pool.id,
    drink: {
      name: pool.drinkName,
      category: pool.category,
      sizeMl: pool.sizeMl,
    },
    listedPriceMwk: pool.priceMwk,
    tillPriceMwk: pool.tillPriceMwk,
    totalMwk,
    /** How much more than the pledges the till needs (negative = less). */
    differenceMwk: totalMwk - pledged,
    arrivedCount: counted.filter((m) => m.arrivedAt).length,
    countedCount: counted.length,
    waitUntil: pool.tillWaitUntil,
    paidAt: pool.paidAt,
    people: pool.members.map((m) => {
      const share = shares.get(m.userId);
      return {
        id: m.user.id,
        name: m.user.name,
        photoUrl: m.user.photoUrl,
        role: m.role,
        arrived: m.arrivedAt !== null,
        noShow: m.noShow,
        pledgeMwk: m.pledgeMwk,
        amountMwk: share?.amountMwk ?? 0,
        extraMwk: share?.extraMwk ?? 0,
        paidMwk: m.paidMwk,
      };
    }),
  };
}
