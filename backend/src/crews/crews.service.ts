import {
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import type { Prisma, User } from '../generated/prisma/client.js';
import { fail } from '../common/violation.js';
import { FriendsService } from '../friends/friends.service.js';
import { ReputationService } from '../reputation/reputation.service.js';
import { crewAverage, HAPPENED } from '../reputation/reputation.rules.js';
import { crewSizeViolation, everyoneRatedEachOther } from './social.rules.js';
import type {
  CreateCrewInput,
  SaveCrewInput,
  UpdateCrewInput,
} from './crews.schemas.js';

const crewInclude = {
  members: {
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
} as const satisfies Prisma.CrewInclude;
type CrewWithMembers = Prisma.CrewGetPayload<{ include: typeof crewInclude }>;

const crewNotFound = () =>
  new NotFoundException({
    code: 'CREW_NOT_FOUND',
    message: "That crew is gone, or you're not in it.",
  });

@Injectable()
export class CrewsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly friends: FriendsService,
    private readonly reputation: ReputationService,
  ) {}

  /** "Your crews": members, the crew's average rating and when you last went out together. */
  async mine(viewer: User) {
    const crews = await this.prisma.crew.findMany({
      where: { members: { some: { userId: viewer.id } } },
      include: crewInclude,
      orderBy: { createdAt: 'desc' },
    });
    const reputation = await this.reputation.summaries(
      crews.flatMap((c) => c.members.map((m) => m.userId)),
    );
    return Promise.all(
      crews.map(async (crew) => ({
        ...toCrew(crew, viewer),
        rating: crewAverage(
          crew.members.map(
            (m) =>
              reputation.get(m.userId)?.rating ?? { average: null, count: 0 },
          ),
        ),
        lastOutAt: await this.lastOutTogether(viewer.id, crew),
      })),
    );
  }

  async create(viewer: User, input: CreateCrewInput) {
    const memberIds = [...new Set(input.memberIds)].filter(
      (id) => id !== viewer.id,
    );
    const sizeProblem = crewSizeViolation(memberIds.length + 1);
    if (sizeProblem) fail(sizeProblem);
    await this.requireFriends(viewer, memberIds);
    const crew = await this.prisma.crew.create({
      data: {
        name: input.name,
        ownerId: viewer.id,
        members: {
          create: [viewer.id, ...memberIds].map((userId) => ({ userId })),
        },
      },
      include: crewInclude,
    });
    return toCrew(crew, viewer);
  }

  async update(viewer: User, crewId: string, input: UpdateCrewInput) {
    const crew = await this.owned(viewer, crewId);
    const current = new Set(crew.members.map((m) => m.userId));
    const add = (input.addMemberIds ?? []).filter((id) => !current.has(id));
    const remove = (input.removeMemberIds ?? []).filter(
      (id) => id !== viewer.id && current.has(id),
    );
    const sizeProblem = crewSizeViolation(
      current.size + add.length - remove.length,
    );
    if (sizeProblem) fail(sizeProblem);
    await this.requireFriends(viewer, add);

    await this.prisma.$transaction([
      ...(input.name
        ? [
            this.prisma.crew.update({
              where: { id: crewId },
              data: { name: input.name },
            }),
          ]
        : []),
      this.prisma.crewMember.createMany({
        data: add.map((userId) => ({ crewId, userId })),
      }),
      this.prisma.crewMember.deleteMany({
        where: { crewId, userId: { in: remove } },
      }),
    ]);
    return toCrew(await this.load(crewId), viewer);
  }

  async remove(viewer: User, crewId: string) {
    await this.owned(viewer, crewId);
    await this.prisma.crew.delete({ where: { id: crewId } });
  }

  async leave(viewer: User, crewId: string) {
    const crew = await this.load(crewId);
    if (!crew.members.some((m) => m.userId === viewer.id)) throw crewNotFound();
    if (crew.ownerId === viewer.id) {
      fail({
        status: 409,
        code: 'OWNER_CANNOT_LEAVE',
        message: 'Delete the crew instead.',
      });
    }
    await this.prisma.crewMember.delete({
      where: { crewId_userId: { crewId, userId: viewer.id } },
    });
  }

  /**
   * "Drink again with this crew?": offered when everyone who came rated each
   * other 4 stars or more.
   */
  async drinkAgain(viewer: User, poolId: string) {
    const attendees = await this.prisma.poolMember.findMany({
      where: {
        poolId,
        userId: { in: await this.reputation.attendeeIds(poolId) },
      },
      include: { user: { select: { id: true, name: true, photoUrl: true } } },
    });
    if (!attendees.some((a) => a.userId === viewer.id)) {
      fail({
        status: 403,
        code: 'NOT_AN_ATTENDEE',
        message: 'Only people who came can save the crew.',
      });
    }
    const ids = attendees.map((a) => a.userId);
    const checkIns = await this.prisma.checkIn.findMany({
      where: { poolId, raterId: { in: ids }, subjectId: { in: ids } },
      select: { raterId: true, subjectId: true, stars: true },
    });
    return {
      eligible: everyoneRatedEachOther(ids, checkIns),
      people: attendees.map((a) => a.user),
    };
  }

  async saveFromPool(viewer: User, poolId: string, input: SaveCrewInput) {
    const offer = await this.drinkAgain(viewer, poolId);
    if (!offer.eligible) {
      fail({
        status: 409,
        code: 'NOT_ELIGIBLE',
        message:
          'Everyone who came has to rate each other 4 stars or more first.',
      });
    }
    const crew = await this.prisma.crew.create({
      data: {
        name: input.name,
        ownerId: viewer.id,
        members: { create: offer.people.map((p) => ({ userId: p.id })) },
      },
      include: crewInclude,
    });
    return toCrew(crew, viewer);
  }

  private async requireFriends(viewer: User, ids: string[]) {
    if ((await this.friends.notFriends(viewer.id, ids)).length > 0) {
      fail({
        status: 403,
        code: 'NOT_FRIENDS',
        message: 'You can only add people you have been out with.',
      });
    }
  }

  private async owned(viewer: User, crewId: string) {
    const crew = await this.load(crewId);
    if (!crew.members.some((m) => m.userId === viewer.id)) throw crewNotFound();
    if (crew.ownerId !== viewer.id) {
      throw new ForbiddenException({
        code: 'NOT_OWNER',
        message: 'Only the person who made the crew can change it.',
      });
    }
    return crew;
  }

  private async load(crewId: string): Promise<CrewWithMembers> {
    const crew = await this.prisma.crew.findUnique({
      where: { id: crewId },
      include: crewInclude,
    });
    if (!crew) throw crewNotFound();
    return crew;
  }

  private async lastOutTogether(
    viewerId: string,
    crew: CrewWithMembers,
  ): Promise<Date | null> {
    const others = crew.members
      .map((m) => m.userId)
      .filter((id) => id !== viewerId);
    const pool = await this.prisma.pool.findFirst({
      where: {
        status: { in: HAPPENED },
        AND: [
          { members: { some: { userId: viewerId, status: 'ACTIVE' } } },
          { members: { some: { userId: { in: others }, status: 'ACTIVE' } } },
        ],
      },
      orderBy: { meetupAt: 'desc' },
      select: { meetupAt: true },
    });
    return pool?.meetupAt ?? null;
  }
}

function toCrew(crew: CrewWithMembers, viewer: User) {
  return {
    id: crew.id,
    name: crew.name,
    isOwner: crew.ownerId === viewer.id,
    // Owner first; people who joined together are ordered by name so the list is stable.
    members: [...crew.members]
      .sort(
        (a, b) =>
          Number(b.userId === crew.ownerId) -
            Number(a.userId === crew.ownerId) ||
          a.joinedAt.getTime() - b.joinedAt.getTime() ||
          a.user.name.localeCompare(b.user.name),
      )
      .map((m) => ({
        id: m.user.id,
        name: m.user.name,
        photoUrl: m.user.photoUrl,
        verified: m.user.verificationStatus === 'VERIFIED',
      })),
  };
}
