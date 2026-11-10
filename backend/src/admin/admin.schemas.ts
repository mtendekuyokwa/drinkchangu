import { z } from 'zod';
import {
  DrinkCategory,
  ReportStatus,
  VenueType,
} from '../generated/prisma/enums.js';

const booleanQuery = z
  .enum(['true', 'false'])
  .transform((value) => value === 'true')
  .optional();

export const reportsQuerySchema = z.object({
  status: z.enum(ReportStatus).default('OPEN'),
});
export type ReportsQuery = z.infer<typeof reportsQuerySchema>;

export const resolveReportSchema = z.object({
  outcome: z.enum(['DISMISSED', 'ACTIONED']),
  note: z.string().trim().max(500).optional(),
  /** With ACTIONED: suspend the reported person too. */
  ban: z.boolean().default(false),
});
export type ResolveReportInput = z.infer<typeof resolveReportSchema>;

export const searchSchema = z.object({
  q: z.string().trim().max(60).optional(),
});
export type SearchQuery = z.infer<typeof searchSchema>;

export const banSchema = z.object({
  reason: z.string().trim().min(3).max(200),
});
export type BanInput = z.infer<typeof banSchema>;

export const venuesQuerySchema = searchSchema.extend({
  verified: booleanQuery,
});
export type VenuesQuery = z.infer<typeof venuesQuerySchema>;

export const updateVenueSchema = z
  .object({
    name: z.string().trim().min(2).max(60),
    type: z.enum(VenueType),
    area: z.string().trim().max(40).nullable(),
    lat: z.number().min(-90).max(90),
    lng: z.number().min(-180).max(180),
    verified: z.boolean(),
  })
  .partial();
export type UpdateVenueInput = z.infer<typeof updateVenueSchema>;

export const updatePriceSchema = z
  .object({
    drinkName: z.string().trim().min(2).max(60),
    category: z.enum(DrinkCategory),
    sizeMl: z.number().int().min(50).max(20_000),
    priceMwk: z.number().int().positive().max(10_000_000),
    verified: z.boolean(),
  })
  .partial();
export type UpdatePriceInput = z.infer<typeof updatePriceSchema>;
