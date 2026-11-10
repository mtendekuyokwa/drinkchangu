import type { Prisma, User } from '../generated/prisma/client.js';
import { freeToLeaveUntil, percentFull, pledgedTotal } from './pool.rules.js';
import { crewAverage, rating } from '../reputation/reputation.rules.js';
import { deckSpotsLeft } from '../crews/social.rules.js';
import type { ReputationMap } from '../reputation/reputation.service.js';

const NO_RATING = rating(0, 0);

const person = {
  select: {
    id: true,
    name: true,
    photoUrl: true,
    verificationStatus: true,
    firebaseUid: true,
  },
} as const;

/** Everything a pool card or detail screen needs, in one query. */
export const poolInclude = {
  host: person,
  buyAt: true,
  meetAt: true,
  party: { select: { id: true, openToJoin: true, endedAt: true } },
  members: {
    where: { status: 'ACTIVE' },
    include: { user: person },
    orderBy: { joinedAt: 'asc' },
  },
} as const satisfies Prisma.PoolInclude;

export type PoolWithEverything = Prisma.PoolGetPayload<{
  include: typeof poolInclude;
}>;

const isVerified = (u: { verificationStatus: string }) =>
  u.verificationStatus === 'VERIFIED';

const place = (venue: {
  id: string;
  name: string;
  type: string;
  area: string | null;
}) => ({
  id: venue.id,
  name: venue.name,
  type: venue.type,
  area: venue.area,
});

/** The swipe-deck card. Never includes a private address. */
export function toPoolCard(
  pool: PoolWithEverything,
  viewer: User,
  distanceKm?: number,
  reputation?: ReputationMap,
) {
  const pledged = pledgedTotal(pool.members);
  const ratingOf = (id: string) => reputation?.get(id)?.rating ?? NO_RATING;
  return {
    id: pool.id,
    status: pool.status,
    drink: {
      name: pool.drinkName,
      category: pool.category,
      sizeMl: pool.sizeMl,
    },
    priceMwk: pool.priceMwk,
    /** Set for party rounds: show the LIVE PARTY tag. */
    party: pool.party
      ? {
          id: pool.party.id,
          roundNumber: pool.roundNumber,
          live: pool.party.endedAt === null,
        }
      : null,
    pledgedMwk: pledged,
    percentFull: percentFull(pledged, pool.priceMwk),
    meetupAt: pool.meetupAt,
    verifiedOnly: pool.verifiedOnly,
    /** Show "Get verified to join" instead of the join button. */
    locked: pool.verifiedOnly && !isVerified(viewer),
    buyAt: place(pool.buyAt),
    meetAt: pool.meetAtPrivate
      ? { kind: 'private' as const }
      : pool.meetAt
        ? { kind: 'venue' as const, ...place(pool.meetAt) }
        : { kind: 'venue' as const, ...place(pool.buyAt) },
    distanceKm:
      distanceKm === undefined ? undefined : Math.round(distanceKm * 10) / 10,
    people: {
      count: pool.members.length,
      max: pool.maxPeople,
      spotsLeft: Math.max(0, pool.maxPeople - pool.members.length),
      /** Spots someone from the deck can still take (the rest are for friends). */
      deckSpotsLeft: deckSpotsLeft({
        publicSpots: pool.publicSpots,
        deckJoined: pool.members.filter((m) => m.joinedVia === 'DECK').length,
        spotsLeft: Math.max(0, pool.maxPeople - pool.members.length),
      }),
      friendsOnly: pool.publicSpots === 0,
      verifiedCount: pool.members.filter((m) => isVerified(m.user)).length,
    },
    host: {
      id: pool.host.id,
      name: pool.host.name,
      photoUrl: pool.host.photoUrl,
      verified: isVerified(pool.host),
      rating: ratingOf(pool.host.id),
    },
    /** "crew ★ 4.8", or null until enough people have ratings. */
    crewRating: reputation
      ? crewAverage(pool.members.map((m) => ratingOf(m.userId)))
      : null,
    crew: pool.members.slice(0, 4).map((m) => ({
      id: m.user.id,
      name: m.user.name,
      photoUrl: m.user.photoUrl,
      verified: isVerified(m.user),
    })),
  };
}

/** The pool details screen. Members also see the private address and their own status. */
export function toPoolDetail(
  pool: PoolWithEverything,
  viewer: User,
  reputation?: ReputationMap,
) {
  const mine = pool.members.find((m) => m.userId === viewer.id);
  return {
    ...toPoolCard(pool, viewer, undefined, reputation),
    privateAddress:
      mine && pool.meetAtPrivate ? pool.privateAddress : undefined,
    stopReason: pool.stopReason,
    members: pool.members.map((m) => ({
      id: m.user.id,
      name: m.user.name,
      photoUrl: m.user.photoUrl,
      verified: isVerified(m.user),
      role: m.role,
      pledgeMwk: m.pledgeMwk,
      paid: m.paidAt !== null,
      rating: reputation?.get(m.userId)?.rating ?? NO_RATING,
      reliability: reputation?.get(m.userId)?.reliability ?? {
        showed: 0,
        total: 0,
      },
    })),
    me: mine
      ? {
          role: mine.role,
          pledgeMwk: mine.pledgeMwk,
          freeToLeaveUntil: freeToLeaveUntil(pool.meetupAt),
        }
      : null,
  };
}
