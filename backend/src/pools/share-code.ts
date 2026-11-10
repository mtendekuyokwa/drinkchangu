import { randomInt } from 'node:crypto';

// No 0/o, 1/l/i: codes get read out loud and typed from WhatsApp.
const ALPHABET = '23456789abcdefghjkmnpqrstuvwxyz';
export const SHARE_CODE_LENGTH = 7;

/** e.g. "4xk9m2p" for drinkchangu.app/p/4xk9m2p. 31^7 ≈ 27 billion codes. */
export function newShareCode(): string {
  let code = '';
  for (let i = 0; i < SHARE_CODE_LENGTH; i += 1)
    code += ALPHABET[randomInt(ALPHABET.length)];
  return code;
}

export const shareCodePattern = new RegExp(
  `^[${ALPHABET}]{${SHARE_CODE_LENGTH}}$`,
);
