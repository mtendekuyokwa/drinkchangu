# Drinkchangu

Tinder-inspired Flutter app (Malawi, MWK) where nearby people pool money for alcohol and drink together. **Read `docs/SPEC.md` first. It is the agreed product and technical design.**

## Conventions (Flutter app)
- Android first. Design is the editorial lime/black look from the approved canvas screens (not M3 Expressive, no forui): `AppTheme` colours, Inter Tight 300/700 two-weight headlines, white cards on `#F3F3F1`, lime/butter tilted stickers, hand-drawn drink SVGs in `assets/drinks/`.
- State: `provider` package (ChangeNotifier).
- Folder layout follows the Imosys style from `~/flocki/seance`: `lib/feature_<name>/{functions,models,providers,screens,widgets}`, `lib/common/{functions,models,widgets}/`, `lib/constants/`. User-facing text lives in `constants/strings.dart`.
- All API calls go through `ApiClient` (`lib/common/functions/api_client.dart`): `ImosysApiClient` wraps `ImosysAPI` (vendored in `packages/imosys_flutter_package`, which passes the backend's `code` through). Parse with `ApiResponse.parse` and switch on `ApiResult.code`.
- Demo mode: until Firebase is configured (`flutterfire configure` adds google-services.json) or with `--dart-define=DEMO=true`, `AppServices` runs on `DemoServer`, an in-memory backend that returns the same payload shapes. When you add an endpoint to the app, add it to `lib/common/functions/demo/demo_routes.dart` too.
- Run `flutter analyze` and `flutter test`. For a visual check, `flutter test --run-skipped --update-goldens --tags screenshots` renders screens to `test/screens/goldens/`.

## Backend (`backend/`)
- NestJS 12 (ESM) + Prisma 7 on libSQL (SQLite locally, Turso in prod) + Firebase Auth/Firestore, deployed to Vercel. See `backend/README.md`.
- Pool business rules are pure functions in `backend/src/pools/pool.rules.ts`. Change them there and test them in `pool.rules.spec.ts`.
- Responses use the iMoSyS envelope: `{ status: 1, data, msg }` or `{ status: 0, data: null, msg, code }` (`src/common/envelope.ts`). The Flutter app switches on `code`. E2E tests unwrap it in `test/test-app.ts`.
- Run `npm test`, `npm run test:e2e`, `npm run lint` and `npm run typecheck` in `backend/` before calling backend work done.
- Prisma blocks destructive commands (`db push --force-reset`, `migrate reset`) when run by an AI agent. The e2e suite uses a fresh temp DB instead, so never work around that block.
- Migrations: `npx prisma migrate dev --name <x>` then `npx prisma generate`. If migrate dev stops on a warning it can't confirm non-interactively, check that the change is safe, write the SQL with `prisma migrate diff --from-config-datasource --to-schema prisma/schema.prisma --script` into a new `prisma/migrations/<timestamp>_<name>/migration.sql`, then run `prisma migrate deploy`.
- After editing `schema.prisma` with a script, grep for the new fields: `prisma format` re-aligns columns, so text-anchor edits can silently miss.
- Dev database: `sqld` (libSQL) on 127.0.0.1:8381, exposed through ngrok, token required. See "Development database" in `backend/README.md`. Apply migrations to it with `npm run db:deploy:remote`. Tests never touch it; they use a temp SQLite file.
