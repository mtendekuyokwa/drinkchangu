import type { User } from '../generated/prisma/client.js';
import type { FirebaseIdentity } from '../firebase/firebase.service.js';

export interface AuthedRequest {
  identity: FirebaseIdentity;
  /** null until the user has called GET /me once. */
  appUser: User | null;
}
