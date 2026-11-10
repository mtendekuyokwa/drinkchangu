import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_discover/screens/discover_screen.dart';
import '../../feature_login/providers/session_provider.dart';
import '../../feature_pools/models/pool_detail.dart';
import '../../feature_pools/providers/my_pools_provider.dart';
import '../../feature_pools/screens/funded_screen.dart';
import '../../feature_pools/screens/my_pools_screen.dart';
import '../../feature_pools/screens/pool_screen.dart';
import '../functions/app_services.dart';
import 'floating_nav.dart';
import 'headline.dart';
import 'load_error.dart';

/// The signed-in app: four tabs under a floating nav, with Mood in the
/// middle to start a pool.
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          MyPoolsProvider(api: context.read<AppServices>().api)..load(),
      child: const _Shell(),
    );
  }
}

class _Shell extends StatefulWidget {
  const _Shell();

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  static const _tabs = [
    NavTab(Icons.style_outlined, Strings.navDiscover),
    NavTab(Icons.local_drink_outlined, Strings.navPools),
    NavTab(Icons.notifications_none_rounded, Strings.navAlerts),
    NavTab(Icons.person_outline_rounded, Strings.navProfile),
  ];

  int _current = 0;

  void _verify() => showSnack(context, Strings.verificationSoon);

  Future<void> _openPool(String id, {PoolDetail? initial}) async {
    await PoolScreen.open(
      context,
      poolId: id,
      initial: initial,
      onVerify: _verify,
    );
    if (mounted) context.read<MyPoolsProvider>().load();
  }

  Future<void> _joined(PoolDetail pool) async {
    if (pool.card.isFunded) {
      await FundedScreen.open(context, pool: pool);
      if (mounted) context.read<MyPoolsProvider>().load();
    } else {
      showSnack(context, Strings.youreIn(pool.card.title));
      await _openPool(pool.card.id, initial: pool);
    }
  }

  void _select(int index) {
    if (index == 1) context.read<MyPoolsProvider>().load();
    setState(() => _current = index);
  }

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
                  onJoined: _joined,
                  onOpen: (card) => _openPool(card.id),
                  onVerify: _verify,
                  onStartPool: () => showSnack(context, Strings.notInDemo),
                ),
                MyPoolsScreen(onOpen: (card) => _openPool(card.id)),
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
              onTab: _select,
              onMood: () => showSnack(context, Strings.notInDemo),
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
