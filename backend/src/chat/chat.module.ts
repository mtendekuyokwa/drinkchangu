import { Module } from '@nestjs/common';
import { ChatMembership } from './chat-membership.service.js';
import { FirestorePoolChatSync, PoolChatSync } from './pool-chat-sync.js';

@Module({
  providers: [
    { provide: PoolChatSync, useClass: FirestorePoolChatSync },
    ChatMembership,
  ],
  exports: [PoolChatSync, ChatMembership],
})
export class ChatModule {}
