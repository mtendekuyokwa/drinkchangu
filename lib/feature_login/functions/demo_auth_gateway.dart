import 'auth_gateway.dart';

/// Signs in the demo user instantly. Used until Firebase is configured
/// (`flutterfire configure`) or with `--dart-define=DEMO=true`.
class DemoAuthGateway implements AuthGateway {
  DemoAuthGateway({this.signedIn = false});

  /// Starts signed in (tests skip the welcome screen).
  bool signedIn;

  @override
  Future<bool> restore() async => signedIn;

  @override
  Future<bool> signInWithGoogle() async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    signedIn = true;
    return true;
  }

  @override
  Future<String?> idToken() async => signedIn ? 'demo' : null;

  @override
  Future<void> signOut() async => signedIn = false;
}
