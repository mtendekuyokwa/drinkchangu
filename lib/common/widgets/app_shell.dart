import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_sizes.dart';
import '../../constants/strings.dart';
import '../../feature_checkin/screens/checkin_screen.dart';
import '../../feature_create_pool/screens/create_pool_screen.dart';
import '../../feature_crews/models/crew.dart';
import '../../feature_crews/screens/crews_screen.dart';
import '../../feature_discover/providers/discover_provider.dart';
import '../../feature_discover/screens/discover_screen.dart';
import '../../feature_mood/screens/mood_screen.dart';
import '../../feature_login/providers/session_provider.dart';
import '../../feature_notifications/providers/notifications_provider.dart';
import '../../feature_notifications/screens/notifications_screen.dart';
import '../../feature_party/screens/party_screen.dart';
import '../../feature_pools/functions/pools_api.dart';
import '../../feature_pools/functions/share_links.dart';
import '../../feature_pools/models/pool_detail.dart';
import '../../feature_pools/providers/my_pools_provider.dart';
import '../../feature_pools/screens/funded_screen.dart';
import '../../feature_pools/screens/my_pools_screen.dart';
import '../../feature_pools/screens/pool_screen.dart';
import '../../feature_profile/screens/profile_screen.dart';
import '../../feature_verification/screens/verify_screen.dart';
import '../functions/app_services.dart';
import '../models/drink_category.dart';
import 'floating_nav.dart';
import 'load_error.dart';

/// The signed-in app: four tabs under a floating nav, with Mood in the
/// middle to start a pool.
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final services = context.read<AppServices>();
    final me = context.read<SessionProvider>().me;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => MyPoolsProvider(api: services.api)..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => NotificationsProvider(api: services.api)..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => DiscoverProvider(
            api: services.api,
            locate: services.locate,
            savedLocation: me?.lat != null && me?.lng != null
                ? (lat: me!.lat!, lng: me.lng!)
                : null,
            radiusKm: me?.radiusKm ?? 5,
          )..load(),
        ),
      ],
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
  StreamSubscription<Uri>? _links;

  @override
  void dispose() {
    _links?.cancel();
    super.dispose();
  }

  /// A shared pool link: open the pool, remembering the code for the join.
  Future<void> _openLink(Uri uri) async {
    final code = shareCodeFrom(uri);
    if (code == null || !mounted) return;
    final result = await PoolsApi(context.read<AppServices>().api).byCode(code);
    if (!mounted) return;
    final pool = result.value;
    if (pool == null) {
      showSnack(context, result.message!);
      return;
    }
    await PoolScreen.open(
      context,
      poolId: pool.card.id,
      initial: pool,
      onVerify: _verify,
      shareCode: code,
    );
    if (mounted) context.read<MyPoolsProvider>().load();
  }

  @override
  void initState() {
    super.initState();
    final services = context.read<AppServices>();
    _links = services.links?.listen(_openLink);
    services.push.start(
      services.api,
      onOpen: (target) {
        if (!mounted) return;
        context.read<NotificationsProvider>().load();
        if (target.type == 'CHECKIN_PROMPT' && target.poolId != null) {
          CheckinScreen.open(context, poolId: target.poolId!);
        } else if (target.partyId != null && target.poolId == null) {
          PartyScreen.open(
            context,
            partyId: target.partyId!,
            onOpenRound: (r) => _openPool(r.id),
          );
        } else if (target.poolId != null) {
          _openPool(target.poolId!);
        }
      },
      onForeground: (target) {
        if (!mounted) return;
        context.read<NotificationsProvider>().load();
        if (target.title != null) showSnack(context, target.title!);
      },
    );
  }

  void _verify() => VerifyScreen.open(context);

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

  Future<void> _mood() async {
    final result = await MoodScreen.open(context);
    if (result == null || !mounted) return;
    context.read<DiscoverProvider>().setMood(result.mood);
    if (result.startPool) {
      await _startPool(wanted: result.mood.drinks.firstOrNull);
    } else {
      setState(() => _current = 0);
    }
  }

  void _crews() => CrewsScreen.open(
    context,
    onRound: (crew) {
      Navigator.pop(context);
      _startPool(crew: crew);
    },
  );

  Future<void> _startPool({DrinkCategory? wanted, Crew? crew}) async {
    final pool = await CreatePoolScreen.open(
      context,
      wanted: wanted,
      crew: crew,
    );
    if (pool == null || !mounted) return;
    showSnack(context, Strings.poolPosted);
    context.read<DiscoverProvider>().load();
    await _openPool(pool.card.id, initial: pool);
  }

  void _select(int index) {
    if (index == 1) context.read<MyPoolsProvider>().load();
    if (index == 2) context.read<NotificationsProvider>().load();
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
                  onStartPool: _startPool,
                ),
                MyPoolsScreen(
                  onOpen: (card) => card.isLive
                      ? PartyScreen.open(
                          context,
                          partyId: card.party!.id,
                          onOpenRound: (r) => _openPool(r.id),
                        )
                      : _openPool(card.id),
                ),
                NotificationsScreen(onOpenPool: (id) => _openPool(id)),
                ProfileScreen(onVerify: _verify, onCrews: _crews),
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
              onMood: _mood,
              badges: {2: context.watch<NotificationsProvider>().unread},
            ),
          ),
        ],
      ),
    );
  }
}
