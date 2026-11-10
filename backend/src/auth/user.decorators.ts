import {
  createParamDecorator,
  ExecutionContext,
  ForbiddenException,
} from '@nestjs/common';
import type { User } from '../generated/prisma/client.js';
import type { FirebaseIdentity } from '../firebase/firebase.service.js';
import type { AuthedRequest } from './auth.types.js';

function authed(context: ExecutionContext): AuthedRequest {
  return context.switchToHttp().getRequest<AuthedRequest>();
}

/** The verified Firebase identity behind the request. */
export const Identity = createParamDecorator(
  (_: unknown, context: ExecutionContext): FirebaseIdentity =>
    authed(context).identity,
);

/**
 * The Drinkchangu user who has finished onboarding (18+, drinks, location).
 * Most routes use this, so half-registered accounts can't create or join pools.
 */
export const Member = createParamDecorator(
  (_: unknown, context: ExecutionContext): User => {
    const user = authed(context).appUser;
    if (!user) {
      throw new ForbiddenException({
        code: 'PROFILE_REQUIRED',
        message: 'Call GET /me first.',
      });
    }
    if (!user.onboardedAt) {
      throw new ForbiddenException({
        code: 'ONBOARDING_REQUIRED',
        message: 'Finish setting up your profile first.',
      });
    }
    return user;
  },
);

/** The Drinkchangu user, onboarded or not (used by the onboarding routes). */
export const AppUser = createParamDecorator(
  (_: unknown, context: ExecutionContext): User => {
    const user = authed(context).appUser;
    if (!user) {
      throw new ForbiddenException({
        code: 'PROFILE_REQUIRED',
        message: 'Call GET /me first.',
      });
    }
    return user;
  },
);
