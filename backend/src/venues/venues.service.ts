import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import type { Prisma, VenuePrice } from '../generated/prisma/client.js';
import { haversineKm, withinBox, type LatLng } from '../common/geo.js';
import type {
  CreateVenueInput,
  PriceInput,
  VenuesNearbyQuery,
} from './venues.schemas.js';

const withPrices = { prices: { orderBy: { priceMwk: 'asc' } } } as const;
type VenueWithPrices = Prisma.VenueGetPayload<{ include: typeof withPrices }>;

@Injectable()
export class VenuesService {
  constructor(private readonly prisma: PrismaService) {}

  async nearby(query: VenuesNearbyQuery) {
    const center = { lat: query.lat, lng: query.lng };
    const venues = await this.prisma.venue.findMany({
      where: {
        ...withinBox(center, query.radiusKm),
        ...(query.type && { type: query.type }),
        ...(query.category && {
          prices: { some: { category: query.category } },
        }),
      },
      include: {
        prices: {
          where: query.category ? { category: query.category } : undefined,
          orderBy: { priceMwk: 'asc' },
        },
      },
      take: 200,
    });
    return venues
      .map((venue) => ({ venue, distanceKm: haversineKm(center, venue) }))
      .filter(({ distanceKm }) => distanceKm <= query.radiusKm)
      .sort((a, b) => a.distanceKm - b.distanceKm)
      .map(({ venue, distanceKm }) => toVenue(venue, distanceKm));
  }

  async get(venueId: string, from?: LatLng) {
    const venue = await this.prisma.venue.findUnique({
      where: { id: venueId },
      include: withPrices,
    });
    if (!venue) throw venueNotFound();
    return toVenue(venue, from ? haversineKm(from, venue) : undefined);
  }

  /** User-added venues start unverified; the admin or other users vouch for them later. */
  async create(userId: string, input: CreateVenueInput) {
    const venue = await this.prisma.venue.create({
      data: {
        name: input.name,
        type: input.type,
        area: input.area,
        lat: input.lat,
        lng: input.lng,
        createdById: userId,
        prices: {
          create: input.prices.map((price) => ({
            ...price,
            createdById: userId,
          })),
        },
      },
      include: withPrices,
    });
    return toVenue(venue);
  }

  /**
   * Reporting a price someone already listed counts as confirming it.
   * Reporting a different price replaces it and resets it to unverified.
   */
  async reportPrice(userId: string, venueId: string, input: PriceInput) {
    const venue = await this.prisma.venue.findUnique({
      where: { id: venueId },
    });
    if (!venue) throw venueNotFound();

    const key = { venueId, drinkName: input.drinkName, sizeMl: input.sizeMl };
    const existing = await this.prisma.venuePrice.findUnique({
      where: { venueId_drinkName_sizeMl: key },
    });
    if (existing && existing.priceMwk === input.priceMwk) {
      return this.confirmPrice(userId, existing.id);
    }
    const price = await this.prisma.$transaction(async (tx) => {
      if (existing)
        await tx.priceConfirmation.deleteMany({
          where: { priceId: existing.id },
        });
      return tx.venuePrice.upsert({
        where: { venueId_drinkName_sizeMl: key },
        create: {
          ...key,
          category: input.category,
          priceMwk: input.priceMwk,
          createdById: userId,
        },
        update: {
          category: input.category,
          priceMwk: input.priceMwk,
          verified: false,
          createdById: userId,
          confirmedAt: new Date(),
        },
      });
    });
    return toPrice(price);
  }

  /** A second person confirming a price marks it verified. */
  async confirmPrice(userId: string, priceId: string) {
    const price = await this.prisma.venuePrice.findUnique({
      where: { id: priceId },
    });
    if (!price) {
      throw new NotFoundException({
        code: 'PRICE_NOT_FOUND',
        message: 'That price is gone.',
      });
    }
    if (price.createdById === userId) return toPrice(price);

    const updated = await this.prisma.$transaction(async (tx) => {
      await tx.priceConfirmation.upsert({
        where: { priceId_userId: { priceId, userId } },
        create: { priceId, userId },
        update: {},
      });
      return tx.venuePrice.update({
        where: { id: priceId },
        data: { verified: true, confirmedAt: new Date() },
      });
    });
    return toPrice(updated);
  }
}

function venueNotFound() {
  return new NotFoundException({
    code: 'VENUE_NOT_FOUND',
    message: 'That place is gone.',
  });
}

export function toPrice(price: VenuePrice) {
  return {
    id: price.id,
    drinkName: price.drinkName,
    category: price.category,
    sizeMl: price.sizeMl,
    priceMwk: price.priceMwk,
    verified: price.verified,
    confirmedAt: price.confirmedAt,
  };
}

function toVenue(venue: VenueWithPrices, distanceKm?: number) {
  return {
    id: venue.id,
    name: venue.name,
    type: venue.type,
    area: venue.area,
    lat: venue.lat,
    lng: venue.lng,
    verified: venue.verified,
    distanceKm:
      distanceKm === undefined ? undefined : Math.round(distanceKm * 10) / 10,
    prices: venue.prices.map(toPrice),
  };
}
