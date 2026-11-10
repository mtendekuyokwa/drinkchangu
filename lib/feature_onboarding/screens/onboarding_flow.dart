import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/functions/app_services.dart';
import '../../feature_login/providers/session_provider.dart';
import '../providers/onboarding_provider.dart';
import 'birthday_step.dart';
import 'drinks_step.dart';
import 'share_step.dart';

/// Birthday, drinks, then usual share + location. Back on the first step
/// signs out, so someone can switch Google accounts.
class OnboardingFlow extends StatelessWidget {
  const OnboardingFlow({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => OnboardingProvider(
        api: context.read<AppServices>().api,
        locate: context.read<AppServices>().locate,
      ),
      child: const _Steps(),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps();

  @override
  Widget build(BuildContext context) {
    final step = context.select<OnboardingProvider, int>((p) => p.step);
    void back() {
      if (!context.read<OnboardingProvider>().back()) {
        context.read<SessionProvider>().signOut();
      }
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: Scaffold(
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0.06, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: switch (step) {
              1 => BirthdayStep(key: const ValueKey(1), onBack: back),
              2 => DrinksStep(key: const ValueKey(2), onBack: back),
              _ => ShareStep(key: const ValueKey(3), onBack: back),
            },
          ),
        ),
      ),
    );
  }
}
