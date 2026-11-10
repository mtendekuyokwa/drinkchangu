import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/app_shell.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_theme.dart';
import '../../feature_onboarding/screens/onboarding_flow.dart';
import '../providers/session_provider.dart';
import '../screens/welcome_screen.dart';

/// Shows the screen that matches where the session is: welcome, onboarding
/// or the app.
class SessionGate extends StatelessWidget {
  const SessionGate({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final Widget child = switch (session.stage) {
      SessionStage.starting => const Scaffold(
        key: ValueKey('starting'),
        body: Center(child: CircularProgressIndicator(color: AppTheme.ink)),
      ),
      SessionStage.signedOut => const WelcomeScreen(key: ValueKey('welcome')),
      SessionStage.onboarding => const OnboardingFlow(
        key: ValueKey('onboarding'),
      ),
      SessionStage.ready => const AppShell(key: ValueKey('app')),
      SessionStage.failed => Scaffold(
        key: const ValueKey('failed'),
        body: LoadError(message: session.error ?? '', onRetry: session.retry),
      ),
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: child,
    );
  }
}
