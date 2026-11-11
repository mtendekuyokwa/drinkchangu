import 'package:app_links/app_links.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:imosys_flutter_package/imosys_flutter_package.dart';

import '../../constants/endpoints.dart';
import '../../feature_chat/functions/chat_gateway.dart';
import '../../feature_chat/functions/demo_chat.dart';
import '../../feature_chat/functions/firestore_chat.dart';
import '../../feature_login/functions/auth_gateway.dart';
import '../../feature_notifications/functions/push_gateway.dart';
import '../../feature_profile/functions/profile_photos.dart';
import '../../feature_login/functions/demo_auth_gateway.dart';
import '../../feature_login/functions/firebase_auth_gateway.dart';
import '../../feature_onboarding/functions/current_location.dart';
import 'api_client.dart';
import 'demo/demo_server.dart';
import 'photo_upload.dart';
import 'pick_photo.dart';

/// The backend, sign-in and location the app runs against. Live when
/// Firebase starts (after `flutterfire configure` adds google-services.json);
/// otherwise the in-memory demo, so the app is usable before Firebase exists.
class AppServices {
  AppServices({
    required this.api,
    required this.auth,
    required this.demo,
    required this.locate,
    this.upload = demoPhotoUpload,
    this.pickPhoto = imagePickerPhoto,
    ChatGateway? chat,
    this.push = const NoPush(),
    this.links,
    ProfilePhotos? photos,
  }) : chat = chat ?? _demoChat,
       photos = photos ?? DemoProfilePhotos();

  static final ChatGateway _demoChat = DemoChat();

  factory AppServices.demo() => AppServices(
    api: DemoServer(),
    auth: DemoAuthGateway(),
    demo: true,
    locate: () => currentLocation(demo: true),
    links: AppLinks().uriLinkStream,
  );

  final ApiClient api;
  final AuthGateway auth;
  final bool demo;

  /// Reads the phone's position (see [currentLocation]).
  final Future<LocationResult> Function() locate;

  /// Sends photos to storage through signed uploads.
  final PhotoUpload upload;

  /// The camera or gallery (tests swap in a fake).
  final PickPhoto pickPhoto;

  /// Pool chats (Firestore when live).
  final ChatGateway chat;

  /// Push notifications (none in the demo).
  final PushGateway push;

  /// Links that opened the app (shared pools). Null where nothing listens.
  final Stream<Uri>? links;

  /// Profile photo storage.
  final ProfilePhotos photos;

  static Future<AppServices> start() async {
    if (Endpoints.forceDemo) return AppServices.demo();
    try {
      await Firebase.initializeApp();
    } on Object catch (e) {
      debugPrint('Firebase is not configured ($e). Running on demo data.');
      return AppServices.demo();
    }
    ImosysConfig.setBaseUrl(Endpoints.baseUrl);
    final auth = FirebaseAuthGateway();
    final api = ImosysApiClient(token: auth.idToken, log: kDebugMode);
    return AppServices(
      api: api,
      auth: auth,
      demo: false,
      locate: () => currentLocation(demo: false),
      upload: httpPhotoUpload,
      chat: FirestoreChat(),
      push: FirebasePush(),
      links: AppLinks().uriLinkStream,
      photos: ApiProfilePhotos(api: api, send: httpPhotoUpload),
    );
  }
}
