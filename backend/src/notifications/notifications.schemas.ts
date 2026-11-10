import { z } from 'zod';
import { DevicePlatform } from '../generated/prisma/enums.js';

export const deviceSchema = z.object({
  token: z.string().min(20).max(4096),
  platform: z.enum(DevicePlatform),
});
export type DeviceInput = z.infer<typeof deviceSchema>;

export const listQuerySchema = z.object({
  /** For paging: pass the createdAt of the last item you have. */
  before: z.iso
    .datetime({ offset: true })
    .transform((value) => new Date(value))
    .optional(),
});
export type ListQuery = z.infer<typeof listQuerySchema>;

export const readSchema = z.object({
  ids: z.array(z.uuid()).max(200).optional(),
});
export type ReadInput = z.infer<typeof readSchema>;

export const chatPingSchema = z.object({
  preview: z.string().trim().min(1).max(500),
});
export type ChatPingInput = z.infer<typeof chatPingSchema>;
