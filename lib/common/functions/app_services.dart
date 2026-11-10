import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:imosys_flutter_package/imosys_flutter_package.dart';

import '../../constants/endpoints.dart';
import '../../feature_login/functions/auth_gateway.dart';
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
  const AppServices({
    required this.api,
    required this.auth,
    required this.demo,
    required this.locate,
    this.upload = demoPhotoUpload,
    this.pickPhoto = imagePickerPhoto,
  });

  factory AppServices.demo() => AppServices(
    api: DemoServer(),
    auth: DemoAuthGateway(),
    demo: true,
    locate: () => currentLocation(demo: true),
  );

  final ApiClient api;
  final AuthGateway auth;
  final bool demo;

  /// Reads the phone's position (see [currentLocation]).
  final Future<LocationResult> Function() locate;

  /// Puts verification photos into storage through signed links.
  final PhotoUpload upload;

  /// The camera or gallery (tests swap in a fake).
  final PickPhoto pickPhoto;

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
    return AppServices(
      api: ImosysApiClient(token: auth.idToken, log: kDebugMode),
      auth: auth,
      demo: false,
      locate: () => currentLocation(demo: false),
      upload: httpPhotoUpload,
    );
  }
}
