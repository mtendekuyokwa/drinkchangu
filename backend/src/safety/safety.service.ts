import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import type { User } from '../generated/prisma/client.js';
import type { ReportReason } from '../generated/prisma/enums.js';
import { fail } from '../common/violation.js';
import { DAY_MS } from '../notifications/notification.rules.js';
import { blockViolation, reportViolation } from './safety.rules.js';

@Injectable()
export class SafetyService {
  constructor(private readonly prisma: PrismaService) {}

  async block(viewer: User, targetId: string) {
    const problem = blockViolation(viewer.id, targetId);
    if (problem) fail(problem);
    await this.requireUser(targetId);
    await this.prisma.block.upsert({
      where: {
        blockerId_blockedId: { blockerId: viewer.id, blockedId: targetId },
      },
      create: { blockerId: viewer.id, blockedId: targetId },
      update: {},
    });
  }

  async unblock(viewer: User, targetId: string) {
    await this.prisma.block.deleteMany({
      where: { blockerId: viewer.id, blockedId: targetId },
    });
  }

  /** "Blocked people" in settings. Only the people you blocked, never who blocked you. */
  async blocked(viewer: User) {
    const blocks = await this.prisma.block.findMany({
      where: { blockerId: viewer.id },
      include: {
        blocked: { select: { id: true, name: true, photoUrl: true } },
      },
      orderBy: { createdAt: 'desc' },
    });
    return blocks.map((b) => ({ ...b.blocked, blockedAt: b.createdAt }));
  }

  /** Sends a report to the admins, optionally blocking the person at the same time. */
  async report(
    viewer: User,
    input: {
      userId: string;
      poolId?: string;
      reason: ReportReason;
      note?: string;
      block: boolean;
    },
    now = new Date(),
  ) {
    await this.requireUser(input.userId);
    const [reportsToday, sharedPool] = await Promise.all([
      this.prisma.report.count({
        where: {
          reporterId: viewer.id,
          createdAt: { gt: new Date(now.getTime() - DAY_MS) },
        },
      }),
      input.poolId
        ? this.prisma.poolMember
            .count({
              where: {
                poolId: input.poolId,
                userId: { in: [viewer.id, input.userId] },
              },
            })
            .then((n) => n === 2)
        : Promise.resolve(null),
    ]);
    const problem = reportViolation({
      reporterId: viewer.id,
      subjectId: input.userId,
      reportsToday,
      sharedPool,
    });
    if (problem) fail(problem);

    const report = await this.prisma.report.create({
      data: {
        reporterId: viewer.id,
        subjectId: input.userId,
        poolId: input.poolId ?? null,
        reason: input.reason,
        note: input.note ?? null,
      },
    });
    if (input.block) await this.block(viewer, input.userId);
    return { id: report.id, status: report.status, blocked: input.block };
  }

  private async requireUser(id: string) {
    const exists = await this.prisma.user.count({ where: { id } });
    if (!exists)
      fail({ status: 400, code: 'USER_NOT_FOUND', message: 'No such person.' });
  }
}
