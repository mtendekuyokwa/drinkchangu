import { z } from 'zod';
import { RejectReason } from '../generated/prisma/enums.js';

export const submitSchema = z.object({
  /** When the phone's camera took the selfie (ISO time). */
  selfieTakenAt: z.iso
    .datetime({ offset: true })
    .transform((value) => new Date(value)),
});
export type SubmitInput = z.infer<typeof submitSchema>;

export const rejectSchema = z.object({
  reason: z.enum(RejectReason),
  note: z.string().trim().max(300).optional(),
});
export type RejectInput = z.infer<typeof rejectSchema>;
