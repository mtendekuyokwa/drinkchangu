import { Module } from '@nestjs/common';
import { FriendsModule } from '../friends/friends.module.js';
import { ReputationModule } from '../reputation/reputation.module.js';
import { CrewsController } from './crews.controller.js';
import { CrewsService } from './crews.service.js';

@Module({
  imports: [FriendsModule, ReputationModule],
  controllers: [CrewsController],
  providers: [CrewsService],
})
export class CrewsModule {}
