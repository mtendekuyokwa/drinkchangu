import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Put,
} from '@nestjs/common';
import type { User } from '../generated/prisma/client.js';
import { Member } from '../auth/user.decorators.js';
import { ZodPipe } from '../common/zod.pipe.js';
import { ReputationService } from './reputation.service.js';
import { checkInSchema, type CheckInInput } from './reputation.schemas.js';

@Controller('pools/:id/checkin')
export class CheckInController {
  constructor(private readonly reputation: ReputationService) {}

  /** "How was the crew?": everyone else in the pool and what you've said so far. */
  @Get()
  sheet(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    return this.reputation.sheet(user, id);
  }

  /** `{ reports: [{ userId, came, stars? }] }`. Can be changed for a week. */
  @Put()
  submit(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(checkInSchema)) body: CheckInInput,
  ) {
    return this.reputation.submit(user, id, body);
  }
}
