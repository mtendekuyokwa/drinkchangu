import { Module } from '@nestjs/common';
import { ChatModule } from '../chat/chat.module.js';
import { ReputationModule } from '../reputation/reputation.module.js';
import { FriendsModule } from '../friends/friends.module.js';
import { PoolsController } from './pools.controller.js';
import { PoolsService } from './pools.service.js';

@Module({
  imports: [ChatModule, ReputationModule, FriendsModule],
  controllers: [PoolsController],
  providers: [PoolsService],
  exports: [PoolsService],
})
export class PoolsModule {}
