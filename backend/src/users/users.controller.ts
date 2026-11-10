import {
  Body,
  Controller,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Patch,
  Put,
} from '@nestjs/common';
import type { User } from '../generated/prisma/client.js';
import type { FirebaseIdentity } from '../firebase/firebase.service.js';
import { AppUser, Identity, Member } from '../auth/user.decorators.js';
import { ZodPipe } from '../common/zod.pipe.js';
import type { LatLng } from '../common/geo.js';
import { UsersService } from './users.service.js';
import {
  locationSchema,
  onboardingSchema,
  updateProfileSchema,
  type OnboardingInput,
  type UpdateProfileInput,
} from './users.schemas.js';

@Controller()
export class UsersController {
  constructor(private readonly users: UsersService) {}

  /** Call right after Google sign-in. Creates the account on first call. */
  @Get('me')
  me(@Identity() identity: FirebaseIdentity) {
    return this.users.getOrCreate(identity);
  }

  @Put('me/onboarding')
  onboard(
    @AppUser() user: User,
    @Body(new ZodPipe(onboardingSchema)) body: OnboardingInput,
  ) {
    return this.users.completeOnboarding(user.id, body);
  }

  @Patch('me')
  update(
    @Member() user: User,
    @Body(new ZodPipe(updateProfileSchema)) body: UpdateProfileInput,
  ) {
    return this.users.updateProfile(user.id, body);
  }

  @Put('me/location')
  @HttpCode(204)
  async location(
    @Member() user: User,
    @Body(new ZodPipe(locationSchema)) body: LatLng,
  ) {
    await this.users.updateLocation(user.id, body);
  }

  @Get('users/:id')
  profile(@Member() _viewer: User, @Param('id', ParseUUIDPipe) id: string) {
    return this.users.publicProfile(id);
  }
}
