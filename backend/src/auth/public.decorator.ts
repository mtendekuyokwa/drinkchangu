import { SetMetadata } from '@nestjs/common';

export const IS_PUBLIC = 'isPublic';

/** Skips the Firebase token check (health checks, cron with its own secret). */
export const Public = () => SetMetadata(IS_PUBLIC, true);
