import { Module } from '@nestjs/common';
import { FirebaseService } from '../firebase/firebase.service.js';
import { CloudinaryService } from './cloudinary.service.js';
import { PhotosController } from './photos.controller.js';
import { CloudinaryProfilePhotos, ProfilePhotos } from './profile-photos.js';
import {
  CloudinaryVerificationStorage,
  FirebaseVerificationStorage,
  VerificationStorage,
} from './verification-storage.js';

/** Photos live on Cloudinary when CLOUDINARY_URL is set, else Firebase Storage. */
@Module({
  controllers: [PhotosController],
  providers: [
    CloudinaryService,
    {
      provide: VerificationStorage,
      inject: [CloudinaryService, FirebaseService],
      useFactory: (cloudinary: CloudinaryService, firebase: FirebaseService) =>
        cloudinary.enabled
          ? new CloudinaryVerificationStorage(cloudinary)
          : new FirebaseVerificationStorage(firebase),
    },
    { provide: ProfilePhotos, useClass: CloudinaryProfilePhotos },
  ],
  exports: [VerificationStorage, ProfilePhotos],
})
export class StorageModule {}
