import { Module } from '@nestjs/common';
import { CheckInController } from './checkin.controller.js';
import { ReputationService } from './reputation.service.js';

@Module({
  controllers: [CheckInController],
  providers: [ReputationService],
  exports: [ReputationService],
})
export class ReputationModule {}
