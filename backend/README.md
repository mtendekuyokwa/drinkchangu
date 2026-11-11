# Drinkchangu API

NestJS backend for the Drinkchangu app. Product rules live in [`../docs/SPEC.md`](../docs/SPEC.md).

- **NestJS 12** (ESM) with **Prisma 7** on **libSQL**: a local SQLite file in development, **Turso** in production
- **Firebase Auth**: every request carries a Firebase ID token (`Authorization: Bearer <token>`)
- **Firestore** holds pool chat; this API keeps each chat's member list in sync
- **zod** validates every body and query
- Runs locally with `nest start`, and on **Vercel** as one serverless function (`api/index.ts`)

## Getting started

```bash
cp .env.example .env          # fill in the Firebase service account
npm install                   # also generates the Prisma client
npm run db:migrate            # creates dev.db from prisma/migrations
npm run db:seed               # optional: sample Lilongwe venues (placeholder data)
npm run start:dev             # http://localhost:3000
```

| Command | What it does |
|---|---|
| `npm test` | Unit tests (pool rules, age, geo) |
| `npm run test:e2e` | API tests against a fresh temporary SQLite file, with Firebase faked |
| `npm run lint` / `npm run format` / `npm run typecheck` | oxlint, prettier, tsc |
| `npm run build` | Compiles to `dist/` |

## Development database (libSQL through ngrok)

The shared dev database is a libSQL server (`sqld`, the same engine as Turso) running on this machine, reached through an ngrok tunnel. The phone, a teammate or a Vercel preview can all use it.

```bash
npm run db:token              # first time: makes keys in .data/ and prints a 90-day token
npm run db:server             # sqld on 127.0.0.1:8381 (override with SQLD_PORT)
npm run db:tunnel             # ngrok https URL -> put it in DATABASE_URL
npm run db:deploy:remote      # applies prisma/migrations through the tunnel (safe to rerun)
SEED_DATABASE_URL=http://127.0.0.1:8381 npm run db:seed   # optional sample venues
```

- **Every request needs the token.** Without it the server answers 401, because an ngrok URL is public. Keys and the database file live in `.data/` (git-ignored). Run `npm run db:token` again for a new token when it expires.
- **The URL changes each time ngrok restarts**, unless you claim your free static domain in the ngrok dashboard and run `ngrok http --url=<name>.ngrok-free.app 127.0.0.1:8381`.
- **It only works while this computer, `sqld` and the tunnel are running.** Use it for development, never as the production database.
- The Prisma CLI keeps using `PRISMA_CLI_DATABASE_URL` (a local file) to write migrations. `db:deploy:remote` then applies them to the remote database and records them in `_drinkchangu_migrations`.
- `src/network.ts` gives Node more time per address when connecting. Without it, Node gives up on the ngrok edge from this network after 250 ms.

## Layout

```
src/
  config/         env schema (zod); the app refuses to boot with bad env
  prisma/         PrismaService (libSQL adapter)
  firebase/       firebase-admin wrapper (tokens, Firestore, Storage, FCM)
  auth/           global Firebase guard (+ banned check), @Public, @Member / @AppUser / @Identity
  common/         zod pipe, geo helpers, error helper, rate limiting
  users/          sign-up, onboarding (18+), profile
  venues/         venues, prices, price confirmations
  pools/          pool rules, deck, joining, invites, share links
  parties/        parties and rounds
  till/           "At the till": arrivals, price check, shortfalls, paid
  reputation/     check-in, ratings, reliability
  friends/        who counts as a friend
  crews/          crews and "Drink again"
  chat/           Firestore chat membership sync
  verification/   ID + live selfie, admin review
  storage/        signed Cloudinary uploads for verification and profile photos
  notifications/  devices, inbox, pushes, scheduled reminders and drink alerts
  safety/         blocking and reporting
  admin/          admin guard and the dashboard API
  account/        account deletion
  cron/           the scheduled job
api/index.ts      Vercel entry point
prisma/           schema, migrations, dev seed
scripts/          dev database (sqld) token and server, remote migrations
test/             e2e tests (fresh temp SQLite per run; Firebase, Storage and FCM faked)
```

Business rules are pure functions in `src/pools/pool.rules.ts`, unit-tested without a database. Services load data, call a rule, then write. Every response uses the iMoSyS envelope that the app's `ImosysAPI` reads (`src/common/envelope.ts`):

```json
{ "status": 1, "data": { "...": "payload" }, "msg": "OK" }
{ "status": 0, "data": null, "msg": "No spots left.", "code": "POOL_FULL" }
```

The app switches on `code` and can show `msg`. Validation failures also carry `issues`. Errors that don't come from a rule get a default code: `VALIDATION_FAILED`, `AUTH_REQUIRED`, `FORBIDDEN`, `NOT_FOUND`, `RATE_LIMITED` or `INTERNAL`. The endpoint tables below describe `data`.

## API (v1)

All routes are under `/v1` except `/health`. Every route except `/health` needs a Firebase ID token.

| Method | Path | Notes |
|---|---|---|
| GET | `/health` | Public. Checks the database. |
| GET | `/v1/me` | Call after Google sign-in. Creates the account the first time. |
| PUT | `/v1/me/onboarding` | Birthday (18+), drinks, budget, location. Unlocks everything else. |
| PATCH | `/v1/me` | Name, bio, photo, budget, radius, alerts, favourites |
| POST | `/v1/me/photo` | A signed Cloudinary upload for a new profile photo (same shape as the verification uploads). Upload, then save Cloudinary's `secure_url` with `PATCH /v1/me { photoUrl }`. |
| PUT | `/v1/me/location` | Latest GPS position |
| GET | `/v1/users/:id` | Public profile (age, never the birthday) |
| GET | `/v1/venues/nearby?lat&lng&radiusKm&type&category` | Venues with prices, closest first |
| GET | `/v1/venues/:id` | One venue with prices |
| POST | `/v1/venues` | Add a venue (starts unverified) |
| POST | `/v1/venues/:id/prices` | Report a price (same price = confirm, new price = reset to unverified) |
| POST | `/v1/venues/prices/:priceId/confirm` | A second person confirming verifies it |
| GET | `/v1/pools/feed?lat&lng&radiusKm&categories=GIN,BEER` | The swipe deck: verified hosts first, then favourite drinks, soonest, closest |
| POST | `/v1/pools` | Start a pool from a venue price |
| GET | `/v1/pools/:id` | Details. Members also see the private address and their own pledge. |
| POST | `/v1/pools/:id/join` | Swipe right with `{ pledgeMwk }`. `403 VERIFICATION_REQUIRED` for verified-only pools. |
| POST | `/v1/pools/:id/skip` | Swipe left (hidden for 6 hours) |
| PATCH | `/v1/pools/:id/pledge` | Raise any time, lower until 2 hours before |
| POST | `/v1/pools/:id/leave` | Free until 2 hours before, then it counts as a late leave |
| DELETE | `/v1/pools/:id/members/:userId` | Host/co-host, before the meetup, only if unpaid |
| POST | `/v1/pools/:id/stop` | Host only, any time. Optional `{ reason }`. Closes the chat. |
| GET | `/v1/me/pools` | `{ live, upcoming, hosting, past }` |
| POST | `/v1/pools/:id/start` | Host: start the party (up to 2 hours early). The pool becomes round 1. |
| GET | `/v1/parties/:id` | Party: venue, people, rounds (suggestions only shown to hosts and the suggester) |
| PATCH | `/v1/parties/:id` | Host: `{ openToJoin }`, `{ cohostUserId }` |
| POST | `/v1/parties/:id/rounds` | Host/co-host post a round; anyone else suggests one (`PROPOSED`) |
| POST | `/v1/parties/:id/rounds/:poolId/confirm` | Host/co-host confirm a suggestion |
| DELETE | `/v1/parties/:id/rounds/:poolId` | Host/co-host decline a suggestion |
| POST | `/v1/parties/:id/end` | Host: "End now". Every round ends and the chat closes. |
| POST | `/v1/parties/:id/leave` | Leave the party |
| GET | `/v1/pools/:id/till` | Who's here, till price, each person's exact amount |
| POST | `/v1/pools/:id/till/arrive` | "I'm here" |
| PUT | `/v1/pools/:id/till/price` | Host/co-host: `{ tillPriceMwk }`. The difference is split evenly and the venue price is updated. |
| POST | `/v1/pools/:id/till/resolve` | Host/co-host: `SPLIT`, `WAIT`, `SWAP { venuePriceId }` or `STOP` |
| POST | `/v1/pools/:id/till/paid` | Host/co-host: "We've paid". Logs what each person paid. |
| GET | `/v1/pools/:id/checkin` | "How was the crew?": everyone else, what the till already knows, your earlier answers |
| PUT | `/v1/pools/:id/checkin` | `{ reports: [{ userId, came, stars? }] }`. Open for a week after the meetup, and can be changed. |
| GET | `/v1/me/friends` | People you've been in a pool with (and crewmates), most recent first |
| POST | `/v1/pools/:id/invites` | Host/co-host: `{ userIds }` (friends only). Invited people skip the deck limit. |
| GET | `/v1/me/invites` | Pending invites to pools you can still join |
| POST | `/v1/pools/:id/invites/decline` | Decline an invite |
| GET | `/v1/pools/:id/share` | Members: `{ code, url, message }` for WhatsApp |
| GET | `/v1/share/:code` | **Public** link preview: drink, venues, how full, spots left. No names. |
| GET | `/v1/pools/by-code/:code` | The app opening a share link. Join with `{ pledgeMwk, shareCode }`. |
| GET | `/v1/me/crews` | Your crews with members, crew rating and when you were last out together |
| POST | `/v1/crews` | `{ name, memberIds }` (friends only, 2–20 people) |
| PATCH | `/v1/crews/:id` | Owner: `{ name?, addMemberIds?, removeMemberIds? }` |
| DELETE | `/v1/crews/:id` | Owner deletes the crew |
| POST | `/v1/crews/:id/leave` | Leave a crew |
| GET | `/v1/pools/:id/drink-again` | `{ eligible, people }`: eligible when everyone who came rated each other 4+ |
| POST | `/v1/pools/:id/save-crew` | `{ name }`: saves the people who came as a crew |
| GET | `/v1/me/verification` | Badge status and the latest try (with the reject reason) |
| POST | `/v1/me/verification` | Start: two signed uploads (ID and selfie). Each is `{ url, method, headers, fields, fileField? }`: Cloudinary is a multipart `POST` of `fields` plus the photo in `fileField`; Firebase Storage is a `PUT` with `headers`. 3 tries a week. |
| POST | `/v1/me/verification/:id/submit` | `{ selfieTakenAt }`. Both photos must be uploaded; the selfie must be under 10 minutes old. |
| PUT | `/v1/me/devices` | `{ token, platform }`: the phone's FCM token, after sign-in and on refresh |
| DELETE | `/v1/me/devices/:token` | On sign-out |
| GET | `/v1/me/notifications?before=` | Newest 50, `unread`, and `drinkAlerts: { today, limit }` |
| POST | `/v1/me/notifications/read` | `{ ids }` or `{}` for all |
| POST | `/v1/pools/:id/chat/ping` | `{ preview }`: the app calls this after writing a Firestore chat message (one push per pool per 2 minutes per person) |
| POST / DELETE | `/v1/users/:id/block` | Block / unblock (both ways: pools, friends, invites, alerts) |
| GET | `/v1/me/blocks` | People you blocked |
| POST | `/v1/reports` | `{ userId, poolId?, reason, note?, block? }`, 10 a day |
| DELETE | `/v1/me` | `{ "confirm": "DELETE" }`: anonymises the account, stops hosted pools, deletes the Firebase sign-in |
| GET | `/v1/cron/tick` | Vercel Cron only (`Bearer $CRON_SECRET`): starts due meetups, ends parties after 12 hours |

When creating a pool, `publicSpots` sets how many people can join from the deck (leave it out for every spot, or 0 for friends only), and `invite: { userIds?, crewId? }` invites friends or a whole crew straight away. Joins are recorded as `HOST`, `INVITE`, `LINK` or `DECK`, and only `DECK` joins count against `publicSpots`.

Round pools are ordinary pools with `partyId` set, so joining, pledging and the till all work the same way. Joining a round also joins the party. The party keeps using the first pool's chat.

At the till, extra costs (a higher price, a missing person's share, or a pool that was short) are split evenly. A cheaper swap lowers everyone's amount in proportion to their pledge. Amounts always add up exactly (`src/till/till.rules.ts`).

## Admin API (web dashboard)

Every `/v1/admin/*` route needs a Firebase uid listed in `ADMIN_FIREBASE_UIDS` (and an account: call `GET /v1/me` once).

| Method | Path | Notes |
|---|---|---|
| GET | `/v1/admin/stats` | Users, queues (verifications, reports, unverified venues), pools and live parties |
| GET | `/v1/admin/verifications` | Waiting list, oldest first |
| GET | `/v1/admin/verifications/:id` | Name, birthday, age, and the two photos as signed links (5 minutes on Firebase Storage; Cloudinary links stop working once the photos are deleted after review) |
| POST | `/v1/admin/verifications/:id/approve` | Verifies the person; photos are deleted |
| POST | `/v1/admin/verifications/:id/reject` | `{ reason, note? }`. `UNDER_AGE` also suspends the account. Photos are deleted. |
| GET | `/v1/admin/reports?status=OPEN` | With reporter, subject (and how often they've been reported) and the pool |
| POST | `/v1/admin/reports/:id/resolve` | `{ outcome: DISMISSED \| ACTIONED, note?, ban? }` |
| GET | `/v1/admin/users?q=` · `/v1/admin/users/:id` | Search; detail with counts, rating and reliability |
| POST | `/v1/admin/users/:id/ban` · `/unban` | `{ reason }`. A ban stops their open pools (members are told), takes them out of pools, signs out their phones. Admins can't be banned. |
| GET | `/v1/admin/venues?verified=false&q=` | Venues with prices and who added them |
| PATCH / DELETE | `/v1/admin/venues/:id` | Edit or verify; delete only if no pool uses it |
| PATCH / DELETE | `/v1/admin/prices/:id` | Edit or verify a price; delete |

## Notifications

Everything pushed through FCM is also saved for the in-app list. The scheduled job (`/v1/cron/tick`) sends:
- the meetup reminder an hour before
- "last chance to back out for free" in the 15 minutes before the 2-hour cutoff
- **drink alerts** to people nearby whose favourites include the drink: verified people 2 minutes after a pool is posted (the crew's invites go out at once), everyone else after 10 minutes, at most 3 a day each, never for friends-only pools, and never to people who muted alerts or are blocked by the host

Events send the rest: joined, glass full, stopped (with reason), removed, invited, round suggested or posted, "your crew is at the till", "How was the crew?" when a party ends, and verification results. Dead FCM tokens are removed automatically.

## Safety

- **Rate limits:** `RATE_LIMIT_PER_MINUTE` (default 120) per signed-in person, stricter on verification starts, reports, new venues, chat pings and the public share preview. They live in memory, so on Vercel each warm instance counts separately; the hard limits are in the rules (3 verification tries a week, 10 reports a day, 3 drink alerts a day).
- Security headers via `helmet`. Suspended accounts get `403 BANNED` on every route.

## Photos (Cloudinary)

Set `CLOUDINARY_URL` (dashboard → API Keys). Phones upload straight to Cloudinary with parameters this API signs, so bytes never pass through the API and nobody can choose their own file name:

- **Verification photos** are `authenticated` assets at `verifications/<user>/<request>/{id,selfie}`. They can only be viewed through signed URLs the admin endpoints hand out, and they're deleted on approve, reject and account deletion.
- **Profile photos** are public at `profilePhotos/<user>/<random>`, shrunk to 1080px on upload. Account deletion removes the whole folder.

Without `CLOUDINARY_URL`, verification falls back to Firebase Storage (`FIREBASE_STORAGE_BUCKET`, Blaze plan) and `POST /v1/me/photo` answers `503 PHOTOS_UNAVAILABLE`.

## Firebase setup

- **Firestore:** pool chat. Deploy `../firestore.rules` (`firebase deploy --only firestore:rules`).
- **Messaging:** enable FCM. The app registers its token with `PUT /v1/me/devices`.

## Reputation

Profiles, pool members and deck cards carry `rating` (`{ average, count }`) and `reliability` (`{ showed, total }`).
- **Showed up?** Leaving inside the 2-hour cutoff or being marked absent at the till counts as a no-show. Tapping "I'm here" counts as showing. Otherwise the crew's check-ins decide by majority, and a tie doesn't count.
- **Ratings are anonymous.** The API never says who gave what, and `average` stays `null` until someone has 3 ratings.
- Cards show `crewRating`, the average of the members' visible ratings.

## Firestore chat rules

The API writes `poolChats/{poolId}` = `{ memberUids, closed }` on every membership change. Lock messages to members:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /poolChats/{poolId} {
      allow read: if request.auth.uid in resource.data.memberUids;
      allow write: if false; // only the API writes this document
      match /messages/{messageId} {
        function chat() { return get(/databases/$(database)/documents/poolChats/$(poolId)).data; }
        allow read: if request.auth.uid in chat().memberUids;
        allow create: if request.auth.uid in chat().memberUids && !chat().closed
                      && request.resource.data.senderUid == request.auth.uid;
      }
    }
  }
}
```

## Deploying to Vercel + Turso

1. Create the database: `turso db create drinkchangu`, then `turso db show drinkchangu --url` and `turso db tokens create drinkchangu`.
2. Apply migrations to Turso: set `DATABASE_URL`/`DATABASE_AUTH_TOKEN` to Turso and run `npm run db:deploy:remote -- --dry-run`, then `npm run db:deploy:remote`. It applies each folder in `prisma/migrations` once, in order, and refuses to continue if an applied migration was edited. Try every migration on the ngrok dev database first.
3. In Vercel, set the project root to `backend/` and add the env vars from `.env.example` (`DATABASE_URL=libsql://…`, `DATABASE_AUTH_TOKEN`, the Firebase service account).
4. Deploy. `vercel.json` routes every path to `api/index.ts`, which reuses one Nest app per warm instance.
5. Set `CRON_SECRET` in Vercel. `vercel.json` runs `/v1/cron/tick` every 5 minutes. **This needs a Vercel Pro plan; Hobby only allows one run a day.** On Hobby, hosts can still start parties themselves (`POST /v1/pools/:id/start`), or an external scheduler can call the tick with the secret.

## Known limits

- Chat pushes depend on the app calling `/v1/pools/:id/chat/ping` after each message, because chat lives in Firestore. A Firestore-triggered Cloud Function could replace this later.
- The "live selfie" check is the selfie time plus admin review; the app must use the camera only, with no gallery.
- Running the scheduled job every 5 minutes needs Vercel Pro (Hobby runs it once a day).
