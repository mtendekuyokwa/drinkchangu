import { Body, Controller, Delete, HttpCode } from '@nestjs/common';
import { z } from 'zod';
import type { User } from '../generated/prisma/client.js';
import { AppUser } from '../auth/user.decorators.js';
import { ZodPipe } from '../common/zod.pipe.js';
import { AccountService } from './account.service.js';

const deleteSchema = z.object({ confirm: z.string() });

@Controller('me')
export class AccountController {
  constructor(private readonly account: AccountService) {}

  /** "Delete my account": `{ "confirm": "DELETE" }`. */
  @Delete()
  @HttpCode(204)
  async remove(
    @AppUser() user: User,
    @Body(new ZodPipe(deleteSchema)) body: { confirm: string },
  ) {
    await this.account.delete(user, body.confirm);
  }
}
