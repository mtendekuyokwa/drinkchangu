import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService, type Tx } from '../prisma/prisma.service.js';
import { fail } from '../common/violation.js';
import type { User } from '../generated/prisma/client.js';
import type { PoolStatus } from '../generated/prisma/enums.js';
import { haversineKm, withinBox } from '../common/geo.js';
import { ChatMembership } from '../chat/chat-membership.service.js';
import { ReputationService } from '../reputation/reputation.service.js';
import { FriendsService } from '../friends/friends.service.js';
import {
  deckSpotsLeft,
  inviteViolation,
  joinRoute,
  publicSpotsViolation,
} from '../crews/social.rules.js';
import { newShareCode } from './share-code.js';
import { Notifier } from '../notifications/notifier.service.js';
import { formatWhen } from '../notifications/notification.rules.js';
import {
  compareFeed,
  joinViolation,
  leaveOutcome,
  pledgeChangeViolation,
  pledgedTotal,
  removeViolation,
  SKIP_COOLDOWN_MS,
  statusForPledges,
  stopViolation,
  validateNewPool,
} from './pool.rules.js';
import {
  poolInclude,
  toPoolCard,
  toPoolDetail,
  type PoolWithEverything,
} from './pools.mapper.js';
import type { CreatePoolInput, FeedQuery, StopInput } from './pools.schemas.js';

const CLOSED: PoolStatus[] = ['STOPPED', 'ENDED'];

const poolNotFound = () =>
  new NotFoundException({
    code: 'POOL_NOT_FOUND',
    message: 'That pool is gone.',
  });

@Injectable()
export class PoolsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly chat: ChatMembership,
    private readonly reputation: ReputationService,
    private readonly friends: FriendsService,
    private readonly notifier: Notifier,
  ) {}

  async create(host: User, input: CreatePoolInput, now = new Date()) {
    const price = await this.prisma.venuePrice.findUnique({
      where: { id: input.venuePriceId },
      include: { venue: true },
    });
    if (!price) {
      throw new NotFoundException({
        code: 'PRICE_NOT_FOUND',
        message: 'Pick a drink from the list.',
      });
    }
    if (input.meetAt.kind === 'venue') {
      const exists = await this.prisma.venue.count({
        where: { id: input.meetAt.venueId },
      });
      if (!exists)
        throw new NotFoundException({
          code: 'VENUE_NOT_FOUND',
          message: 'That place is gone.',
        });
    }
    const problem = validateNewPool({
      meetupAt: input.meetupAt,
      maxPeople: input.maxPeople,
      hostPledgeMwk: input.pledgeMwk,
      priceMwk: price.priceMwk,
      meetAtPrivate: input.meetAt.kind === 'private',
      verifiedOnly: input.verifiedOnly,
      now,
    });
    if (problem) fail(problem);
    const spotsProblem = publicSpotsViolation(
      input.publicSpots ?? null,
      input.maxPeople,
    );
    if (spotsProblem) fail(spotsProblem);
    const inviteeIds = await this.resolveInvitees(host, input.invite);

    const pool = await this.prisma.pool.create({
      data: {
        hostId: host.id,
        status: statusForPledges('OPEN', input.pledgeMwk, price.priceMwk),
        venuePriceId: price.id,
        drinkName: price.drinkName,
        category: price.category,
        sizeMl: price.sizeMl,
        priceMwk: price.priceMwk,
        buyAtVenueId: price.venueId,
        meetAtVenueId:
          input.meetAt.kind === 'venue' ? input.meetAt.venueId : null,
        meetAtPrivate: input.meetAt.kind === 'private',
        privateAddress:
          input.meetAt.kind === 'private' ? input.meetAt.address : null,
        meetupAt: input.meetupAt,
        maxPeople: input.maxPeople,
        verifiedOnly: input.verifiedOnly,
        lat: price.venue.lat,
        lng: price.venue.lng,
        publicSpots: input.publicSpots ?? null,
        shareCode: newShareCode(),
        members: {
          create: {
            userId: host.id,
            role: 'HOST',
            joinedVia: 'HOST',
            pledgeMwk: input.pledgeMwk,
          },
        },
        invites: {
          create: inviteeIds.map((userId) => ({
            userId,
            invitedById: host.id,
          })),
        },
      },
      include: poolInclude,
    });
    await this.syncChat(pool);
    await this.notifyInvited(host, pool, inviteeIds, now);
    return toPoolDetail(pool, host);
  }

  /** The swipe deck: open pools near the viewer, best first. */
  async feed(viewer: User, query: FeedQuery, now = new Date()) {
    const center = { lat: query.lat, lng: query.lng };
    const [favourites, blocks] = await Promise.all([
      this.prisma.userFavouriteCategory.findMany({
        where: { userId: viewer.id },
      }),
      this.prisma.block.findMany({
        where: { OR: [{ blockerId: viewer.id }, { blockedId: viewer.id }] },
      }),
    ]);
    const hidden = blocks.map((b) =>
      b.blockerId === viewer.id ? b.blockedId : b.blockerId,
    );
    const liked = new Set<string>(favourites.map((f) => f.category));

    const pools = await this.prisma.pool.findMany({
      where: {
        status: 'OPEN',
        meetupAt: { gt: now },
        ...withinBox(center, query.radiusKm),
        ...(query.categories.length > 0 && {
          category: { in: query.categories },
        }),
        hostId: { notIn: [viewer.id, ...hidden] },
        AND: [
          // Party rounds only show up while the party is open to newcomers.
          {
            OR: [
              { partyId: null },
              { party: { openToJoin: true, endedAt: null } },
            ],
          },
          // Friends-only pools never show up in the deck.
          { OR: [{ publicSpots: null }, { publicSpots: { gt: 0 } }] },
        ],
        members: {
          none: { userId: viewer.id, status: { in: ['ACTIVE', 'REMOVED'] } },
        },
        skips: {
          none: {
            userId: viewer.id,
            skippedAt: { gt: new Date(now.getTime() - SKIP_COOLDOWN_MS) },
          },
        },
      },
      include: poolInclude,
      take: 100,
    });

    const ranked = pools
      .map((pool) => ({ pool, distanceKm: haversineKm(center, pool) }))
      .filter(({ distanceKm }) => distanceKm <= query.radiusKm)
      .filter(({ pool }) => deckSpots(pool) > 0)
      .map((entry) => ({
        ...entry,
        hostVerified: entry.pool.host.verificationStatus === 'VERIFIED',
        matchesFavourite: liked.has(entry.pool.category),
        meetupAt: entry.pool.meetupAt,
      }))
      .sort(compareFeed);
    const reputation = await this.reputation.summaries(
      ranked.flatMap(({ pool }) => pool.members.map((m) => m.userId)),
    );
    return ranked.map(({ pool, distanceKm }) =>
      toPoolCard(pool, viewer, distanceKm, reputation),
    );
  }

  async get(viewer: User, poolId: string) {
    const pool = await this.load(this.prisma, poolId);
    await this.hideIfBlocked(viewer, pool.hostId);
    const reputation = await this.reputation.summaries(
      pool.members.map((m) => m.userId),
    );
    return toPoolDetail(pool, viewer, reputation);
  }

  async join(
    viewer: User,
    poolId: string,
    pledgeMwk: number,
    shareCode?: string,
    now = new Date(),
  ) {
    const pool = await this.prisma.$transaction(async (tx) => {
      const current = await this.load(tx, poolId);
      await this.hideIfBlocked(viewer, current.hostId, tx);
      const previous = await tx.poolMember.findUnique({
        where: { poolId_userId: { poolId, userId: viewer.id } },
      });
      if (previous?.status === 'REMOVED') {
        fail({
          status: 403,
          code: 'REMOVED',
          message: 'The host removed you from this pool.',
        });
      }
      const problem = joinViolation({
        pool: current,
        activeMembers: current.members,
        userId: viewer.id,
        userVerified: viewer.verificationStatus === 'VERIFIED',
        pledgeMwk,
        now,
      });
      if (problem) fail(problem);
      const invite = await tx.poolInvite.findUnique({
        where: { poolId_userId: { poolId, userId: viewer.id } },
      });
      const { route, violation } = joinRoute({
        invited: invite?.status === 'PENDING',
        linkMatches: !!shareCode && shareCode === current.shareCode,
        publicSpots: current.publicSpots,
        deckJoined: current.members.filter((m) => m.joinedVia === 'DECK')
          .length,
      });
      if (violation) fail(violation);
      if (current.party && !current.party.openToJoin) {
        const atParty = await tx.partyMember.findUnique({
          where: {
            partyId_userId: { partyId: current.party.id, userId: viewer.id },
          },
        });
        if (atParty?.status !== 'ACTIVE') {
          fail({
            status: 403,
            code: 'PARTY_CLOSED',
            message: "This party isn't open to new people.",
          });
        }
      }

      await tx.poolMember.upsert({
        where: { poolId_userId: { poolId, userId: viewer.id } },
        create: { poolId, userId: viewer.id, pledgeMwk, joinedVia: route },
        update: {
          status: 'ACTIVE',
          joinedVia: route,
          pledgeMwk,
          leftAt: null,
          leftLate: false,
          joinedAt: now,
        },
      });
      if (invite?.status === 'PENDING') {
        await tx.poolInvite.update({
          where: { poolId_userId: { poolId, userId: viewer.id } },
          data: { status: 'ACCEPTED' },
        });
      }
      if (current.partyId) {
        await tx.partyMember.upsert({
          where: {
            partyId_userId: { partyId: current.partyId, userId: viewer.id },
          },
          create: { partyId: current.partyId, userId: viewer.id },
          update: { status: 'ACTIVE', leftAt: null },
        });
      }
      return this.settle(tx, poolId);
    });
    await this.syncChat(pool);
    const pledged = pledgedTotal(pool.members);
    await this.notifier.send(
      [pool.hostId].filter((id) => id !== viewer.id),
      {
        type: 'POOL_JOINED',
        title: `${viewer.name} joined your ${pool.drinkName} pool`,
        body: `${pledged.toLocaleString('en-US')} of ${pool.priceMwk.toLocaleString('en-US')} MWK pledged`,
        poolId,
      },
    );
    await this.notifyIfFunded(pool);
    return toPoolDetail(pool, viewer);
  }

  async changePledge(
    viewer: User,
    poolId: string,
    pledgeMwk: number,
    now = new Date(),
  ) {
    const pool = await this.prisma.$transaction(async (tx) => {
      const current = await this.load(tx, poolId);
      const mine = this.requireMember(current, viewer);
      const problem = pledgeChangeViolation({
        pool: current,
        member: mine,
        otherMembersPledged: pledgedTotal(current.members) - mine.pledgeMwk,
        newPledgeMwk: pledgeMwk,
        now,
      });
      if (problem) fail(problem);
      await tx.poolMember.update({
        where: { poolId_userId: { poolId, userId: viewer.id } },
        data: { pledgeMwk },
      });
      return this.settle(tx, poolId);
    });
    await this.notifyIfFunded(pool);
    return toPoolDetail(pool, viewer);
  }

  async leave(viewer: User, poolId: string, now = new Date()) {
    const pool = await this.prisma.$transaction(async (tx) => {
      const current = await this.load(tx, poolId);
      const outcome = leaveOutcome({
        pool: current,
        member: this.requireMember(current, viewer),
        now,
      });
      if (outcome.violation) fail(outcome.violation);
      await tx.poolMember.update({
        where: { poolId_userId: { poolId, userId: viewer.id } },
        data: { status: 'LEFT', leftAt: now, leftLate: outcome.late },
      });
      return this.settle(tx, poolId);
    });
    await this.syncChat(pool);
    return toPoolCard(pool, viewer);
  }

  async removeMember(
    viewer: User,
    poolId: string,
    targetUserId: string,
    now = new Date(),
  ) {
    const pool = await this.prisma.$transaction(async (tx) => {
      const current = await this.load(tx, poolId);
      const problem = removeViolation({
        actor: current.members.find((m) => m.userId === viewer.id),
        target: current.members.find((m) => m.userId === targetUserId),
        pool: current,
        now,
      });
      if (problem) fail(problem);
      await tx.poolMember.update({
        where: { poolId_userId: { poolId, userId: targetUserId } },
        data: { status: 'REMOVED', leftAt: now },
      });
      return this.settle(tx, poolId);
    });
    await this.syncChat(pool);
    await this.notifier.send([targetUserId], {
      type: 'POOL_REMOVED',
      title: `You're no longer in the ${pool.drinkName} pool`,
      body: 'The host took you off this one. Plenty more in the deck.',
      poolId,
    });
    return toPoolDetail(pool, viewer);
  }

  async stop(viewer: User, poolId: string, input: StopInput, now = new Date()) {
    const current = await this.load(this.prisma, poolId);
    const problem = stopViolation({
      actor: current.members.find((m) => m.userId === viewer.id),
      pool: current,
    });
    if (problem) fail(problem);
    if (current.status === 'LIVE' && current.partyId) {
      fail({
        status: 409,
        code: 'USE_END_PARTY',
        message: 'This is a live party now. End the party instead.',
      });
    }
    const pool = await this.prisma.pool.update({
      where: { id: poolId },
      data: {
        status: 'STOPPED',
        stopReason: input.reason ?? null,
        stoppedAt: now,
      },
      include: poolInclude,
    });
    await this.syncChat(pool);
    await this.notifier.send(
      pool.members.map((m) => m.userId).filter((id) => id !== viewer.id),
      {
        type: 'POOL_STOPPED',
        title: `${viewer.name} stopped the ${pool.drinkName} pool`,
        body:
          STOP_REASON_TEXT[input.reason ?? 'SOMETHING_CAME_UP'] +
          ' No money changed hands.',
        poolId,
      },
    );
    return toPoolDetail(pool, viewer);
  }

  /** Swipe left: hide it for a few hours. */
  async skip(viewer: User, poolId: string, now = new Date()) {
    await this.load(this.prisma, poolId);
    await this.prisma.poolSkip.upsert({
      where: { poolId_userId: { poolId, userId: viewer.id } },
      create: { poolId, userId: viewer.id, skippedAt: now },
      update: { skippedAt: now },
    });
  }

  /** "My pools": live parties, what's coming up, what you host, and the recent past. */
  async mine(viewer: User) {
    const pools = await this.prisma.pool.findMany({
      where: { members: { some: { userId: viewer.id, status: 'ACTIVE' } } },
      include: poolInclude,
      orderBy: { meetupAt: 'asc' },
      take: 100,
    });
    const cards = pools.map((pool) => ({
      pool,
      card: toPoolCard(pool, viewer),
    }));
    const isClosed = (p: PoolWithEverything) => CLOSED.includes(p.status);
    return {
      live: cards
        .filter(({ pool }) => pool.status === 'LIVE')
        .map((c) => c.card),
      upcoming: cards
        .filter(
          ({ pool }) => pool.status === 'OPEN' || pool.status === 'FUNDED',
        )
        .map((c) => c.card),
      hosting: cards
        .filter(({ pool }) => pool.hostId === viewer.id && !isClosed(pool))
        .map((c) => c.card),
      past: cards
        .filter(({ pool }) => isClosed(pool))
        .reverse()
        .slice(0, 20)
        .map((c) => c.card),
    };
  }

  /** Host/co-host invites friends. Invited people skip the deck limit. */
  async invite(viewer: User, poolId: string, userIds: string[]) {
    const pool = await this.load(this.prisma, poolId);
    const memberIds = new Set(pool.members.map((m) => m.userId));
    const fresh = [...new Set(userIds)].filter(
      (id) => !memberIds.has(id) && id !== viewer.id,
    );
    const problem = inviteViolation({
      actorRole: pool.members.find((m) => m.userId === viewer.id)?.role,
      poolStatus: pool.status,
      notFriends: await this.friends.notFriends(viewer.id, fresh),
    });
    if (problem) fail(problem);
    await this.prisma.$transaction(
      fresh.map((userId) =>
        this.prisma.poolInvite.upsert({
          where: { poolId_userId: { poolId, userId } },
          create: { poolId, userId, invitedById: viewer.id },
          update: { status: 'PENDING', invitedById: viewer.id },
        }),
      ),
    );
    await this.notifyInvited(viewer, pool, fresh);
    return this.get(viewer, poolId);
  }

  async declineInvite(viewer: User, poolId: string) {
    const result = await this.prisma.poolInvite.updateMany({
      where: { poolId, userId: viewer.id, status: 'PENDING' },
      data: { status: 'DECLINED' },
    });
    if (result.count === 0) {
      fail({
        status: 409,
        code: 'NO_INVITE',
        message: "You don't have an invite to this pool.",
      });
    }
  }

  /** Pools friends have invited you to that you can still join. */
  async myInvites(viewer: User, now = new Date()) {
    const invites = await this.prisma.poolInvite.findMany({
      where: {
        userId: viewer.id,
        status: 'PENDING',
        pool: { status: 'OPEN', meetupAt: { gt: now } },
      },
      include: {
        invitedBy: { select: { id: true, name: true, photoUrl: true } },
        pool: { include: poolInclude },
      },
      orderBy: { createdAt: 'desc' },
    });
    return invites.map((invite) => ({
      invitedBy: invite.invitedBy,
      invitedAt: invite.createdAt,
      pool: toPoolCard(invite.pool, viewer),
    }));
  }

  /** The pool's share code, for building the link. Members only. */
  async shareCode(viewer: User, poolId: string) {
    const pool = await this.load(this.prisma, poolId);
    if (!pool.members.some((m) => m.userId === viewer.id)) {
      fail({
        status: 403,
        code: 'NOT_A_MEMBER',
        message: 'Only people in the pool can share it.',
      });
    }
    if (pool.shareCode) return { pool, code: pool.shareCode };
    // Pools made before share links existed get a code the first time someone shares.
    const updated = await this.prisma.pool.update({
      where: { id: poolId },
      data: { shareCode: newShareCode() },
      include: poolInclude,
    });
    return { pool: updated, code: updated.shareCode! };
  }

  /** Opening a share link in the app. */
  async byCode(viewer: User, code: string) {
    const pool = await this.prisma.pool.findUnique({
      where: { shareCode: code },
    });
    if (!pool) throw poolNotFound();
    return { ...(await this.get(viewer, pool.id)), shareCode: code };
  }

  /** Public link preview: no names, no exact places beyond the venues. */
  async preview(code: string) {
    const pool = await this.prisma.pool.findUnique({
      where: { shareCode: code },
      include: poolInclude,
    });
    if (!pool) throw poolNotFound();
    const pledged = pool.members.reduce((sum, m) => sum + m.pledgeMwk, 0);
    return {
      code,
      status: pool.status,
      drink: {
        name: pool.drinkName,
        category: pool.category,
        sizeMl: pool.sizeMl,
      },
      priceMwk: pool.priceMwk,
      percentFull: Math.min(100, Math.round((pledged / pool.priceMwk) * 100)),
      meetupAt: pool.meetupAt,
      buyAt: pool.buyAt.name,
      meetAt: pool.meetAtPrivate
        ? null
        : (pool.meetAt?.name ?? pool.buyAt.name),
      spotsLeft: Math.max(0, pool.maxPeople - pool.members.length),
    };
  }

  /** Invite list from explicit friends plus, optionally, a whole crew you're in. */
  private async resolveInvitees(
    host: User,
    invite: CreatePoolInput['invite'],
  ): Promise<string[]> {
    if (!invite) return [];
    const ids = new Set(invite.userIds ?? []);
    if (invite.crewId) {
      const crew = await this.prisma.crew.findFirst({
        where: { id: invite.crewId, members: { some: { userId: host.id } } },
        include: { members: true },
      });
      if (!crew) {
        throw new NotFoundException({
          code: 'CREW_NOT_FOUND',
          message: "You're not in that crew.",
        });
      }
      crew.members.forEach((m) => ids.add(m.userId));
    }
    ids.delete(host.id);
    const notFriends = await this.friends.notFriends(host.id, [...ids]);
    if (notFriends.length > 0) {
      fail({
        status: 403,
        code: 'NOT_FRIENDS',
        message: 'You can only invite people you have been out with.',
      });
    }
    return [...ids];
  }

  private async notifyInvited(
    host: User,
    pool: { id: string; drinkName: string; meetupAt: Date },
    userIds: string[],
    now = new Date(),
  ) {
    await this.notifier.send(userIds, {
      type: 'POOL_INVITE',
      title: `${host.name} invited you: ${pool.drinkName}`,
      body: `${formatWhen(pool.meetupAt, now)}. Tap to chip in.`,
      poolId: pool.id,
    });
  }

  /** "Glass full!" once per pool, the first time pledges cover the price. */
  private async notifyIfFunded(pool: PoolWithEverything) {
    if (pool.status !== 'FUNDED') return;
    const already = await this.prisma.notification.count({
      where: { poolId: pool.id, type: 'POOL_FUNDED' },
    });
    if (already > 0) return;
    await this.notifier.send(
      pool.members.map((m) => m.userId),
      {
        type: 'POOL_FUNDED',
        title: 'Glass full!',
        body: `${pool.drinkName} is happening. Meet at ${pool.buyAt.name}.`,
        poolId: pool.id,
      },
    );
  }

  /** Blocked people never see each other's pools: answer as if it didn't exist. */
  private async hideIfBlocked(
    viewer: User,
    hostId: string,
    db: Tx | PrismaService = this.prisma,
  ) {
    if (hostId === viewer.id) return;
    const blocked = await db.block.count({
      where: {
        OR: [
          { blockerId: viewer.id, blockedId: hostId },
          { blockerId: hostId, blockedId: viewer.id },
        ],
      },
    });
    if (blocked > 0) throw poolNotFound();
  }

  /** Loads a pool with host, venues and active members, or 404s. */
  async load(
    db: Tx | PrismaService,
    poolId: string,
  ): Promise<PoolWithEverything> {
    const pool = await db.pool.findUnique({
      where: { id: poolId },
      include: poolInclude,
    });
    if (!pool) throw poolNotFound();
    return pool;
  }

  private requireMember(pool: PoolWithEverything, viewer: User) {
    const mine = pool.members.find((m) => m.userId === viewer.id);
    if (!mine) {
      fail({
        status: 409,
        code: 'NOT_A_MEMBER',
        message: "You're not in this pool.",
      });
    }
    return mine;
  }

  /**
   * After any change to members or pledges: re-check limits inside the same
   * transaction (two people racing for the last spot can't both win), then
   * flip OPEN/FUNDED to match the money.
   */
  private async settle(tx: Tx, poolId: string): Promise<PoolWithEverything> {
    const pool = await this.load(tx, poolId);
    const pledged = pledgedTotal(pool.members);
    if (pool.members.length > pool.maxPeople) {
      fail({
        status: 409,
        code: 'POOL_FULL',
        message: 'Someone took the last spot just now.',
      });
    }
    if (pledged > pool.priceMwk) {
      fail({
        status: 409,
        code: 'PLEDGE_TOO_HIGH',
        message: 'The glass filled up just now.',
      });
    }
    const status = statusForPledges(pool.status, pledged, pool.priceMwk);
    if (status === pool.status) return pool;
    return tx.pool.update({
      where: { id: poolId },
      data: { status },
      include: poolInclude,
    });
  }

  private async syncChat(pool: PoolWithEverything): Promise<void> {
    await this.chat.syncPool(pool.id);
  }
}

function deckSpots(pool: PoolWithEverything): number {
  return deckSpotsLeft({
    publicSpots: pool.publicSpots,
    deckJoined: pool.members.filter((m) => m.joinedVia === 'DECK').length,
    spotsLeft: Math.max(0, pool.maxPeople - pool.members.length),
  });
}

const STOP_REASON_TEXT: Record<string, string> = {
  PLANS_CHANGED: 'Plans changed.',
  NOT_ENOUGH_PEOPLE: 'Not enough people this time.',
  VENUE_CLOSED: 'The venue is closed.',
  SOMETHING_CAME_UP: 'Something came up.',
};
