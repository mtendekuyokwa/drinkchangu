import { z } from 'zod';
import { DrinkCategory, VenueType } from '../generated/prisma/enums.js';
import { latLngSchema, nearbyQuerySchema } from '../common/geo.js';

export const priceInputSchema = z.object({
  drinkName: z.string().trim().min(2).max(60),
  category: z.enum(DrinkCategory),
  sizeMl: z.number().int().min(50).max(20_000),
  priceMwk: z.number().int().positive().max(10_000_000),
});
export type PriceInput = z.infer<typeof priceInputSchema>;

export const createVenueSchema = latLngSchema.extend({
  name: z.string().trim().min(2).max(60),
  type: z.enum(VenueType),
  area: z.string().trim().max(40).optional(),
  prices: z.array(priceInputSchema).max(30).default([]),
});
export type CreateVenueInput = z.infer<typeof createVenueSchema>;

export const venuesNearbyQuerySchema = nearbyQuerySchema.extend({
  type: z.enum(VenueType).optional(),
  category: z.enum(DrinkCategory).optional(),
});
export type VenuesNearbyQuery = z.infer<typeof venuesNearbyQuerySchema>;
