import { z } from 'zod';
import { DrinkCategory, StopReason } from '../generated/prisma/enums.js';
import { nearbyQuerySchema } from '../common/geo.js';

const pledge = z.number().int().positive();

const meetAtSchema = z.discriminatedUnion('kind', [
  z.object({ kind: z.literal('venue'), venueId: z.uuid() }),
  z.object({
    kind: z.literal('private'),
    address: z.string().trim().min(5).max(120),
  }),
]);

export const createPoolSchema = z.object({
  /** A listed price at the buy-at venue (drink, size and price come from it). */
  venuePriceId: z.uuid(),
  meetAt: meetAtSchema,
  meetupAt: z.iso
    .datetime({ offset: true })
    .transform((value) => new Date(value)),
  maxPeople: z.number().int(),
  verifiedOnly: z.boolean().default(false),
  pledgeMwk: pledge,
  /** Spots open to people nearby in the deck. Leave out for all; 0 = friends only. */
  publicSpots: z.number().int().min(0).nullable().optional(),
  /** "Bring your crew": friends to invite now, and/or a whole crew. */
  invite: z
    .object({
      userIds: z.array(z.uuid()).max(19).optional(),
      crewId: z.uuid().optional(),
    })
    .optional(),
});
export type CreatePoolInput = z.infer<typeof createPoolSchema>;

export const feedQuerySchema = nearbyQuerySchema.extend({
  /** Comma-separated, e.g. GIN,WHISKY (the "I'm in the mood" picks). */
  categories: z
    .string()
    .optional()
    .transform((value) =>
      value ? value.split(',').map((c) => c.trim().toUpperCase()) : [],
    )
    .pipe(z.array(z.enum(DrinkCategory))),
});
export type FeedQuery = z.infer<typeof feedQuerySchema>;

export const pledgeSchema = z.object({ pledgeMwk: pledge });
export type PledgeInput = z.infer<typeof pledgeSchema>;

export const joinSchema = pledgeSchema.extend({
  /** Present when the person opened a share link. */
  shareCode: z.string().max(20).optional(),
});
export type JoinInput = z.infer<typeof joinSchema>;

export const inviteSchema = z.object({
  userIds: z.array(z.uuid()).min(1).max(19),
});
export type InviteInput = z.infer<typeof inviteSchema>;

export const stopSchema = z.object({ reason: z.enum(StopReason).optional() });
export type StopInput = z.infer<typeof stopSchema>;
