import 'auth_gateway.dart';

/// Signs in the demo user instantly. Used until Firebase is configured
/// (`flutterfire configure`) or with `--dart-define=DEMO=true`.
class DemoAuthGateway implements AuthGateway {
  bool _signedIn = false;

  @override
  Future<bool> restore() async => _signedIn;

  @override
  Future<bool> signInWithGoogle() async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _signedIn = true;
    return true;
  }

  @override
  Future<String?> idToken() async => _signedIn ? 'demo' : null;

  @override
  Future<void> signOut() async => _signedIn = false;
}
