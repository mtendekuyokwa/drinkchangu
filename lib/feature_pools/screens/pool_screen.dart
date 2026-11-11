import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/functions/app_services.dart';
import '../../common/functions/format.dart';
import '../../common/widgets/circle_icon_button.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_chat/screens/chat_screen.dart';
import '../functions/join_flow.dart';
import '../functions/share_pool.dart';
import '../models/pool_detail.dart';
import '../providers/pool_provider.dart';
import '../widgets/crew_grid.dart';
import '../widgets/pool_actions_bar.dart';
import '../widgets/pool_hero.dart';
import '../widgets/pool_life_actions.dart';
import '../widgets/route_card.dart';
import '../widgets/stop_pool_sheet.dart';
import 'funded_screen.dart';

/// One pool: how full the glass is, where and when, who's in, and the
/// actions that fit (join, change pledge, leave, stop).
class PoolScreen extends StatelessWidget {
  const PoolScreen({
    super.key,
    required this.poolId,
    this.initial,
    required this.onVerify,
    this.shareCode,
  });

  final String poolId;

  /// From a share link (`/p/<code>`).
  final String? shareCode;
  final PoolDetail? initial;
  final VoidCallback onVerify;

  static Future<void> open(
    BuildContext context, {
    required String poolId,
    PoolDetail? initial,
    required VoidCallback onVerify,
    String? shareCode,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PoolScreen(
          poolId: poolId,
          initial: initial,
          onVerify: onVerify,
          shareCode: shareCode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => PoolProvider(
        api: context.read<AppServices>().api,
        poolId: poolId,
        initial: initial,
        shareCode: shareCode,
      )..load(),
      child: _PoolView(onVerify: onVerify),
    );
  }
}

class _PoolView extends StatelessWidget {
  const _PoolView({required this.onVerify});

  final VoidCallback onVerify;

  Future<void> _afterChange(
    BuildContext context,
    PoolDetail before,
    PoolDetail? after,
  ) async {
    if (after == null || !context.mounted) return;
    if (!before.card.isFunded && after.card.isFunded) {
      HapticFeedback.heavyImpact();
      await FundedScreen.open(context, pool: after);
    }
  }

  Future<void> _join(BuildContext context, PoolDetail pool, int pledge) async {
    final provider = context.read<PoolProvider>();
    final joined = await runJoinFlow(
      context,
      card: pool.card,
      pledgeMwk: pledge,
      join: provider.join,
      onVerify: onVerify,
    );
    if (!context.mounted || joined == null) return;
    if (joined.card.isFunded) {
      await _afterChange(context, pool, joined);
    } else {
      showSnack(context, Strings.youreIn(joined.card.title));
    }
  }

  Future<void> _changePledge(
    BuildContext context,
    PoolDetail pool,
    int pledge,
  ) async {
    final result = await context.read<PoolProvider>().changePledge(pledge);
    if (!context.mounted) return;
    if (!result.ok) {
      showSnack(context, result.message!);
      return;
    }
    await _afterChange(context, pool, result.value);
  }

  Future<void> _leave(BuildContext context, PoolDetail pool) async {
    final late = DateTime.now().isAfter(pool.mine!.freeToLeaveUntil);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.canvas,
        title: const Text(
          Strings.leaveConfirm,
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: Text(
          late
              ? Strings.leaveLate(clock(pool.mine!.freeToLeaveUntil))
              : Strings.leaveBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: AppTheme.ink),
            child: const Text(Strings.stay),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.ink,
              foregroundColor: AppTheme.card,
            ),
            child: const Text(Strings.leave),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    final result = await context.read<PoolProvider>().leave();
    if (!context.mounted) return;
    showSnack(context, result.ok ? Strings.leftPool : result.message!);
  }

  Future<void> _stop(BuildContext context, PoolDetail pool) async {
    final reason = await showStopPoolSheet(
      context,
      people: pool.card.people.count,
    );
    if (reason == null || !context.mounted) return;
    final result = await context.read<PoolProvider>().stop(
      reason.isEmpty ? null : reason,
    );
    if (context.mounted && !result.ok) showSnack(context, result.message!);
  }

  Future<void> _share(BuildContext context, PoolDetail pool) async {
    final result = await sharePool(
      context.read<AppServices>().api,
      pool.card.id,
    );
    if (context.mounted && !result.ok) showSnack(context, result.message!);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PoolProvider>();
    final pool = provider.pool;
    if (pool == null) {
      return Scaffold(
        body: provider.error != null
            ? LoadError(message: provider.error!, onRetry: provider.load)
            : const Center(
                child: CircularProgressIndicator(color: AppTheme.ink),
              ),
      );
    }
    final card = pool.card;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.gutter,
                AppSizes.section,
                AppSizes.gutter,
                0,
              ),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: Strings.back,
                    onPressed: () => Navigator.maybePop(context),
                  ),
                  const Spacer(),
                  if (pool.joined) ...[
                    CircleIconButton(
                      icon: Icons.chat_bubble_outline_rounded,
                      tooltip: Strings.poolChat,
                      onPressed: () => ChatScreen.openFor(context, pool.card),
                    ),
                    const SizedBox(width: 8),
                    CircleIconButton(
                      icon: Icons.ios_share_rounded,
                      tooltip: Strings.share,
                      onPressed: () => _share(context, pool),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppTheme.ink,
                onRefresh: provider.load,
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    if (card.isClosed) _ClosedBanner(pool: pool),
                    PoolHero(card: card),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSizes.gutter,
                        4,
                        AppSizes.gutter,
                        0,
                      ),
                      child: Text.rich(
                        TextSpan(
                          style: const TextStyle(
                            fontSize: 36,
                            height: 1.05,
                            letterSpacing: -1.2,
                            fontWeight: FontWeight.w700,
                          ),
                          children: [
                            TextSpan(text: '${card.title} '),
                            TextSpan(
                              text: card.subtitle,
                              style: const TextStyle(
                                fontWeight: FontWeight.w300,
                                color: AppTheme.soft,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    RouteCard(pool: pool),
                    PoolLifeActions(
                      pool: pool,
                      onVerify: onVerify,
                      onChanged: provider.load,
                    ),
                    CrewGrid(pool: pool),
                    if (pool.hosting && !card.isClosed)
                      Center(
                        child: TextButton.icon(
                          onPressed: provider.busy
                              ? null
                              : () => _stop(context, pool),
                          icon: const Icon(Icons.block_rounded, size: 18),
                          label: const Text(Strings.stopPool),
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.danger,
                            minimumSize: const Size(48, 48),
                          ),
                        ),
                      )
                    else if (pool.joined && !card.isClosed)
                      Center(
                        child: TextButton(
                          onPressed: provider.busy
                              ? null
                              : () => _leave(context, pool),
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.muted,
                            minimumSize: const Size(48, 48),
                          ),
                          child: const Text(Strings.leavePool),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (!card.isClosed)
              PoolActionsBar(
                pool: pool,
                busy: provider.busy,
                onJoin: (pledge) => _join(context, pool, pledge),
                onChangePledge: (pledge) =>
                    _changePledge(context, pool, pledge),
                onOpenChat: () => ChatScreen.openFor(context, pool.card),
              ),
          ],
        ),
      ),
    );
  }
}

class _ClosedBanner extends StatelessWidget {
  const _ClosedBanner({required this.pool});

  final PoolDetail pool;

  @override
  Widget build(BuildContext context) {
    final reason = Strings.stopReasons[pool.stopReason];
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSizes.gutter,
        16,
        AppSizes.gutter,
        0,
      ),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Text(
        [
          pool.card.status == 'STOPPED'
              ? Strings.poolStopped
              : Strings.poolEnded,
          ?reason,
        ].join(' · '),
        style: const TextStyle(
          color: AppTheme.card,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
