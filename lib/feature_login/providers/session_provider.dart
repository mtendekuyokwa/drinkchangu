import 'package:flutter/foundation.dart';

import '../../common/functions/api_client.dart';
import '../../common/models/api_response.dart';
import '../../common/models/me.dart';
import '../functions/account_api.dart';
import '../../feature_notifications/functions/push_gateway.dart';
import '../functions/auth_gateway.dart';

enum SessionStage { starting, signedOut, onboarding, ready, failed }

/// Who is signed in and how far they've got: signed out, still onboarding,
/// or ready for the app. Holds the latest [Me].
class SessionProvider extends ChangeNotifier {
  SessionProvider({
    required this.auth,
    required ApiClient api,
    this.push = const NoPush(),
  }) : _api = api,
       _account = AccountApi(api);

  final AuthGateway auth;
  final AccountApi _account;
  final ApiClient _api;

  /// Unregistered on sign-out, so this phone stops getting pushes.
  final PushGateway push;

  SessionStage _stage = SessionStage.starting;
  Me? _me;
  String? _error;
  bool _busy = false;

  SessionStage get stage => _stage;
  Me? get me => _me;

  /// Why sign-in or loading the account failed, until the next attempt.
  String? get error => _error;
  bool get busy => _busy;

  Future<void> start() async {
    if (await auth.restore()) {
      await _loadMe();
    } else {
      _set(SessionStage.signedOut);
    }
  }

  Future<void> signIn() async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      if (await auth.signInWithGoogle()) {
        await _loadMe();
      }
    } on SignInFailure catch (e) {
      _error = e.message;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> retry() async {
    _set(SessionStage.starting);
    await _loadMe();
  }

  Future<void> _loadMe() async {
    final result = await _account.me();
    final me = result.value;
    if (result.ok && me != null) {
      setMe(me);
      return;
    }
    if (result.code == ApiCodes.authRequired || result.code == 'AUTH_INVALID') {
      await signOut();
      return;
    }
    _error = result.message;
    _set(SessionStage.failed);
  }

  /// Takes a newer copy of the account (after onboarding or an edit).
  void setMe(Me me) {
    _me = me;
    _error = null;
    _set(me.onboarded ? SessionStage.ready : SessionStage.onboarding);
  }

  Future<void> signOut() async {
    if (_stage == SessionStage.ready) await push.stop(_api);
    await auth.signOut();
    _me = null;
    _set(SessionStage.signedOut);
  }

  void _set(SessionStage stage) {
    _stage = stage;
    notifyListeners();
  }
}
