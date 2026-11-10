import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../constants/endpoints.dart';
import '../../constants/strings.dart';
import 'auth_gateway.dart';

/// Google sign-in, exchanged for a Firebase session. The backend verifies
/// the Firebase ID token on every call.
class FirebaseAuthGateway implements AuthGateway {
  static Future<void>? _googleReady;

  FirebaseAuth get _auth => FirebaseAuth.instance;

  Future<void> _ensureGoogle() =>
      _googleReady ??= GoogleSignIn.instance.initialize(
        serverClientId: Endpoints.googleServerClientId.isEmpty
            ? null
            : Endpoints.googleServerClientId,
      );

  @override
  Future<bool> restore() async {
    // Firebase restores its own session; wait for the first answer.
    final user = await _auth.authStateChanges().first;
    return user != null;
  }

  @override
  Future<bool> signInWithGoogle() async {
    await _ensureGoogle();
    if (!GoogleSignIn.instance.supportsAuthenticate()) {
      throw const SignInFailure(Strings.googleUnavailable);
    }
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const SignInFailure(Strings.signInFailed);
      await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      debugPrint('Google sign-in failed: ${e.code}');
      throw const SignInFailure(Strings.signInFailed);
    } on FirebaseAuthException catch (e) {
      debugPrint('Firebase sign-in failed: ${e.code}');
      throw const SignInFailure(Strings.signInFailed);
    }
  }

  @override
  Future<String?> idToken() async => _auth.currentUser?.getIdToken();

  @override
  Future<void> signOut() async {
    await _ensureGoogle();
    await GoogleSignIn.instance.signOut();
    await _auth.signOut();
  }
}
