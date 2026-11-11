import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../common/functions/api_client.dart';
import '../../constants/endpoints.dart';

/// What a tapped (or foreground) push points at.
typedef PushTarget = ({
  String type,
  String? poolId,
  String? partyId,
  String? title,
});

/// Push notifications. Live: Firebase Cloud Messaging, with the phone's
/// token registered at `/v1/me/devices`. Demo: nothing.
abstract class PushGateway {
  /// Asks for permission, registers the token, and reports taps.
  Future<void> start(
    ApiClient api, {
    required void Function(PushTarget) onOpen,
    void Function(PushTarget)? onForeground,
  });

  /// Forgets this phone on sign-out.
  Future<void> stop(ApiClient api);
}

class NoPush implements PushGateway {
  const NoPush();

  @override
  Future<void> start(
    ApiClient api, {
    required void Function(PushTarget) onOpen,
    void Function(PushTarget)? onForeground,
  }) async {}

  @override
  Future<void> stop(ApiClient api) async {}
}

/// Uses FCM registration tokens, which is what the backend sends to
/// (firebase-admin multicast). firebase_messaging 17 deprecates getToken in
/// favour of register()/onRegistered, which yield Firebase Installation IDs
/// for the newer direct-send API; switch both sides together.
// ignore_for_file: deprecated_member_use
class FirebasePush implements PushGateway {
  final List<StreamSubscription<Object?>> _subs = [];
  String? _token;

  FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  static PushTarget _target(RemoteMessage m) => (
    type: m.data['type'] as String? ?? '',
    poolId: m.data['poolId'] as String?,
    partyId: m.data['partyId'] as String?,
    title: m.notification?.title,
  );

  Future<void> _register(ApiClient api, String token) async {
    _token = token;
    await api.put(Endpoints.myDevices, {'token': token, 'platform': 'ANDROID'});
  }

  @override
  Future<void> start(
    ApiClient api, {
    required void Function(PushTarget) onOpen,
    void Function(PushTarget)? onForeground,
  }) async {
    try {
      final settings = await _fcm.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      final token = await _fcm.getToken();
      if (token != null) await _register(api, token);
      _subs
        ..add(_fcm.onTokenRefresh.listen((t) => _register(api, t)))
        ..add(
          FirebaseMessaging.onMessageOpenedApp.listen(
            (m) => onOpen(_target(m)),
          ),
        )
        ..add(
          FirebaseMessaging.onMessage.listen(
            (m) => onForeground?.call(_target(m)),
          ),
        );
      final initial = await _fcm.getInitialMessage();
      if (initial != null) onOpen(_target(initial));
    } on Object catch (e) {
      debugPrint('Push setup failed: $e');
    }
  }

  @override
  Future<void> stop(ApiClient api) async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    final token = _token;
    if (token != null) {
      await api.delete('${Endpoints.myDevices}/${Uri.encodeComponent(token)}');
    }
    _token = null;
  }
}
