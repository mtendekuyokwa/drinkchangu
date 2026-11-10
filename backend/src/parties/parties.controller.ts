import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
} from '@nestjs/common';
import type { User } from '../generated/prisma/client.js';
import { Member } from '../auth/user.decorators.js';
import { ZodPipe } from '../common/zod.pipe.js';
import { PartiesService } from './parties.service.js';
import {
  roundSchema,
  updatePartySchema,
  type RoundInput,
  type UpdatePartyInput,
} from './parties.schemas.js';

@Controller()
export class PartiesController {
  constructor(private readonly parties: PartiesService) {}

  /** Host: "We're all here, start the party" (up to 2 hours before the meetup). */
  @Post('pools/:id/start')
  start(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    return this.parties.start(user, id);
  }

  @Get('parties/:id')
  get(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    return this.parties.detail(user, id);
  }

  /** Host: { openToJoin } and/or { cohostUserId } */
  @Patch('parties/:id')
  update(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(updatePartySchema)) body: UpdatePartyInput,
  ) {
    return this.parties.update(user, id, body);
  }

  /** Host/co-host post a round; anyone else suggests one. */
  @Post('parties/:id/rounds')
  addRound(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(roundSchema)) body: RoundInput,
  ) {
    return this.parties.addRound(user, id, body);
  }

  @Post('parties/:id/rounds/:poolId/confirm')
  confirm(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Param('poolId', ParseUUIDPipe) poolId: string,
  ) {
    return this.parties.confirmRound(user, id, poolId);
  }

  @Delete('parties/:id/rounds/:poolId')
  decline(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Param('poolId', ParseUUIDPipe) poolId: string,
  ) {
    return this.parties.declineRound(user, id, poolId);
  }

  /** Host: "End now". */
  @Post('parties/:id/end')
  end(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    return this.parties.end(user, id);
  }

  @Post('parties/:id/leave')
  @HttpCode(204)
  async leave(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    await this.parties.leave(user, id);
  }
}
