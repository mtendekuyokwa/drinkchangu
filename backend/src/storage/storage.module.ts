import { Module } from '@nestjs/common';
import {
  FirebaseVerificationStorage,
  VerificationStorage,
} from './verification-storage.js';

@Module({
  providers: [
    { provide: VerificationStorage, useClass: FirebaseVerificationStorage },
  ],
  exports: [VerificationStorage],
})
export class StorageModule {}
