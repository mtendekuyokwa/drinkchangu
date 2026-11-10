import { Injectable } from '@nestjs/common';
import type { RejectReason } from '../generated/prisma/enums.js';
import { VerificationEvents } from '../verification/verification.service.js';
import { Notifier } from './notifier.service.js';

const REASONS: Record<RejectReason, string> = {
  ID_UNREADABLE: "We couldn't read your ID. Try a sharper photo in good light.",
  FACE_MISMATCH: "Your selfie didn't match your ID. Try again in good light.",
  DOB_MISMATCH: "The birthday on your ID didn't match your profile.",
  UNDER_AGE: 'Drinkchangu is for adults 18 and over.',
  NOT_LIVE: 'The selfie has to be taken live with the camera. Try again.',
  OTHER: "We couldn't verify you this time. Try again.",
};

@Injectable()
export class NotifyingVerificationEvents extends VerificationEvents {
  constructor(private readonly notifier: Notifier) {
    super();
  }

  async decided(
    userId: string,
    approved: boolean,
    reason: RejectReason | null,
  ) {
    await this.notifier.send([userId], {
      type: 'VERIFICATION_RESULT',
      title: approved ? "You're verified" : 'Verification didn’t go through',
      body: approved
        ? 'You now show up first in decks and can join verified-only pools.'
        : REASONS[reason ?? 'OTHER'],
    });
  }
}
