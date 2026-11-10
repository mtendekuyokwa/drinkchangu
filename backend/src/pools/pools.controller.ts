import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  NotFoundException,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Throttle } from '@nestjs/throttler';
import { strict } from '../common/throttle.js';
import type { User } from '../generated/prisma/client.js';
import type { Env } from '../config/env.js';
import { Public } from '../auth/public.decorator.js';
import { shareCodePattern } from './share-code.js';
import { Member } from '../auth/user.decorators.js';
import { ZodPipe } from '../common/zod.pipe.js';
import { PoolsService } from './pools.service.js';
import {
  createPoolSchema,
  feedQuerySchema,
  inviteSchema,
  joinSchema,
  pledgeSchema,
  stopSchema,
  type CreatePoolInput,
  type FeedQuery,
  type InviteInput,
  type JoinInput,
  type PledgeInput,
  type StopInput,
} from './pools.schemas.js';

@Controller()
export class PoolsController {
  constructor(
    private readonly pools: PoolsService,
    private readonly config: ConfigService<Env, true>,
  ) {}

  /** The swipe deck. e.g. GET /pools/feed?lat=-13.94&lng=33.79&categories=GIN,WHISKY */
  @Get('pools/feed')
  feed(
    @Member() user: User,
    @Query(new ZodPipe(feedQuerySchema)) query: FeedQuery,
  ) {
    return this.pools.feed(user, query);
  }

  @Get('me/pools')
  mine(@Member() user: User) {
    return this.pools.mine(user);
  }

  @Post('pools')
  create(
    @Member() user: User,
    @Body(new ZodPipe(createPoolSchema)) body: CreatePoolInput,
  ) {
    return this.pools.create(user, body);
  }

  @Get('pools/:id')
  get(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    return this.pools.get(user, id);
  }

  /** Swipe right. Answers 403 VERIFICATION_REQUIRED for verified-only pools. */
  @Post('pools/:id/join')
  join(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(joinSchema)) body: JoinInput,
  ) {
    return this.pools.join(user, id, body.pledgeMwk, body.shareCode);
  }

  /** Host/co-host: `{ userIds }` of friends. */
  @Post('pools/:id/invites')
  invite(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(inviteSchema)) body: InviteInput,
  ) {
    return this.pools.invite(user, id, body.userIds);
  }

  @Post('pools/:id/invites/decline')
  @HttpCode(204)
  async declineInvite(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    await this.pools.declineInvite(user, id);
  }

  @Get('me/invites')
  myInvites(@Member() user: User) {
    return this.pools.myInvites(user);
  }

  /** The link to share (WhatsApp etc.) and a ready-made message. */
  @Get('pools/:id/share')
  async share(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    const { pool, code } = await this.pools.shareCode(user, id);
    const url = `${this.config.get('PUBLIC_WEB_URL', { infer: true })}/p/${code}`;
    const spots = Math.max(0, pool.maxPeople - pool.members.length);
    return {
      code,
      url,
      message: `${pool.drinkName}, ${spots} ${spots === 1 ? 'spot' : 'spots'} left. Chip in on Drinkchangu: ${url}`,
    };
  }

  /** The app opening a share link: the pool, joinable with `{ shareCode }`. */
  @Get('pools/by-code/:code')
  byCode(@Member() user: User, @Param('code') code: string) {
    return this.pools.byCode(user, code);
  }

  /** Public link preview (no names). Used by the web landing page and link unfurls. */
  @Public()
  @Throttle(strict.publicPreview)
  @Get('share/:code')
  preview(@Param('code') code: string) {
    if (!shareCodePattern.test(code)) {
      throw new NotFoundException({
        code: 'POOL_NOT_FOUND',
        message: 'That pool is gone.',
      });
    }
    return this.pools.preview(code);
  }

  /** Swipe left: hidden for a few hours, then it can come back. */
  @Post('pools/:id/skip')
  @HttpCode(204)
  async skip(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    await this.pools.skip(user, id);
  }

  @Patch('pools/:id/pledge')
  pledge(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(pledgeSchema)) body: PledgeInput,
  ) {
    return this.pools.changePledge(user, id, body.pledgeMwk);
  }

  @Post('pools/:id/leave')
  leave(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    return this.pools.leave(user, id);
  }

  @Delete('pools/:id/members/:userId')
  remove(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Param('userId', ParseUUIDPipe) userId: string,
  ) {
    return this.pools.removeMember(user, id, userId);
  }

  /** Host only, any time before it's over. Everyone is notified. */
  @Post('pools/:id/stop')
  stop(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(stopSchema)) body: StopInput,
  ) {
    return this.pools.stop(user, id, body);
  }
}
