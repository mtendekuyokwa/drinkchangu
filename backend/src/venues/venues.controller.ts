import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
} from '@nestjs/common';
import { Throttle } from '@nestjs/throttler';
import type { User } from '../generated/prisma/client.js';
import { strict } from '../common/throttle.js';
import { Member } from '../auth/user.decorators.js';
import { ZodPipe } from '../common/zod.pipe.js';
import { VenuesService } from './venues.service.js';
import {
  createVenueSchema,
  priceInputSchema,
  venuesNearbyQuerySchema,
  type CreateVenueInput,
  type PriceInput,
  type VenuesNearbyQuery,
} from './venues.schemas.js';

@Controller('venues')
export class VenuesController {
  constructor(private readonly venues: VenuesService) {}

  /** e.g. GET /venues/nearby?lat=-13.94&lng=33.79&radiusKm=5&category=GIN */
  @Get('nearby')
  nearby(
    @Member() _user: User,
    @Query(new ZodPipe(venuesNearbyQuerySchema)) query: VenuesNearbyQuery,
  ) {
    return this.venues.nearby(query);
  }

  @Get(':id')
  get(@Member() user: User, @Param('id', ParseUUIDPipe) id: string) {
    const from =
      user.lat !== null && user.lng !== null
        ? { lat: user.lat, lng: user.lng }
        : undefined;
    return this.venues.get(id, from);
  }

  @Post()
  @Throttle(strict.venues)
  create(
    @Member() user: User,
    @Body(new ZodPipe(createVenueSchema)) body: CreateVenueInput,
  ) {
    return this.venues.create(user.id, body);
  }

  @Post(':id/prices')
  reportPrice(
    @Member() user: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(priceInputSchema)) body: PriceInput,
  ) {
    return this.venues.reportPrice(user.id, id, body);
  }

  @Post('prices/:priceId/confirm')
  confirmPrice(
    @Member() user: User,
    @Param('priceId', ParseUUIDPipe) priceId: string,
  ) {
    return this.venues.confirmPrice(user.id, priceId);
  }
}
