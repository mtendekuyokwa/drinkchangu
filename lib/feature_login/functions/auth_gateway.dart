/// Who is signed in on this device. The real one is Firebase with Google
/// sign-in; the demo one signs in a fixed person without any network.
abstract class AuthGateway {
  /// Whether a session survived from the last launch.
  Future<bool> restore();

  /// Shows Google's account picker. False if the user closed it.
  Future<bool> signInWithGoogle();

  /// The bearer token for the backend, or null when signed out.
  Future<String?> idToken();

  Future<void> signOut();
}

/// Google sign-in failed for a reason worth telling the user.
class SignInFailure implements Exception {
  const SignInFailure(this.message);

  final String message;
}
