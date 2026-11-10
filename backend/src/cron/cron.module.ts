import { Module } from '@nestjs/common';
import { PartiesModule } from '../parties/parties.module.js';
import { VerificationModule } from '../verification/verification.module.js';
import { CronController } from './cron.controller.js';

@Module({
  imports: [PartiesModule, VerificationModule],
  controllers: [CronController],
})
export class CronModule {}
