import { Global, Module } from '@nestjs/common';
import { NotificationsController } from './notifications.controller.js';
import { NotificationsService } from './notifications.service.js';
import { Notifier } from './notifier.service.js';
import { NotificationJobs } from './notification-jobs.service.js';
import { FcmPushSender, PushSender } from './push-sender.js';
import { NotifyingVerificationEvents } from './verification-events.js';

/** Global so pools, parties, the till and verification can all notify people. */
@Global()
@Module({
  controllers: [NotificationsController],
  providers: [
    { provide: PushSender, useClass: FcmPushSender },
    Notifier,
    NotificationsService,
    NotificationJobs,
    NotifyingVerificationEvents,
  ],
  exports: [Notifier, NotificationJobs, NotifyingVerificationEvents],
})
export class NotificationsModule {}
