import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { v2 as cloudinary } from 'cloudinary';
import type { Env } from '../config/env.js';
import type { UploadTarget } from './upload-target.js';

/**
 * `upload` assets are public; `authenticated` ones need a signed URL to view
 * (used for ID and selfie photos).
 */
export type DeliveryType = 'upload' | 'authenticated';

interface Account {
  cloudName: string;
  apiKey: string;
  apiSecret: string;
}

/** Parses cloudinary://<api_key>:<api_secret>@<cloud_name>. */
export function parseCloudinaryUrl(url: string | undefined): Account | null {
  const match = url?.match(/^cloudinary:\/\/([^:]+):([^@]+)@(.+)$/);
  if (!match) return null;
  const [, apiKey, apiSecret, cloudName] = match as unknown as [
    string,
    string,
    string,
    string,
  ];
  return { cloudName, apiKey, apiSecret };
}

/**
 * Thin wrapper over the Cloudinary SDK. Phones upload straight to Cloudinary
 * with parameters this API signs, so photo bytes never pass through here.
 */
@Injectable()
export class CloudinaryService {
  private readonly account: Account | null;

  constructor(config: ConfigService<Env, true>) {
    this.account = parseCloudinaryUrl(
      config.get('CLOUDINARY_URL', { infer: true }),
    );
    if (this.account) {
      cloudinary.config({
        cloud_name: this.account.cloudName,
        api_key: this.account.apiKey,
        api_secret: this.account.apiSecret,
        secure: true,
      });
    }
  }

  get enabled(): boolean {
    return this.account !== null;
  }

  private ensure(): Account {
    if (!this.account) throw new Error('CLOUDINARY_URL is not set');
    return this.account;
  }

  /**
   * A signed upload for exactly [publicId]. Cloudinary rejects signatures
   * older than an hour, and the phone can't change any signed parameter.
   */
  signedUpload(
    publicId: string,
    type: DeliveryType,
    extra: Record<string, string> = {},
    now = new Date(),
  ): UploadTarget {
    const { cloudName, apiKey, apiSecret } = this.ensure();
    const params: Record<string, string> = {
      ...extra,
      public_id: publicId,
      type,
      overwrite: 'true',
      timestamp: String(Math.floor(now.getTime() / 1000)),
    };
    const signature = cloudinary.utils.api_sign_request(params, apiSecret);
    return {
      url: `https://api.cloudinary.com/v1_1/${cloudName}/image/upload`,
      method: 'POST',
      headers: {},
      fields: { ...params, api_key: apiKey, signature },
      fileField: 'file',
    };
  }

  /** A signed delivery URL (needed for `authenticated` assets). */
  signedUrl(publicId: string, type: DeliveryType): string {
    this.ensure();
    return cloudinary.url(publicId, {
      type,
      sign_url: true,
      secure: true,
      resource_type: 'image',
    });
  }

  async exists(publicId: string, type: DeliveryType): Promise<boolean> {
    this.ensure();
    try {
      await cloudinary.api.resource(publicId, { type, resource_type: 'image' });
      return true;
    } catch (error) {
      if (httpCode(error) === 404) return false;
      throw error;
    }
  }

  async remove(publicId: string, type: DeliveryType): Promise<void> {
    this.ensure();
    await cloudinary.uploader.destroy(publicId, {
      type,
      resource_type: 'image',
      invalidate: true,
    });
  }

  async removeByPrefix(prefix: string, type: DeliveryType): Promise<void> {
    this.ensure();
    await cloudinary.api.delete_resources_by_prefix(prefix, {
      type,
      resource_type: 'image',
      invalidate: true,
    });
  }
}

function httpCode(error: unknown): number | undefined {
  const e = error as { http_code?: number; error?: { http_code?: number } };
  return e?.http_code ?? e?.error?.http_code;
}
