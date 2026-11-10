import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_discover/screens/discover_screen.dart';
import '../../feature_login/providers/session_provider.dart';
import 'floating_nav.dart';
import 'headline.dart';
import 'load_error.dart';

/// The signed-in app: four tabs under a floating nav, with Mood in the
/// middle to start a pool.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _tabs = [
    NavTab(Icons.style_outlined, Strings.navDiscover),
    NavTab(Icons.local_drink_outlined, Strings.navPools),
    NavTab(Icons.notifications_none_rounded, Strings.navAlerts),
    NavTab(Icons.person_outline_rounded, Strings.navProfile),
  ];

  int _current = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: _current,
              children: [
                DiscoverScreen(
                  onJoined: (pool) =>
                      showSnack(context, Strings.youreIn(pool.card.title)),
                  onOpen: (card) => showSnack(context, Strings.notInDemo),
                  onVerify: () => showSnack(context, Strings.verificationSoon),
                  onStartPool: () => showSnack(context, Strings.notInDemo),
                ),
                const _Placeholder(Strings.navPools),
                const _Placeholder(Strings.navAlerts),
                const _ProfilePlaceholder(),
              ],
            ),
          ),
          Positioned(
            left: AppSizes.gutter,
            right: AppSizes.gutter,
            bottom: MediaQuery.paddingOf(context).bottom + 16,
            child: FloatingNav(
              tabs: _tabs,
              current: _current,
              onTab: (i) => setState(() => _current = i),
              onMood: () {},
            ),
          ),
        ],
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.gutter),
        child: Headline(light: '', bold: title, size: 32),
      ),
    );
  }
}

class _ProfilePlaceholder extends StatelessWidget {
  const _ProfilePlaceholder();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Headline(light: '', bold: session.me?.name ?? '', size: 32),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: session.signOut,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.ink,
                shape: const StadiumBorder(),
              ),
              child: const Text(Strings.signOut),
            ),
          ],
        ),
      ),
    );
  }
}
