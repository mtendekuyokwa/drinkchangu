import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import type { Prisma } from '../generated/prisma/client.js';
import type { DrinkCategory } from '../generated/prisma/enums.js';
import type { FirebaseIdentity } from '../firebase/firebase.service.js';
import type { LatLng } from '../common/geo.js';
import { ageOn, isAdult } from './age.js';
import {
  ReputationService,
  type Reputation,
} from '../reputation/reputation.service.js';
import type { OnboardingInput, UpdateProfileInput } from './users.schemas.js';

const withFavourites = {
  favouriteCategories: true,
  favouriteBrands: true,
} as const;

@Injectable()
export class UsersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly reputation: ReputationService,
  ) {}

  /** First sign-in creates the account from the Google profile; later calls just return it. */
  async getOrCreate(identity: FirebaseIdentity) {
    const user = await this.prisma.user.upsert({
      where: { firebaseUid: identity.uid },
      update: {},
      create: {
        firebaseUid: identity.uid,
        name: identity.name?.split(' ')[0] ?? 'Friend',
        photoUrl: identity.picture,
      },
      include: withFavourites,
    });
    return toMe(user, new Date(), await this.reputation.summary(user.id));
  }

  async completeOnboarding(
    userId: string,
    input: OnboardingInput,
    now = new Date(),
  ) {
    if (!isAdult(input.dateOfBirth, now)) {
      throw new BadRequestException({
        code: 'UNDER_AGE',
        message: 'Drinkchangu is for adults 18 and over.',
      });
    }
    const user = await this.prisma.user.update({
      where: { id: userId },
      data: {
        dateOfBirth: input.dateOfBirth,
        budget: input.budget,
        lat: input.location.lat,
        lng: input.location.lng,
        onboardedAt: now,
        ...favouritesWrite(input.favouriteCategories, input.favouriteBrands),
      },
      include: withFavourites,
    });
    return toMe(user, now, await this.reputation.summary(user.id));
  }

  async updateProfile(userId: string, input: UpdateProfileInput) {
    const { favouriteCategories, favouriteBrands, ...fields } = input;
    const user = await this.prisma.user.update({
      where: { id: userId },
      data: {
        ...fields,
        ...favouritesWrite(favouriteCategories, favouriteBrands),
      },
      include: withFavourites,
    });
    return toMe(user, new Date(), await this.reputation.summary(user.id));
  }

  async updateLocation(userId: string, location: LatLng) {
    await this.prisma.user.update({ where: { id: userId }, data: location });
  }

  async publicProfile(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      include: withFavourites,
    });
    if (!user?.onboardedAt) {
      throw new NotFoundException({
        code: 'USER_NOT_FOUND',
        message: 'No such person.',
      });
    }
    return toPublicProfile(
      user,
      new Date(),
      await this.reputation.summary(user.id),
    );
  }
}

/** Replaces the favourite lists only when they were sent. */
function favouritesWrite(categories?: DrinkCategory[], brands?: string[]) {
  return {
    ...(categories && {
      favouriteCategories: {
        deleteMany: {},
        create: [...new Set(categories)].map((category) => ({ category })),
      },
    }),
    ...(brands && {
      favouriteBrands: {
        deleteMany: {},
        create: [...new Set(brands)].map((brand) => ({ brand })),
      },
    }),
  };
}

type UserWithFavourites = Prisma.UserGetPayload<{
  include: typeof withFavourites;
}>;

export function toPublicProfile(
  user: UserWithFavourites,
  now = new Date(),
  reputation?: Reputation,
) {
  return {
    id: user.id,
    name: user.name,
    photoUrl: user.photoUrl,
    bio: user.bio,
    age: user.dateOfBirth ? ageOn(user.dateOfBirth, now) : null,
    verificationStatus: user.verificationStatus,
    favouriteCategories: user.favouriteCategories.map((f) => f.category),
    favouriteBrands: user.favouriteBrands.map((f) => f.brand),
    /** "★ 4.9 from 10 ratings" (average stays null below 3 ratings). */
    rating: reputation?.rating ?? { average: null, count: 0 },
    /** "showed 10 of 11". */
    reliability: reputation?.reliability ?? { showed: 0, total: 0 },
  };
}

function toMe(user: UserWithFavourites, now: Date, reputation: Reputation) {
  return {
    ...toPublicProfile(user, now, reputation),
    onboarded: user.onboardedAt !== null,
    budget: user.budget,
    radiusKm: user.radiusKm,
    alertsEnabled: user.alertsEnabled,
    location:
      user.lat !== null && user.lng !== null
        ? { lat: user.lat, lng: user.lng }
        : null,
  };
}
