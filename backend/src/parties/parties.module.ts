import { Module } from '@nestjs/common';
import { ChatModule } from '../chat/chat.module.js';
import { PoolsModule } from '../pools/pools.module.js';
import { PartiesController } from './parties.controller.js';
import { PartiesService } from './parties.service.js';

@Module({
  imports: [ChatModule, PoolsModule],
  controllers: [PartiesController],
  providers: [PartiesService],
  exports: [PartiesService],
})
export class PartiesModule {}
