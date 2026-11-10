import { z } from 'zod';

export const tillPriceSchema = z.object({
  tillPriceMwk: z.number().int().positive().max(10_000_000),
});
export type TillPriceInput = z.infer<typeof tillPriceSchema>;

export const resolveSchema = z.discriminatedUnion('option', [
  z.object({ option: z.literal('SPLIT') }),
  z.object({ option: z.literal('WAIT') }),
  z.object({ option: z.literal('SWAP'), venuePriceId: z.uuid() }),
  z.object({ option: z.literal('STOP') }),
]);
export type ResolveInput = z.infer<typeof resolveSchema>;
