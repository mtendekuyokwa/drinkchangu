import { Injectable } from '@nestjs/common';
import { FirebaseService } from '../firebase/firebase.service.js';

/**
 * Where verification photos go. Phones upload straight to Storage with a
 * short-lived signed link, so photos never pass through (or sit in) this API.
 * Keep Storage rules closed for `verifications/**`; signed links still work.
 */
export abstract class VerificationStorage {
  abstract uploadUrl(
    path: string,
    contentType: string,
    expiresAt: Date,
  ): Promise<string>;
  abstract readUrl(path: string, expiresAt: Date): Promise<string>;
  abstract exists(path: string): Promise<boolean>;
  abstract remove(path: string): Promise<void>;
}

@Injectable()
export class FirebaseVerificationStorage extends VerificationStorage {
  constructor(private readonly firebase: FirebaseService) {
    super();
  }

  async uploadUrl(path: string, contentType: string, expiresAt: Date) {
    const [url] = await this.firebase.bucket().file(path).getSignedUrl({
      version: 'v4',
      action: 'write',
      expires: expiresAt,
      contentType,
    });
    return url;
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
