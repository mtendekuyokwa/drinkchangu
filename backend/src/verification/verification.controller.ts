import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  UseGuards,
} from '@nestjs/common';
import { Throttle } from '@nestjs/throttler';
import { strict } from '../common/throttle.js';
import type { User } from '../generated/prisma/client.js';
import { AppUser, Member } from '../auth/user.decorators.js';
import { ZodPipe } from '../common/zod.pipe.js';
import { AdminGuard } from '../admin/admin.guard.js';
import { VerificationService } from './verification.service.js';
import {
  rejectSchema,
  submitSchema,
  type RejectInput,
  type SubmitInput,
} from './verification.schemas.js';

/** Tapping the badge, or "Verify, then join". */
@Controller('me/verification')
export class VerificationController {
  constructor(private readonly verification: VerificationService) {}

  @Get()
  status(@Member() user: User) {
    return this.verification.status(user);
  }

  /** Returns two signed PUT links (ID and selfie, image/jpeg, 15 minutes). */
  @Post()
  @Throttle(strict.verification)
  start(@Member() user: User) {
    return this.verification.start(user);
  }

  @Post(':id/submit')
  submit(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(submitSchema)) body: SubmitInput,
  ) {
    return this.verification.submit(user, id, body.selfieTakenAt);
  }
}

@Controller('admin/verifications')
@UseGuards(AdminGuard)
export class AdminVerificationController {
  constructor(private readonly verification: VerificationService) {}

  @Get()
  queue() {
    return this.verification.queue();
  }

  @Get(':id')
  detail(@Param('id', ParseUUIDPipe) id: string) {
    return this.verification.detail(id);
  }

  @Post(':id/approve')
  approve(@AppUser() admin: User, @Param('id', ParseUUIDPipe) id: string) {
    return this.verification.approve(admin, id);
  }

  @Post(':id/reject')
  reject(
    @AppUser() admin: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(rejectSchema)) body: RejectInput,
  ) {
    return this.verification.reject(admin, id, body.reason, body.note ?? null);
  }
}
