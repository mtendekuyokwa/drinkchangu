import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/functions/format.dart';
import '../../common/widgets/avatar.dart';
import '../../common/widgets/drink_icon.dart';
import '../../common/widgets/headline.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_login/providers/session_provider.dart';
import '../../feature_crews/models/crew.dart';
import '../models/pool_card.dart';
import '../providers/my_pools_provider.dart';

/// Live parties first, then coming up / hosting / past.
class MyPoolsScreen extends StatefulWidget {
  const MyPoolsScreen({super.key, required this.onOpen});

  final void Function(PoolCard card) onOpen;

  @override
  State<MyPoolsScreen> createState() => MyPoolsScreenState();
}

class MyPoolsScreenState extends State<MyPoolsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MyPoolsProvider>();
    final pools = provider.pools;
    final reliability = context.select<SessionProvider, (int, int)>(
      (s) => (s.me?.reliability.showed ?? 0, s.me?.reliability.total ?? 0),
    );
    if (pools == null) {
      return provider.error != null
          ? LoadError(message: provider.error!, onRetry: provider.load)
          : const Center(child: CircularProgressIndicator(color: AppTheme.ink));
    }
    final lists = [pools.upcoming, pools.hosting, pools.past];
    final empty = [Strings.nothingComingUp, Strings.notHosting, Strings.noPast];
    final shown = lists[_tab];
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppTheme.ink,
        onRefresh: provider.load,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSizes.gutter,
            AppSizes.section,
            AppSizes.gutter,
            AppSizes.navClearance + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            const Headline(light: Strings.my, bold: Strings.pools, size: 40),
            const SizedBox(height: 18),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (i, label) in [
                    Strings.comingUp(pools.upcoming.length),
                    Strings.hosting(pools.hosting.length),
                    Strings.past,
                  ].indexed) ...[
                    ChoiceChip(
                      label: Text(label),
                      selected: _tab == i,
                      onSelected: (_) => setState(() => _tab = i),
                      showCheckmark: false,
                      selectedColor: AppTheme.ink,
                      backgroundColor: AppTheme.card,
                      side: BorderSide(
                        color: _tab == i ? AppTheme.ink : AppTheme.line,
                      ),
                      shape: const StadiumBorder(),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _tab == i ? AppTheme.card : AppTheme.ink,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            for (final invite in provider.invites) ...[
              _InviteCard(
                invite: invite,
                onOpen: () => widget.onOpen(invite.card),
                onDecline: () => provider.decline(invite),
              ),
              const SizedBox(height: 12),
            ],
            for (final live in pools.live) ...[
              _LiveCard(card: live, onTap: () => widget.onOpen(live)),
              const SizedBox(height: 12),
            ],
            if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: Text(
                  empty[_tab],
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: AppTheme.muted,
                  ),
                ),
              ),
            for (final card in shown) ...[
              _PoolRow(card: card, onTap: () => widget.onOpen(card)),
              const SizedBox(height: 10),
            ],
            if (reliability.$2 > 0)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Center(
                  child: Text(
                    Strings.showedUp(reliability.$1, reliability.$2),
                    style: const TextStyle(fontSize: 13, color: AppTheme.muted),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.invite,
    required this.onOpen,
    required this.onDecline,
  });

  final Invite invite;
  final VoidCallback onOpen;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final card = invite.card;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.lime,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  invite.invitedBy == null
                      ? Strings.invites
                      : Strings.invitedYou(invite.invitedBy!.firstName),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  card.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  '${whenLabel(card.meetupAt)} · ${card.buyAt.name}',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    FilledButton(
                      onPressed: onOpen,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.ink,
                        foregroundColor: AppTheme.lime,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        Strings.join,
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: onDecline,
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.ink,
                      ),
                      child: const Text(Strings.decline),
                    ),
                  ],
                ),
              ],
            ),
          ),
          DrinkIcon(card.category, height: 80),
        ],
      ),
    );
  }
}

class _LiveCard extends StatelessWidget {
  const _LiveCard({required this.card, required this.onTap});

  final PoolCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.ink,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppTheme.lime,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          Strings.liveNow,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.lime,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      card.meetName ?? card.buyAt.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.card,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Strings.roundSummary(
                        card.party?.round ?? 1,
                        card.title,
                        card.percentFull,
                      ),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.onInkMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    AvatarStack(
                      people: [for (final p in card.crew) (p.name, p.photoUrl)],
                      size: 28,
                    ),
                  ],
                ),
              ),
              DrinkIcon(card.category, height: 90),
            ],
          ),
        ),
      ),
    );
  }
}

class _PoolRow extends StatelessWidget {
  const _PoolRow({required this.card, required this.onTap});

  final PoolCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.card,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.isClosed
                          ? (card.status == 'STOPPED'
                                ? Strings.poolStopped
                                : Strings.poolEnded)
                          : whenLabel(card.meetupAt),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(
                          fontSize: 22,
                          letterSpacing: -0.6,
                          fontWeight: FontWeight.w700,
                        ),
                        children: [
                          TextSpan(text: '${card.title} '),
                          TextSpan(
                            text: card.category.label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w300,
                              color: AppTheme.soft,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Strings.poolProgress(
                        card.percentFull,
                        card.people.count,
                        card.people.max,
                      ),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              DrinkIcon(card.category, height: 64),
            ],
          ),
        ),
      ),
    );
  }
}
