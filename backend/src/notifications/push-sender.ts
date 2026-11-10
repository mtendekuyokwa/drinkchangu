import { Injectable } from '@nestjs/common';
import { FirebaseService } from '../firebase/firebase.service.js';

export interface PushMessage {
  title: string;
  body: string;
  /** Small string map the app uses to open the right screen. */
  data: Record<string, string>;
}

/** Sends pushes and reports which device tokens are dead. */
export abstract class PushSender {
  abstract send(
    tokens: string[],
    message: PushMessage,
  ): Promise<{ deadTokens: string[] }>;
}

const DEAD = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
]);

@Injectable()
export class FcmPushSender extends PushSender {
  constructor(private readonly firebase: FirebaseService) {
    super();
  }

  async send(tokens: string[], message: PushMessage) {
    const deadTokens: string[] = [];
    // FCM takes at most 500 tokens per call.
    for (let i = 0; i < tokens.length; i += 500) {
      const batch = tokens.slice(i, i + 500);
      const result = await this.firebase.messaging().sendEachForMulticast({
        tokens: batch,
        notification: { title: message.title, body: message.body },
        data: message.data,
        android: { priority: 'high' },
      });
      result.responses.forEach((response, index) => {
        if (
          !response.success &&
          response.error &&
          DEAD.has(response.error.code)
        ) {
          deadTokens.push(batch[index]!);
        }
      });
    }
    return { deadTokens };
  }
}
