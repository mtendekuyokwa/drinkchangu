# Drinkchangu

Pool money with people nearby, buy the bottle, drink it together. Flutter app (Android first) in `lib/`, NestJS backend in `backend/` (see `backend/README.md`), product spec in `docs/SPEC.md`.

## Run it now (demo data)

Until Firebase is configured the app runs on an in-memory demo backend (`lib/common/functions/demo/`): you can sign in, onboard, swipe, join, start pools, parties, the till, check-ins, crews, chat and verification without any server. A "Demo data" pill shows on Discover.

```sh
flutter run                       # demo automatically while Firebase isn't set up
flutter run --dart-define=DEMO=true   # force the demo even once it is
```

## Run against the real backend

1. **Firebase project** (the same one the backend uses):
   ```sh
   dart pub global activate flutterfire_cli
   flutterfire configure --platforms=android --android-package-name=tech.mtende.drinkchangu
   ```
   This adds `android/app/google-services.json` and the Gradle plugin. Keep `google-services.json` out of public repos if you prefer, but it isn't a secret.
2. **Google sign-in:** enable Google in Firebase Auth, add your debug and release SHA-1 fingerprints to the Android app in Firebase (`cd android && ./gradlew signingReport`), and copy the **Web** OAuth client ID.
3. **Firestore:** create the database and paste the chat rules from `backend/README.md` ("Firestore chat rules").
4. **Cloud Messaging:** nothing extra on Android; the app asks for notification permission on first launch.
5. Run with the API and client ID:
   ```sh
   flutter run \
     --dart-define=API_BASE_URL=https://your-api.vercel.app \
     --dart-define=GOOGLE_SERVER_CLIENT_ID=1234-abc.apps.googleusercontent.com
   ```
   An emulator reaches a backend on your machine at `http://10.0.2.2:3000` (the default).

## How it's built

- `provider` for state, Imosys folder layout (`lib/feature_<name>/{functions,models,providers,screens,widgets}`), all text in `lib/constants/strings.dart`.
- Every API call goes through `ApiClient`: `ImosysApiClient` wraps the vendored `packages/imosys_flutter_package` (it passes the backend's error `code` through), `DemoServer` stands in for it in demo mode. Add new endpoints to both.
- Look: the editorial lime/black designs; Inter Tight is bundled (`assets/fonts`, SIL OFL), drinks are the hand-drawn SVGs in `assets/drinks`.

## Tests

```sh
flutter analyze
flutter test
flutter test --run-skipped --update-goldens --tags screenshots   # renders screens to test/screens/goldens/
```

## Not built yet

- Adding a venue or reporting a price from the app (`POST /v1/venues`, `/prices`); the backend supports it.
- Opening shared pool links (`/p/<code>`) into the app (Android App Links + `GET /v1/pools/by-code/:code`).
- Profile photos (the API takes a `photoUrl`; there's no upload flow yet).
- iOS setup.
