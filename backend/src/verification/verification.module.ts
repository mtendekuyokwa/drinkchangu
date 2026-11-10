import { Module } from '@nestjs/common';
import { StorageModule } from '../storage/storage.module.js';
import {
  AdminVerificationController,
  VerificationController,
} from './verification.controller.js';
import {
  VerificationEvents,
  VerificationService,
} from './verification.service.js';
import { NotifyingVerificationEvents } from '../notifications/verification-events.js';

@Module({
  imports: [StorageModule],
  controllers: [VerificationController, AdminVerificationController],
  providers: [
    VerificationService,
    { provide: VerificationEvents, useExisting: NotifyingVerificationEvents },
  ],
  exports: [VerificationService],
})
export class VerificationModule {}
