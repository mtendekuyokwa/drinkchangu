import { z } from 'zod';
import { Budget, DrinkCategory } from '../generated/prisma/enums.js';
import { latLngSchema } from '../common/geo.js';

const isoDate = z.iso
  .date()
  .transform((value) => new Date(`${value}T00:00:00Z`));
const brands = z.array(z.string().trim().min(1).max(40)).max(10);
const categories = z.array(z.enum(DrinkCategory)).min(1).max(7);

export const onboardingSchema = z.object({
  dateOfBirth: isoDate,
  acceptedTerms: z.literal(true),
  favouriteCategories: categories,
  favouriteBrands: brands.default([]),
  budget: z.enum(Budget),
  location: latLngSchema,
});
export type OnboardingInput = z.infer<typeof onboardingSchema>;

export const updateProfileSchema = z
  .object({
    name: z.string().trim().min(1).max(40),
    bio: z.string().trim().max(160).nullable(),
    photoUrl: z.url().nullable(),
    budget: z.enum(Budget),
    radiusKm: z.number().min(1).max(50),
    alertsEnabled: z.boolean(),
    favouriteCategories: categories,
    favouriteBrands: brands,
  })
  .partial();
export type UpdateProfileInput = z.infer<typeof updateProfileSchema>;

export const locationSchema = latLngSchema;
