import {
  CanActivate,
  ForbiddenException,
  ExecutionContext,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import type { Request } from 'express';
import { FirebaseService } from '../firebase/firebase.service.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { IS_PUBLIC } from './public.decorator.js';
import type { AuthedRequest } from './auth.types.js';

/**
 * Global guard: every route needs a valid Firebase ID token unless it's marked
 * @Public(). It also loads the matching Drinkchangu user (if one exists yet) so
 * handlers don't repeat that lookup.
 */
@Injectable()
export class FirebaseAuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly firebase: FirebaseService,
    private readonly prisma: PrismaService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const isPublic = this.reflector.getAllAndOverride<boolean>(IS_PUBLIC, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (isPublic) return true;

    const request = context
      .switchToHttp()
      .getRequest<Request & Partial<AuthedRequest>>();
    const token = bearerToken(request.headers.authorization);
    if (!token) {
      throw new UnauthorizedException({
        code: 'AUTH_REQUIRED',
        message: 'Sign in first.',
      });
    }

    try {
      request.identity = await this.firebase.verifyIdToken(token);
    } catch {
      throw new UnauthorizedException({
        code: 'AUTH_INVALID',
        message: 'Your session has expired. Sign in again.',
      });
    }
    request.appUser = await this.prisma.user.findUnique({
      where: { firebaseUid: request.identity.uid },
    });
    if (request.appUser?.bannedAt) {
      throw new ForbiddenException({
        code: 'BANNED',
        message: 'This account has been suspended.',
      });
    }
    return true;
  }
}

function bearerToken(header: string | undefined): string | undefined {
  if (!header) return undefined;
  const [scheme, token] = header.split(' ');
  return scheme?.toLowerCase() === 'bearer' && token ? token : undefined;
}
