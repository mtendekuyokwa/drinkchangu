# Drinkchangu — Product & Technical Spec

Status: agreed design (grilling session, 2026-11-10). Nothing built yet beyond the Flutter scaffold.

## 1. What it is

A Tinder-inspired app for people in Malawi to **pool money for alcohol and drink it together**. Users swipe on *pools* (a drink at a venue price, with the members already in). Pools turn into live *parties* that others can join for the next round. Currency: **MWK**.

## 2. Onboarding

Google sign-in (Firebase Auth), then:

1. **Date of birth.** Under 18 is blocked. User also ticks an 18+ terms checkbox.
2. **Favourite drinks.** Pick categories (Gin, Whisky, Beer, Wine, Vodka, Brandy, …), optionally star specific brands.
3. **Typical budget per round** (e.g. up to 10k / 10–25k / 25k+ MWK). Used for deck ranking and suggested pledge.
4. **Location permission** (GPS, for nearby pools).

Verification is **not** part of onboarding. It is offered only when it matters (see §6).

## 3. Profile

Name, photo (from Google, changeable), age, short bio, favourite drinks, verification badge (`Unverified` / `Verification pending` / `Verified`), reliability score (e.g. "9/10 showed").

## 4. Pools

### Starting one — "I'm in the mood"
1. User taps **I'm in the mood** and picks the drinks they're open to.
2. App first shows **existing nearby pools** for those drinks to swipe on.
3. If none fit, they create **one pool**:
   - drink + price from a venue (e.g. Gordon's Gin, 45,000, at Chipiku)
   - **buy-at venue** (bar or shop)
   - **meet-at spot**: from the venue list, or "Private place" (§4.4)
   - **meetup time**: quick picks In 1 hour / Tonight 7pm / Custom, up to 3 days ahead
   - **max group size**
   - optional **verified-only** restriction
4. **Alerts:** users within the GPS radius whose favourites include that drink *category* get a notification. Rate-limited to a few per day, can be muted, and verified users get them first.

### Joining
- **Swipe right** joins instantly (unless the pool is verified-only and the user isn't verified, in which case it's locked with "Get verified to join").
- **Swipe left** skips for now, and the pool may reappear later.
- Tapping a card shows full details: drink, venue(s), pledges, members (with verified badges), time.
- Pledge **any amount, with no minimum** (decided 2026-11-10; the earlier "price ÷ max group size" minimum was dropped). Suggested amount based on the user's budget. Reliability scores and the group handle free-riders.
- Pool closes to new members when **fully funded or full** (max group size), whichever comes first.
- **Underfunded at meetup time:** it goes ahead anyway, and members top up at the venue.

### Leaving & removal
- Members can leave or lower their pledge freely until **2 hours before the meetup**. Leaving after that counts as a no-show. Raising a pledge is allowed any time.
- The host or co-host can **remove a member only before the meetup starts and before that member has paid**.
- **The host can stop the pool at any time** with one tap and an optional reason (Plans changed / Not enough people / Venue closed / Something came up). Every member is notified straight away. No money moves in the app, so there is nothing to refund. Stopping doesn't affect anyone's reliability score.

### Where people drink
- Bars: buy and drink at the same venue.
- Shops (e.g. Chipiku): group meets at the shop, pays together, then goes to the meet-at spot.
- **Private place** meet-at spots are allowed only in verified-only pools. The card shows a warning, and the exact address is visible to members only.

### At the till
- When the group meets at the buy-at venue, each member taps **"I'm here"**. Everyone sees who has arrived and who's on the way.
- **Price check:** if the till price differs from the listed price, the difference is split evenly across members (e.g. 46,500 vs 45,000 → +250 each). Members accept, or the host swaps the drink. The confirmed price updates the venue's price list.
- The screen shows **each person's exact amount** and the total at the till.
- **Someone missing / short:** the host picks one option and everyone sees it instantly:
  1. Split the missing share among those present (the absent member is marked a no-show).
  2. Wait 10 more minutes (the missing member gets a "we're at the till" ping).
  3. Swap to a cheaper drink at the same till.
  4. Stop the pool (nobody pays).
- The host taps **"We've paid"** once the till is settled. Amounts are logged and everyone is pointed to the meet-at spot.
- Out of stock is handled the same way: swap the drink or stop the pool.

### Payment
No money goes through the app. Pledges are tracked, and the group pays the venue in person.

## 5. Parties & rounds

- When a pool's meetup time arrives, it becomes a **live party**.
- **Host** = pool creator, who can appoint co-hosts.
- The host can **end the party instantly** ("End now"). Open rounds close and members get the check-in and rating prompt.
- Host can toggle **open to join**.
- **Next round** = a new pool attached to the party (drink, price, time). Any member can suggest one, and the host confirms.
- Next-round pools appear in the swipe deck tagged **LIVE PARTY** and trigger the same favourite-drink alerts.

## 5b. Crews & sharing

- **Bring your crew:** when starting a pool, the creator can invite friends first. They choose how many spots stay **open to people nearby** (0 = friends-only, hidden from the deck). Open spots go into the deck only after the invites are sent.
- **Friends** = people you've been in a pool with, or people who joined through your link.
- **Share links:** every pool has a link (e.g. `drinkchangu.app/p/4xk9`) with a preview card showing the drink, spots, route and how full it is. **Share to WhatsApp** is the main share action. Opening the link for someone without the app leads to install, then straight to that pool.
- **Drink again:** after check-in, if everyone rated each other 4+ stars, the app offers to **save the group as a crew**.
- **Crews** have a name and members, and the members' average rating is shown. **Start a round** with a crew pre-invites them. When a member starts a pool, **the crew is pinged before anyone else nearby**.

## 6. Verification

- Optional, but pushed hard: **"Become verified to get better matches."**
- Submit **ID** (upload or camera) + **selfie (live camera only, no gallery)**.
- Stored in a private Firebase Storage bucket (admin-read only). Deleted after a decision, and only the result is kept.
- Admin reviews manually: the face matches the ID, and the date of birth matches and is 18+.
- **Perks:** verified users' pools rank higher in decks, verified users get alerts first, and they can access verified-only pools.
- **Unverified users can do everything else**, with a visible badge.
- **When it's offered (never during onboarding):**
  1. **Tapping the "Unverified" badge** on your profile opens the verify screen.
  2. **About to join a pool** (swiping right while unverified): a sheet asks "Join as verified?", shows how many members are verified, and offers **"Verify, then join"** (your spot is held while you verify) or **"Join anyway, unverified"**.
  3. A **verified-only pool** shows the same sheet, but without "Join anyway".
- No other nudges: no deck cards, no banners.

## 7. Coordination & trust

- **In-app group chat** per pool/party (Firestore). Phone numbers are never exposed.
- **Post-meetup check-in:** members mark who showed up and paid, which feeds the reliability score.
- **Ratings:** in the same check-in, members rate each person who came, 1–5 stars. Ratings are anonymous, and each profile shows the average and count (e.g. "★ 4.9 from 10 ratings"). The average stays hidden until someone has 3 ratings, so nobody can work out who gave which. Check-ins stay open, and editable, for a week after the meetup. Members marked absent at the till can't rate. Pool cards show the crew's average. No-shows can't be rated, and people can't rate themselves.
- **Report** users to the admin.
- **Gender features:** not in v1.

## 8. Venues & prices

- Seeded by the admin from online sources (bars, lodges, shops like Chipiku), with drink menus and prices.
- Users can add venues and prices. These are usable immediately with an **unverified** badge. Others can confirm or correct them, and the admin can edit or remove them.

## 9. Notifications (FCM)

Someone joined or pledged in your pool · new chat message · pool funded · meetup reminder (1h before) · leave cutoff · post-meetup check-in · verification result · new pool near you matching your favourites (rate-limited).

## 10. Location

Any city in Malawi. Pools are filtered by **GPS radius** from the user.

## 11. Architecture

| Piece | Choice |
|---|---|
| Mobile app | Flutter, **Android first** (iOS later). Desktop/web folders ignored. |
| Design | **Material 3 Expressive**, like `~/flocki/bunpod`: Google Sans, `motor` springs, reuse bunpod's `expressive_*` and `material_shapes` packages. **forui is dropped.** |
| State | `provider` package (ChangeNotifier + MultiProvider) |
| App infra | `imosys_flutter_package` for config/API (`ImosysConfig`) |
| Auth | Firebase Auth (Google sign-in) |
| API | NestJS on **Vercel** (serverless) |
| DB | **Turso** (hosted SQLite / libSQL) |
| Chat | Firestore. NestJS mirrors pool membership into each chat doc via the Admin SDK, and security rules check `request.auth.uid` against it. |
| Files | Firebase Storage (private bucket for ID/selfies) |
| Push | Firebase Cloud Messaging |
| Scheduled jobs | Vercel Cron (reminders, cutoffs, meetup start → party, check-in prompts) |
| Geo queries | lat/lng bounding box in SQL, then exact Haversine distance in NestJS |
| Admin | Separate web dashboard (verification queue, venues/prices, reports) |

## 12. Flutter folder layout (Imosys style, as in `~/flocki/seance`)

```
lib/
  main.dart
  constants/        app_theme.dart, app_sizes.dart, endpoints.dart, strings.dart, …
  common/widgets/
  feature_<name>/
    functions/
    models/
    providers/
    screens/
    widgets/
```

Likely features: `feature_login`, `feature_onboarding`, `feature_discover` (deck + mood), `feature_pool`, `feature_party`, `feature_chats`, `feature_profile`, `feature_verification`, `feature_venues`, `feature_settings`.

## 13. Backend notes (as built)

- **Verification upload:** the app gets two signed upload links, uploads the ID and the camera selfie, then submits with the time the selfie was taken (must be under 10 minutes old). An under-18 finding suspends the account. Photos are deleted after review, and abandoned uploads after 24 hours.
- **Chat pushes:** the sender's app calls the API after posting to Firestore. Each person gets at most one chat push per pool every 2 minutes.
- **Drink alerts:** crew invites go out straight away, verified fans hear 2 minutes later, everyone else 10 minutes later, at most 3 a day each.
- **Blocking** works both ways: pools, friends, invites and alerts. **Reports** are limited to 10 a day, and admins can dismiss them, act on them and ban.
- **Account deletion** anonymises the person, so other people's pool history still adds up.
