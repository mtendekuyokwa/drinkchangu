import type { Violation } from '../pools/pool.rules.js';

/** The phrase the app asks people to type before deleting their account. */
export const DELETE_CONFIRMATION = 'DELETE';

export function deleteViolation(input: {
  confirm: string;
  hostingLiveParty: boolean;
}): Violation | null {
  if (input.confirm !== DELETE_CONFIRMATION) {
    return {
      status: 400,
      code: 'CONFIRM_DELETE',
      message: 'Type DELETE to confirm.',
    };
  }
  if (input.hostingLiveParty) {
    return {
      status: 409,
      code: 'END_PARTY_FIRST',
      message: "You're hosting a live party. End it first.",
    };
  }
  return null;
}
