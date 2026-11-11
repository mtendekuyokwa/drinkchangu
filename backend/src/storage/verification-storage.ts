import { Injectable } from '@nestjs/common';
import { FirebaseService } from '../firebase/firebase.service.js';
import { CloudinaryService } from './cloudinary.service.js';
import type { UploadTarget } from './upload-target.js';

/**
 * Where verification photos go. Phones upload straight to storage with a
 * short-lived signed upload, so photos never pass through (or sit in) this API.
 * Paths look like `verifications/<user>/<request>/id.jpg`.
 */
export abstract class VerificationStorage {
  abstract uploadTarget(
    path: string,
    contentType: string,
    expiresAt: Date,
  ): Promise<UploadTarget>;
  abstract readUrl(path: string, expiresAt: Date): Promise<string>;
  abstract exists(path: string): Promise<boolean>;
  abstract remove(path: string): Promise<void>;
}

/**
 * Cloudinary, as `authenticated` assets: nobody can view them without a URL
 * this API signs. Cloudinary IDs carry no extension, so `.jpg` is dropped.
 */
@Injectable()
export class CloudinaryVerificationStorage extends VerificationStorage {
  constructor(private readonly cloudinary: CloudinaryService) {
    super();
  }

  private id(path: string) {
    return path.replace(/\.[a-z]+$/i, '');
  }

  async uploadTarget(path: string) {
    return this.cloudinary.signedUpload(this.id(path), 'authenticated');
  }

  async readUrl(path: string) {
    return this.cloudinary.signedUrl(this.id(path), 'authenticated');
  }

  async exists(path: string) {
    return this.cloudinary.exists(this.id(path), 'authenticated');
  }

  async remove(path: string) {
    await this.cloudinary.remove(this.id(path), 'authenticated');
  }
}

/**
 * Firebase Storage. Keep Storage rules closed for `verifications/**`; signed
 * links still work. Needs the Blaze plan on new projects.
 */
@Injectable()
export class FirebaseVerificationStorage extends VerificationStorage {
  constructor(private readonly firebase: FirebaseService) {
    super();
  }

  async uploadTarget(path: string, contentType: string, expiresAt: Date) {
    const [url] = await this.firebase.bucket().file(path).getSignedUrl({
      version: 'v4',
      action: 'write',
      expires: expiresAt,
      contentType,
    });
    return {
      url,
      method: 'PUT' as const,
      headers: { 'Content-Type': contentType },
      fields: {},
    };
  }

  async readUrl(path: string, expiresAt: Date) {
    const [url] = await this.firebase
      .bucket()
      .file(path)
      .getSignedUrl({ version: 'v4', action: 'read', expires: expiresAt });
    return url;
  }

  async exists(path: string) {
    const [found] = await this.firebase.bucket().file(path).exists();
    return found;
  }

  async remove(path: string) {
    await this.firebase.bucket().file(path).delete({ ignoreNotFound: true });
  }
}
