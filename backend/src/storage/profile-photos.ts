import { randomUUID } from 'node:crypto';
import { HttpException, HttpStatus, Injectable } from '@nestjs/common';
import { CloudinaryService } from './cloudinary.service.js';
import type { UploadTarget } from './upload-target.js';

/**
 * Profile photos, public on Cloudinary at `profilePhotos/<user>/<random>`.
 * A fresh ID per upload means caches never show an old face. The phone
 * uploads, then saves Cloudinary's `secure_url` with `PATCH /me { photoUrl }`.
 */
export abstract class ProfilePhotos {
  abstract uploadTarget(userId: string): Promise<UploadTarget>;
  /** Every photo the person ever uploaded (account deletion). */
  abstract removeAll(userId: string): Promise<void>;
}

/** Shrinks big phone photos on the way in. */
const INCOMING = 'c_limit,w_1080,h_1080';

@Injectable()
export class CloudinaryProfilePhotos extends ProfilePhotos {
  constructor(private readonly cloudinary: CloudinaryService) {
    super();
  }

  async uploadTarget(userId: string) {
    if (!this.cloudinary.enabled) {
      throw new HttpException(
        {
          code: 'PHOTOS_UNAVAILABLE',
          message: "Photos aren't available right now. Try again later.",
        },
        HttpStatus.SERVICE_UNAVAILABLE,
      );
    }
    return this.cloudinary.signedUpload(
      `profilePhotos/${userId}/${randomUUID()}`,
      'upload',
      { allowed_formats: 'jpg,jpeg,png,webp,heic', transformation: INCOMING },
    );
  }

  async removeAll(userId: string) {
    if (!this.cloudinary.enabled) return;
    await this.cloudinary.removeByPrefix(`profilePhotos/${userId}/`, 'upload');
  }
}
