import { z } from 'zod';

export const updatePartySchema = z
  .object({
    openToJoin: z.boolean(),
    cohostUserId: z.uuid(),
  })
  .partial()
  .refine((v) => v.openToJoin !== undefined || v.cohostUserId !== undefined, {
    message: 'Send openToJoin or cohostUserId.',
  });
export type UpdatePartyInput = z.infer<typeof updatePartySchema>;

export const roundSchema = z.object({
  venuePriceId: z.uuid(),
  /** When the round starts. Defaults to 20 minutes from now. */
  meetupAt: z.iso
    .datetime({ offset: true })
    .transform((value) => new Date(value))
    .optional(),
  maxPeople: z.number().int().default(10),
  pledgeMwk: z.number().int().positive(),
});
export type RoundInput = z.infer<typeof roundSchema>;
