import { z } from 'zod';

const name = z.string().trim().min(1).max(40);
const ids = z.array(z.uuid()).max(19);

export const createCrewSchema = z.object({ name, memberIds: ids.min(1) });
export type CreateCrewInput = z.infer<typeof createCrewSchema>;

export const updateCrewSchema = z.object({
  name: name.optional(),
  addMemberIds: ids.optional(),
  removeMemberIds: ids.optional(),
});
export type UpdateCrewInput = z.infer<typeof updateCrewSchema>;

export const saveCrewSchema = z.object({ name });
export type SaveCrewInput = z.infer<typeof saveCrewSchema>;
