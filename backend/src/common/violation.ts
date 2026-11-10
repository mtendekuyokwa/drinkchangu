import { HttpException } from '@nestjs/common';
import type { Violation } from '../pools/pool.rules.js';

/** Turns a rule Violation into the API's `{ code, message }` error. */
export function fail(v: Violation): never {
  throw new HttpException({ code: v.code, message: v.message }, v.status);
}
