import { createHash } from 'node:crypto';
import type { ConfigService } from '@nestjs/config';
import type { Env } from '../config/env.js';
import { CloudinaryService, parseCloudinaryUrl } from './cloudinary.service.js';

const service = (url?: string) =>
  new CloudinaryService({
    get: () => url,
  } as unknown as ConfigService<Env, true>);

describe('CloudinaryService', () => {
  it('parses CLOUDINARY_URL', () => {
    expect(parseCloudinaryUrl('cloudinary://123:s3cret@my-cloud')).toEqual({
      apiKey: '123',
      apiSecret: 's3cret',
      cloudName: 'my-cloud',
    });
    expect(parseCloudinaryUrl(undefined)).toBeNull();
    expect(parseCloudinaryUrl('https://example.com')).toBeNull();
  });

  it('is off without an account', () => {
    expect(service().enabled).toBe(false);
    expect(() => service().signedUpload('x', 'upload')).toThrow(
      'CLOUDINARY_URL is not set',
    );
  });

  it('signs exactly the parameters the phone sends, never the secret', () => {
    const now = new Date('2026-11-11T12:00:00Z');
    const target = service('cloudinary://123:s3cret@my-cloud').signedUpload(
      'verifications/u/r/id',
      'authenticated',
      {},
      now,
    );
    expect(target).toMatchObject({
      url: 'https://api.cloudinary.com/v1_1/my-cloud/image/upload',
      method: 'POST',
      fileField: 'file',
    });
    const { signature, api_key, ...signed } = target.fields;
    expect(api_key).toBe('123');
    expect(signed).toEqual({
      overwrite: 'true',
      public_id: 'verifications/u/r/id',
      timestamp: String(now.getTime() / 1000),
      type: 'authenticated',
    });
    // Cloudinary's rule: sha1 of the sorted key=value pairs, then the secret.
    const toSign = Object.keys(signed)
      .sort()
      .map((k) => `${k}=${signed[k]}`)
      .join('&');
    expect(signature).toBe(
      createHash('sha1').update(`${toSign}s3cret`).digest('hex'),
    );
    expect(JSON.stringify(target)).not.toContain('s3cret');
  });
});
