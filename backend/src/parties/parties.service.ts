import { Injectable, Logger, NotFoundException } from '@nestjs/common';
import { PrismaService, type Tx } from '../prisma/prisma.service.js';
import type { Prisma, User } from '../generated/prisma/client.js';
import type { PoolStatus } from '../generated/prisma/enums.js';
import { fail } from '../common/violation.js';
import { ChatMembership } from '../chat/chat-membership.service.js';
import { Notifier } from '../notifications/notifier.service.js';
import { formatWhen } from '../notifications/notification.rules.js';
import { PoolsService } from '../pools/pools.service.js';
import { poolInclude, toPoolCard } from '../pools/pools.mapper.js';
import { statusForPledges } from '../pools/pool.rules.js';
import {
  AUTO_END_AFTER_MS,
  cohostViolation,
  hostOnlyViolation,
  reviewRoundViolation,
  roundStatusFor,
  roundViolation,
  startViolation,
} from './party.rules.js';
import type { RoundInput, UpdatePartyInput } from './parties.schemas.js';

const OVER: PoolStatus[] = ['STOPPED', 'ENDED'];
const DEFAULT_ROUND_LEAD_MS = 20 * 60 * 1000;

const partyInclude = {
  members: {
    where: { status: 'ACTIVE' },
    include: {
      user: {
        select: {
          id: true,
          name: true,
          photoUrl: true,
          verificationStatus: true,
        },
      },
    },
    orderBy: { joinedAt: 'asc' },
  },
  rounds: { include: poolInclude, orderBy: { roundNumber: 'asc' } },
  originPool: { include: { meetAt: true, buyAt: true } },
} as const satisfies Prisma.PartyInclude;
type PartyWithEverything = Prisma.PartyGetPayload<{
  include: typeof partyInclude;
}>;

const partyNotFound = () =>
  new NotFoundException({
    code: 'PARTY_NOT_FOUND',
    message: 'That party is gone.',
  });

@Injectable()
export class PartiesService {
  private readonly logger = new Logger(PartiesService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly pools: PoolsService,
    private readonly chat: ChatMembership,
    private readonly notifier: Notifier,
  ) {}

  /** The host taps "We're here, start the party" (up to 2 hours early). */
  async start(viewer: User, poolId: string, now = new Date()) {
    const pool = await this.pools.load(this.prisma, poolId);
    const problem = startViolation({
      actorRole: pool.members.find((m) => m.userId === viewer.id)?.role,
      pool,
      now,
    });
    if (problem) fail(problem);
    const partyId = await this.prisma.$transaction((tx) =>
      this.goLive(tx, poolId, now),
    );
    await this.chat.syncParty(partyId);
    return this.detail(viewer, partyId);
  }

  /**
   * Scheduled job: start every pool whose meetup time has come (funded or not,
   * per the spec) and mark due rounds as live. Each pool is its own transaction
   * so one bad row can't block the rest.
   */
  async goLiveDue(now = new Date()) {
    const due = await this.prisma.pool.findMany({
      where: { status: { in: ['OPEN', 'FUNDED'] }, meetupAt: { lte: now } },
      select: { id: true, partyId: true },
      take: 200,
    });
    let parties = 0;
    let rounds = 0;
    for (const pool of due) {
      try {
        if (pool.partyId) {
          await this.prisma.pool.update({
            where: { id: pool.id },
            data: { status: 'LIVE' },
          });
          rounds += 1;
        } else {
          const partyId = await this.prisma.$transaction((tx) =>
            this.goLive(tx, pool.id, now),
          );
          await this.chat.syncParty(partyId);
          parties += 1;
        }
      } catch (error) {
        this.logger.error(`Could not start pool ${pool.id}`, error as Error);
      }
    }
    return { parties, rounds };
  }

  /** Scheduled job: close parties nobody ended. */
  async endStale(now = new Date()) {
    const stale = await this.prisma.party.findMany({
      where: {
        endedAt: null,
        startedAt: { lte: new Date(now.getTime() - AUTO_END_AFTER_MS) },
      },
      select: { id: true },
    });
    for (const party of stale) await this.endParty(party.id, now);
    return { ended: stale.length };
  }

  async detail(viewer: User, partyId: string) {
    return toPartyDetail(await this.load(partyId), viewer);
  }

  /** Host only: "open to join" and the co-host. */
  async update(viewer: User, partyId: string, input: UpdatePartyInput) {
    const party = await this.load(partyId);
    const actorRole = roleIn(party, viewer);
    const partyEnded = party.endedAt !== null;

    if (input.cohostUserId) {
      const candidate = party.members.find(
        (m) => m.userId === input.cohostUserId,
      );
      const problem = cohostViolation({ actorRole, partyEnded, candidate });
      if (problem) fail(problem);
      await this.prisma.$transaction([
        this.prisma.partyMember.updateMany({
          where: { partyId, role: 'COHOST' },
          data: { role: 'MEMBER' },
        }),
        this.prisma.partyMember.update({
          where: { partyId_userId: { partyId, userId: input.cohostUserId } },
          data: { role: 'COHOST' },
        }),
      ]);
    }
    if (input.openToJoin !== undefined) {
      const problem = hostOnlyViolation({ actorRole, partyEnded });
      if (problem) fail(problem);
      await this.prisma.party.update({
        where: { id: partyId },
        data: { openToJoin: input.openToJoin },
      });
    }
    return this.detail(viewer, partyId);
  }

  /** Hosts post a round; anyone else suggests one for the host to confirm. */
  async addRound(
    viewer: User,
    partyId: string,
    input: RoundInput,
    now = new Date(),
  ) {
    const party = await this.load(partyId);
    const actorRole = roleIn(party, viewer);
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
    const meetupAt =
      input.meetupAt ?? new Date(now.getTime() + DEFAULT_ROUND_LEAD_MS);
    const problem = roundViolation({
      actorRole,
      partyEnded: party.endedAt !== null,
      meetupAt,
      maxPeople: input.maxPeople,
      pledgeMwk: input.pledgeMwk,
      priceMwk: price.priceMwk,
      now,
    });
    if (problem) fail(problem);

    const status = roundStatusFor(actorRole!);
    const origin = party.originPool;
    const nextNumber =
      Math.max(0, ...party.rounds.map((r) => r.roundNumber ?? 0)) + 1;
    const round = await this.prisma.pool.create({
      data: {
        hostId: viewer.id,
        partyId,
        roundNumber: nextNumber,
        proposedById: status === 'PROPOSED' ? viewer.id : null,
        status:
          status === 'OPEN'
            ? statusForPledges('OPEN', input.pledgeMwk, price.priceMwk)
            : status,
        venuePriceId: price.id,
        drinkName: price.drinkName,
        category: price.category,
        sizeMl: price.sizeMl,
        priceMwk: price.priceMwk,
        buyAtVenueId: price.venueId,
        meetAtVenueId: party.venueId,
        meetAtPrivate: origin.meetAtPrivate,
        privateAddress: origin.privateAddress,
        meetupAt,
        maxPeople: input.maxPeople,
        verifiedOnly: origin.verifiedOnly,
        // Rounds are found in the deck by where the party is.
        lat: origin.meetAt?.lat ?? origin.lat,
        lng: origin.meetAt?.lng ?? origin.lng,
        members: {
          create: {
            userId: viewer.id,
            role: 'HOST',
            pledgeMwk: input.pledgeMwk,
          },
        },
      },
    });
    if (status === 'PROPOSED') {
      await this.notifier.send(
        party.members
          .filter((m) => m.role === 'HOST' || m.role === 'COHOST')
          .map((m) => m.userId),
        {
          type: 'ROUND_SUGGESTED',
          title: `${viewer.name} suggested round ${nextNumber}: ${round.drinkName}`,
          body: 'Confirm it to put it out to everyone.',
          poolId: round.id,
          partyId,
        },
      );
    } else {
      await this.announceRound(party, round, viewer.id, now);
    }
    return this.detail(viewer, partyId);
  }

  async confirmRound(viewer: User, partyId: string, poolId: string) {
    const party = await this.load(partyId);
    const round = party.rounds.find((r) => r.id === poolId);
    const problem = reviewRoundViolation({
      actorRole: roleIn(party, viewer),
      round,
    });
    if (problem) fail(problem);
    const pledged = round!.members.reduce((sum, m) => sum + m.pledgeMwk, 0);
    await this.prisma.pool.update({
      where: { id: poolId },
      data: { status: statusForPledges('OPEN', pledged, round!.priceMwk) },
    });
    await this.announceRound(party, round!, viewer.id, new Date());
    return this.detail(viewer, partyId);
  }

  async declineRound(viewer: User, partyId: string, poolId: string) {
    const party = await this.load(partyId);
    const problem = reviewRoundViolation({
      actorRole: roleIn(party, viewer),
      round: party.rounds.find((r) => r.id === poolId),
    });
    if (problem) fail(problem);
    await this.prisma.pool.delete({ where: { id: poolId } });
    return this.detail(viewer, partyId);
  }

  /** "End now": instant, host only. */
  async end(viewer: User, partyId: string, now = new Date()) {
    const party = await this.load(partyId);
    const problem = hostOnlyViolation({
      actorRole: roleIn(party, viewer),
      partyEnded: party.endedAt !== null,
    });
    if (problem) fail(problem);
    await this.endParty(partyId, now);
    return this.detail(viewer, partyId);
  }

  async leave(viewer: User, partyId: string, now = new Date()) {
    const party = await this.load(partyId);
    const role = roleIn(party, viewer);
    if (!role)
      fail({
        status: 409,
        code: 'NOT_AT_PARTY',
        message: "You're not at this party.",
      });
    if (role === 'HOST') {
      fail({
        status: 409,
        code: 'HOST_CANNOT_LEAVE',
        message: 'Hosts end the party instead of leaving.',
      });
    }
    await this.prisma.partyMember.update({
      where: { partyId_userId: { partyId, userId: viewer.id } },
      data: { status: 'LEFT', leftAt: now, role: 'MEMBER' },
    });
    await this.chat.syncParty(partyId);
  }

  /** Turns a pool into a party: round 1, everyone in the pool joins the party. */
  private async goLive(tx: Tx, poolId: string, now: Date): Promise<string> {
    const pool = await tx.pool.findUniqueOrThrow({
      where: { id: poolId },
      include: { members: { where: { status: 'ACTIVE' } } },
    });
    const party = await tx.party.create({
      data: {
        originPoolId: pool.id,
        hostId: pool.hostId,
        venueId: pool.meetAtPrivate
          ? null
          : (pool.meetAtVenueId ?? pool.buyAtVenueId),
        startedAt: now,
        members: {
          create: pool.members.map((m) => ({
            userId: m.userId,
            role: m.role === 'HOST' ? 'HOST' : 'MEMBER',
          })),
        },
      },
    });
    await tx.pool.update({
      where: { id: pool.id },
      data: { status: 'LIVE', partyId: party.id, roundNumber: 1 },
    });
    return party.id;
  }

  private async endParty(partyId: string, now: Date) {
    await this.prisma.$transaction([
      this.prisma.party.update({
        where: { id: partyId },
        data: { endedAt: now },
      }),
      this.prisma.pool.updateMany({
        where: { partyId, status: { notIn: OVER } },
        data: { status: 'ENDED' },
      }),
    ]);
    await this.chat.syncParty(partyId);
    // "How was the crew?" for everyone who was there.
    const party = await this.prisma.party.findUnique({
      where: { id: partyId },
      include: { members: { where: { status: 'ACTIVE' } } },
    });
    if (!party) return;
    await this.prisma.pool.updateMany({
      where: { partyId },
      data: { checkinPromptSentAt: now },
    });
    await this.notifier.send(
      party.members.map((m) => m.userId),
      {
        type: 'CHECKIN_PROMPT',
        title: 'How was the crew?',
        body: 'Say who came and rate them. It takes a minute.',
        poolId: party.originPoolId,
        partyId,
      },
    );
  }

  /** "Round 2 is Carlsberg at 9:30" to everyone at the party except whoever posted it. */
  private async announceRound(
    party: PartyWithEverything,
    round: {
      id: string;
      drinkName: string;
      roundNumber: number | null;
      meetupAt: Date;
    },
    exceptUserId: string,
    now: Date,
  ) {
    await this.notifier.send(
      party.members.map((m) => m.userId).filter((id) => id !== exceptUserId),
      {
        type: 'ROUND_POSTED',
        title: `Round ${round.roundNumber}: ${round.drinkName}`,
        body: `${formatWhen(round.meetupAt, now)}. Chip in from the party screen.`,
        poolId: round.id,
        partyId: party.id,
      },
    );
  }

  private async load(partyId: string): Promise<PartyWithEverything> {
    const party = await this.prisma.party.findUnique({
      where: { id: partyId },
      include: partyInclude,
    });
    if (!party) throw partyNotFound();
    return party;
  }
}

function roleIn(party: PartyWithEverything, viewer: User) {
  return party.members.find((m) => m.userId === viewer.id)?.role;
}

function toPartyDetail(party: PartyWithEverything, viewer: User) {
  const venue =
    party.originPool.meetAt ??
    (party.originPool.meetAtPrivate ? null : party.originPool.buyAt);
  const mine = party.members.find((m) => m.userId === viewer.id);
  const rounds = party.rounds
    // Suggested rounds are only shown to the people who can act on them, and the suggester.
    .filter(
      (r) =>
        r.status !== 'PROPOSED' ||
        mine?.role === 'HOST' ||
        mine?.role === 'COHOST' ||
        r.proposedById === viewer.id,
    )
    .map((r) => ({
      ...toPoolCard(r, viewer),
      roundNumber: r.roundNumber,
      proposedById: r.proposedById,
    }));
  return {
    id: party.id,
    startedAt: party.startedAt,
    endedAt: party.endedAt,
    live: party.endedAt === null,
    openToJoin: party.openToJoin,
    venue: venue
      ? { id: venue.id, name: venue.name, type: venue.type, area: venue.area }
      : null,
    privateAddress:
      mine && party.originPool.meetAtPrivate
        ? party.originPool.privateAddress
        : undefined,
    hereCount: party.members.length,
    members: party.members.map((m) => ({
      id: m.user.id,
      name: m.user.name,
      photoUrl: m.user.photoUrl,
      verified: m.user.verificationStatus === 'VERIFIED',
      role: m.role,
    })),
    rounds,
    me: mine ? { role: mine.role } : null,
  };
}
