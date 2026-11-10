import { z } from 'zod';

export const checkInSchema = z.object({
  reports: z
    .array(
      z.object({
        userId: z.uuid(),
        came: z.boolean(),
        stars: z.number().int().min(1).max(5).optional(),
      }),
    )
    .min(1)
    .max(20),
});
export type CheckInInput = z.infer<typeof checkInSchema>;
