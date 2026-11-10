import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Post,
  Put,
  Query,
} from '@nestjs/common';
import { Throttle } from '@nestjs/throttler';
import type { User } from '../generated/prisma/client.js';
import { strict } from '../common/throttle.js';
import { AppUser, Member } from '../auth/user.decorators.js';
import { ZodPipe } from '../common/zod.pipe.js';
import { NotificationsService } from './notifications.service.js';
import {
  chatPingSchema,
  deviceSchema,
  listQuerySchema,
  readSchema,
  type ChatPingInput,
  type DeviceInput,
  type ListQuery,
  type ReadInput,
} from './notifications.schemas.js';

@Controller()
export class NotificationsController {
  constructor(private readonly notifications: NotificationsService) {}

  /** Call after sign-in and whenever FCM gives the app a new token. */
  @Put('me/devices')
  @HttpCode(204)
  async register(
    @AppUser() user: User,
    @Body(new ZodPipe(deviceSchema)) body: DeviceInput,
  ) {
    await this.notifications.registerDevice(user, body.token, body.platform);
  }

  /** Call on sign-out. */
  @Delete('me/devices/:token')
  @HttpCode(204)
  async unregister(@AppUser() user: User, @Param('token') token: string) {
    await this.notifications.removeDevice(user, token);
  }

  @Get('me/notifications')
  list(
    @Member() user: User,
    @Query(new ZodPipe(listQuerySchema)) query: ListQuery,
  ) {
    return this.notifications.list(user, query.before);
  }

  /** `{ ids }` to mark some read, or `{}` for "Mark all read". */
  @Post('me/notifications/read')
  @HttpCode(204)
  async read(
    @Member() user: User,
    @Body(new ZodPipe(readSchema)) body: ReadInput,
  ) {
    await this.notifications.markRead(user, body.ids);
  }

  /** The app calls this right after writing a chat message to Firestore. */
  @Post('pools/:id/chat/ping')
  @Throttle(strict.chatPing)
  @HttpCode(204)
  async chatPing(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(chatPingSchema)) body: ChatPingInput,
  ) {
    await this.notifications.chatMessage(user, id, body.preview);
  }
}
