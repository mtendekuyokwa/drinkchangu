import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import type { Env } from '../config/env.js';
import type { AuthedRequest } from '../auth/auth.types.js';

/**
 * Admin routes: the caller's Firebase uid must be in ADMIN_FIREBASE_UIDS and
 * they must have a Drinkchangu account (reviews are recorded against it).
 * Runs after the global Firebase guard, so the identity is already verified.
 */
@Injectable()
export class AdminGuard implements CanActivate {
  constructor(private readonly config: ConfigService<Env, true>) {}

  canActivate(context: ExecutionContext): boolean {
    const request = context.switchToHttp().getRequest<AuthedRequest>();
    const admins = this.config.get('ADMIN_FIREBASE_UIDS', { infer: true });
    if (
      !request.identity ||
      !admins.includes(request.identity.uid) ||
      !request.appUser
    ) {
      throw new ForbiddenException({
        code: 'NOT_ADMIN',
        message: 'Admins only.',
      });
    }
    return true;
  }
}
