import { randomUUID } from 'node:crypto';
import { Injectable, Logger, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import type { User, VerificationRequest } from '../generated/prisma/client.js';
import type { RejectReason } from '../generated/prisma/enums.js';
import { fail } from '../common/violation.js';
import { VerificationStorage } from '../storage/verification-storage.js';
import { ageOn } from '../users/age.js';
import {
  ABANDONED_AFTER_MS,
  bansAccount,
  REVIEW_LINK_TTL_MS,
  reviewViolation,
  startViolation,
  submitViolation,
  UPLOAD_LINK_TTL_MS,
} from './verification.rules.js';

const JPEG = 'image/jpeg';
const WEEK_MS = 7 * 24 * 60 * 60 * 1000;

const notFound = () =>
  new NotFoundException({
    code: 'VERIFICATION_NOT_FOUND',
    message: 'That verification is gone.',
  });

/** Called after an admin decides, so other modules (notifications) can react. */
export abstract class VerificationEvents {
  abstract decided(
    userId: string,
    approved: boolean,
    reason: RejectReason | null,
  ): Promise<void>;
}

@Injectable()
export class VerificationService {
  private readonly logger = new Logger(VerificationService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly storage: VerificationStorage,
    private readonly events: VerificationEvents,
  ) {}

  /** The profile badge: where you are, and why the last try was turned down. */
  async status(user: User) {
    const latest = await this.prisma.verificationRequest.findFirst({
      where: { userId: user.id },
      orderBy: { createdAt: 'desc' },
    });
    return {
      status: user.verificationStatus,
      latest: latest
        ? {
            id: latest.id,
            status: latest.status,
            submittedAt: latest.submittedAt,
            reviewedAt: latest.reviewedAt,
            rejectReason: latest.rejectReason,
          }
        : null,
    };
  }

  /** Step 1: two signed upload links, one for the ID and one for the selfie. */
  async start(user: User, now = new Date()) {
    const [pending, attemptsThisWeek] = await Promise.all([
      this.prisma.verificationRequest.count({
        where: { userId: user.id, status: 'PENDING' },
      }),
      this.prisma.verificationRequest.count({
        where: {
          userId: user.id,
          createdAt: { gt: new Date(now.getTime() - WEEK_MS) },
        },
      }),
    ]);
    const problem = startViolation({
      userStatus: user.verificationStatus,
      hasPending: pending > 0,
      attemptsThisWeek,
    });
    if (problem) fail(problem);

    const id = randomUUID();
    const folder = `verifications/${user.id}/${id}`;
    const request = await this.prisma.verificationRequest.create({
      data: {
        id,
        userId: user.id,
        idPath: `${folder}/id.jpg`,
        selfiePath: `${folder}/selfie.jpg`,
      },
    });
    const expiresAt = new Date(now.getTime() + UPLOAD_LINK_TTL_MS);
    const upload = async (path: string) => ({
      url: await this.storage.uploadUrl(path, JPEG, expiresAt),
      method: 'PUT' as const,
      headers: { 'Content-Type': JPEG },
    });
    return {
      id: request.id,
      expiresAt,
      uploads: {
        id: await upload(request.idPath),
        selfie: await upload(request.selfiePath),
      },
    };
  }

  /** Step 2: both photos are up; the selfie was just taken. Now an admin looks. */
  async submit(
    user: User,
    requestId: string,
    selfieTakenAt: Date,
    now = new Date(),
  ) {
    const request = await this.prisma.verificationRequest.findFirst({
      where: { id: requestId, userId: user.id },
    });
    if (!request) throw notFound();
    const [idUploaded, selfieUploaded] = await Promise.all([
      this.storage.exists(request.idPath),
      this.storage.exists(request.selfiePath),
    ]);
    const problem = submitViolation({
      status: request.status,
      requestCreatedAt: request.createdAt,
      idUploaded,
      selfieUploaded,
      selfieTakenAt,
      now,
    });
    if (problem) fail(problem);

    await this.prisma.$transaction([
      this.prisma.verificationRequest.update({
        where: { id: requestId },
        data: { status: 'PENDING', submittedAt: now, selfieTakenAt },
      }),
      this.prisma.user.update({
        where: { id: user.id },
        data: { verificationStatus: 'PENDING' },
      }),
    ]);
    return this.status({ ...user, verificationStatus: 'PENDING' });
  }

  /** Admin queue, oldest first. */
  async queue() {
    const requests = await this.prisma.verificationRequest.findMany({
      where: { status: 'PENDING' },
      include: { user: { select: { id: true, name: true } } },
      orderBy: { submittedAt: 'asc' },
      take: 100,
    });
    return requests.map((r) => ({
      id: r.id,
      submittedAt: r.submittedAt,
      user: r.user,
    }));
  }

  /** Admin view: the photos (5-minute links) and what the person told us. */
  async detail(requestId: string, now = new Date()) {
    const request = await this.prisma.verificationRequest.findUnique({
      where: { id: requestId },
      include: { user: true },
    });
    if (!request) throw notFound();
    const expiresAt = new Date(now.getTime() + REVIEW_LINK_TTL_MS);
    const photosGone = request.filesDeletedAt !== null;
    return {
      id: request.id,
      status: request.status,
      submittedAt: request.submittedAt,
      selfieTakenAt: request.selfieTakenAt,
      user: {
        id: request.user.id,
        name: request.user.name,
        dateOfBirth: request.user.dateOfBirth,
        age: request.user.dateOfBirth
          ? ageOn(request.user.dateOfBirth, now)
          : null,
        joinedAt: request.user.createdAt,
      },
      photos: photosGone
        ? null
        : {
            expiresAt,
            id: await this.storage.readUrl(request.idPath, expiresAt),
            selfie: await this.storage.readUrl(request.selfiePath, expiresAt),
          },
    };
  }

  async approve(admin: User, requestId: string, now = new Date()) {
    return this.decide(
      admin,
      requestId,
      { approved: true, reason: null, note: null },
      now,
    );
  }

  async reject(
    admin: User,
    requestId: string,
    reason: RejectReason,
    note: string | null,
    now = new Date(),
  ) {
    return this.decide(
      admin,
      requestId,
      { approved: false, reason, note },
      now,
    );
  }

  /** Cron: delete photos from tries that were started but never sent. */
  async cleanUpAbandoned(now = new Date()) {
    const abandoned = await this.prisma.verificationRequest.findMany({
      where: {
        status: 'AWAITING_UPLOAD',
        filesDeletedAt: null,
        createdAt: { lt: new Date(now.getTime() - ABANDONED_AFTER_MS) },
      },
      take: 100,
    });
    for (const request of abandoned) await this.deletePhotos(request, now);
    return { abandonedCleaned: abandoned.length };
  }

  private async decide(
    admin: User,
    requestId: string,
    decision: {
      approved: boolean;
      reason: RejectReason | null;
      note: string | null;
    },
    now: Date,
  ) {
    const request = await this.prisma.verificationRequest.findUnique({
      where: { id: requestId },
    });
    if (!request) throw notFound();
    const problem = reviewViolation(request.status);
    if (problem) fail(problem);

    const ban =
      !decision.approved &&
      decision.reason !== null &&
      bansAccount(decision.reason);
    await this.prisma.$transaction([
      this.prisma.verificationRequest.update({
        where: { id: requestId },
        data: {
          status: decision.approved ? 'APPROVED' : 'REJECTED',
          reviewedById: admin.id,
          reviewedAt: now,
          rejectReason: decision.reason,
          reviewNote: decision.note,
        },
      }),
      this.prisma.user.update({
        where: { id: request.userId },
        data: {
          verificationStatus: decision.approved ? 'VERIFIED' : 'REJECTED',
          ...(ban && {
            bannedAt: now,
            banReason: 'Under 18 (found during ID check)',
          }),
        },
      }),
    ]);
    // The spec: keep only the outcome, never the photos.
    await this.deletePhotos(request, now);
    await this.events.decided(
      request.userId,
      decision.approved,
      decision.reason,
    );
    return this.detail(requestId, now);
  }

  private async deletePhotos(request: VerificationRequest, now: Date) {
    try {
      await Promise.all([
        this.storage.remove(request.idPath),
        this.storage.remove(request.selfiePath),
      ]);
      await this.prisma.verificationRequest.update({
        where: { id: request.id },
        data: { filesDeletedAt: now },
      });
    } catch (error) {
      // Left with filesDeletedAt empty, so the cleanup job tries again later.
      this.logger.error(
        `Could not delete photos for ${request.id}`,
        error as Error,
      );
    }
  }
}
