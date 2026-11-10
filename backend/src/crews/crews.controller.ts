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
import { FriendsService } from '../friends/friends.service.js';
import { CrewsService } from './crews.service.js';
import {
  createCrewSchema,
  saveCrewSchema,
  updateCrewSchema,
  type CreateCrewInput,
  type SaveCrewInput,
  type UpdateCrewInput,
} from './crews.schemas.js';

@Controller()
export class CrewsController {
  constructor(
    private readonly crews: CrewsService,
    private readonly friends: FriendsService,
  ) {}

  /** People you've been out with, most recent first (who you can invite). */
  @Get('me/friends')
  myFriends(@Member() user: User) {
    return this.friends.list(user.id);
  }

  @Get('me/crews')
  myCrews(@Member() user: User) {
    return this.crews.mine(user);
  }

  @Post('crews')
  create(
    @Member() user: User,
    @Body(new ZodPipe(createCrewSchema)) body: CreateCrewInput,
  ) {
    return this.crews.create(user, body);
  }

  @Patch('crews/:id')
  update(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(updateCrewSchema)) body: UpdateCrewInput,
  ) {
    return this.crews.update(user, id, body);
  }

  @Delete('crews/:id')
  @HttpCode(204)
  async remove(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    await this.crews.remove(user, id);
  }

  @Post('crews/:id/leave')
  @HttpCode(204)
  async leave(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    await this.crews.leave(user, id);
  }

  /** After check-in: "Drink again with this crew?" */
  @Get('pools/:id/drink-again')
  drinkAgain(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    return this.crews.drinkAgain(user, id);
  }

  @Post('pools/:id/save-crew')
  saveCrew(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(saveCrewSchema)) body: SaveCrewInput,
  ) {
    return this.crews.saveFromPool(user, id, body);
  }
}
