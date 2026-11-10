import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Put,
} from '@nestjs/common';
import type { User } from '../generated/prisma/client.js';
import { Member } from '../auth/user.decorators.js';
import { ZodPipe } from '../common/zod.pipe.js';
import { TillService } from './till.service.js';
import {
  resolveSchema,
  tillPriceSchema,
  type ResolveInput,
  type TillPriceInput,
} from './till.schemas.js';

@Controller('pools/:id/till')
export class TillController {
  constructor(private readonly till: TillService) {}

  @Get()
  summary(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    return this.till.summary(user, id);
  }

  /** "I'm here". */
  @Post('arrive')
  arrive(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    return this.till.arrive(user, id);
  }

  /** Host/co-host: the price the till actually charged. */
  @Put('price')
  price(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(tillPriceSchema)) body: TillPriceInput,
  ) {
    return this.till.setPrice(user, id, body.tillPriceMwk);
  }

  /** Host/co-host: SPLIT, WAIT, SWAP { venuePriceId } or STOP. */
  @Post('resolve')
  resolve(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(resolveSchema)) body: ResolveInput,
  ) {
    return this.till.resolve(user, id, body);
  }

  /** Host/co-host: "We've paid". */
  @Post('paid')
  paid(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    return this.till.paid(user, id);
  }
}
