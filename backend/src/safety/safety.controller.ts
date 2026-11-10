import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Post,
} from '@nestjs/common';
import { z } from 'zod';
import { Throttle } from '@nestjs/throttler';
import { strict } from '../common/throttle.js';
import type { User } from '../generated/prisma/client.js';
import { ReportReason } from '../generated/prisma/enums.js';
import { Member } from '../auth/user.decorators.js';
import { ZodPipe } from '../common/zod.pipe.js';
import { SafetyService } from './safety.service.js';

const reportSchema = z.object({
  userId: z.uuid(),
  poolId: z.uuid().optional(),
  reason: z.enum(ReportReason),
  note: z.string().trim().max(500).optional(),
  /** Also block them. */
  block: z.boolean().default(false),
});
type ReportInput = z.infer<typeof reportSchema>;

@Controller()
export class SafetyController {
  constructor(private readonly safety: SafetyService) {}

  @Post('users/:id/block')
  @HttpCode(204)
  async block(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    await this.safety.block(user, id);
  }

  @Delete('users/:id/block')
  @HttpCode(204)
  async unblock(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    await this.safety.unblock(user, id);
  }

  @Get('me/blocks')
  blocked(@Member() user: User) {
    return this.safety.blocked(user);
  }

  @Post('reports')
  @Throttle(strict.reports)
  report(
    @Member() user: User,
    @Body(new ZodPipe(reportSchema)) body: ReportInput,
  ) {
    return this.safety.report(user, body);
  }
}
