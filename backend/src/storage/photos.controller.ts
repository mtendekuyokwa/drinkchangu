import { Controller, Post } from '@nestjs/common';
import { Throttle } from '@nestjs/throttler';
import type { User } from '../generated/prisma/client.js';
import { Member } from '../auth/user.decorators.js';
import { strict } from '../common/throttle.js';
import { ProfilePhotos } from './profile-photos.js';

@Controller('me/photo')
export class PhotosController {
  constructor(private readonly photos: ProfilePhotos) {}

  /**
   * A signed Cloudinary upload for a new profile photo. Upload, then save the
   * returned `secure_url` with `PATCH /me { photoUrl }`.
   */
  @Post()
  @Throttle(strict.photos)
  upload(@Member() user: User) {
    return this.photos.uploadTarget(user.id);
  }
}
