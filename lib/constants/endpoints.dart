/// Backend routes (see backend/README.md) and the build-time settings that
/// locate the server. Pass real values with `--dart-define`, e.g.
/// `flutter run --dart-define=API_BASE_URL=https://api.drinkchangu.app
/// --dart-define=GOOGLE_SERVER_CLIENT_ID=1234-web.apps.googleusercontent.com`.
class Endpoints {
  /// The NestJS server in `backend/`. An Android emulator reaches the host
  /// machine at 10.0.2.2.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000',
  );

  /// The Google OAuth *Web* client ID from the Firebase project, so Google
  /// issues an ID token Firebase accepts.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  /// `--dart-define=DEMO=true` forces the in-memory demo backend even when
  /// Firebase is configured.
  static const bool forceDemo = bool.fromEnvironment('DEMO');

  /// Host of shared pool links (the backend's PUBLIC_WEB_URL).
  static const String shareHost = String.fromEnvironment(
    'SHARE_HOST',
    defaultValue: 'drinkchangu.app',
  );

  /// Custom scheme that opens the app without a verified domain.
  static const String appScheme = 'drinkchangu';

  static const String v1 = '/v1';
  static const String me = '$v1/me';
  static const String onboarding = '$me/onboarding';
  static const String location = '$me/location';
  static const String myPools = '$me/pools';
  static const String myFriends = '$me/friends';
  static const String myInvites = '$me/invites';
  static const String myCrews = '$me/crews';
  static const String myVerification = '$me/verification';
  static const String myDevices = '$me/devices';
  static const String myNotifications = '$me/notifications';
  static const String myBlocks = '$me/blocks';
  static const String myPhoto = '$me/photo';
  static const String users = '$v1/users';
  static const String venues = '$v1/venues';
  static const String venuesNearby = '$venues/nearby';
  static const String pools = '$v1/pools';
  static const String poolFeed = '$pools/feed';
  static const String poolsByCode = '$pools/by-code';
  static const String parties = '$v1/parties';
  static const String crews = '$v1/crews';
  static const String reports = '$v1/reports';

  static String pool(String id) => '$pools/$id';
  static String party(String id) => '$parties/$id';
  static String user(String id) => '$users/$id';
  static String venue(String id) => '$venues/$id';
  static String crew(String id) => '$crews/$id';
}
