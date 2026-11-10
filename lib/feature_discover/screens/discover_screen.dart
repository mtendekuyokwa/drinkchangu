import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/circle_icon_button.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_pools/functions/join_flow.dart';
import '../../feature_pools/models/pool_card.dart';
import '../../feature_pools/models/pool_detail.dart';
import '../models/mood.dart';
import '../providers/discover_provider.dart';
import '../widgets/deck_empty.dart';
import '../widgets/discover_header.dart';
import '../widgets/pool_card_view.dart';
import '../widgets/swipe_deck.dart';

/// The swipe deck. Right joins (pledge sheet first), left skips.
class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({
    super.key,
    required this.onJoined,
    required this.onOpen,
    required this.onVerify,
    required this.onStartPool,
  });

  /// After a successful join, with the pool as the joiner now sees it.
  final void Function(PoolDetail pool) onJoined;

  /// "details" on the top card.
  final void Function(PoolCard card) onOpen;
  final VoidCallback onVerify;
  final VoidCallback onStartPool;

  @override
  Widget build(BuildContext context) => _Discover(screen: this);
}

class _Discover extends StatefulWidget {
  const _Discover({required this.screen});

  final DiscoverScreen screen;

  @override
  State<_Discover> createState() => _DiscoverState();
}

class _DiscoverState extends State<_Discover> {
  static String _moodLabel(Mood mood) => [
    if (mood.drinks.isNotEmpty) mood.drinks.map((d) => d.label).join(', '),
    if (mood.when != MoodWhen.any) mood.when.label,
  ].join(' · ');

  final _deckKey = GlobalKey<SwipeDeckState<PoolCard>>();

  Future<void> _onSwiped(PoolCard card, SwipeDirection direction) async {
    final discover = context.read<DiscoverProvider>();
    if (direction == SwipeDirection.left) {
      discover.skip(card);
      return;
    }
    discover.take(card);
    final joined = await runJoinFlow(
      context,
      card: card,
      join: (pledge) => discover.join(card, pledge),
      onVerify: widget.screen.onVerify,
    );
    if (joined == null) {
      discover.putBack(card);
      return;
    }
    HapticFeedback.heavyImpact();
    widget.screen.onJoined(joined);
  }

  @override
  Widget build(BuildContext context) {
    final discover = context.watch<DiscoverProvider>();
    final deck = discover.deck;
    final Widget body;
    if (discover.loading && deck.isEmpty) {
      body = const Center(
        child: CircularProgressIndicator(color: AppTheme.ink),
      );
    } else if (discover.error != null && deck.isEmpty) {
      body = LoadError(message: discover.error!, onRetry: discover.load);
    } else if (deck.isEmpty) {
      body = DeckEmpty(
        onStartPool: widget.screen.onStartPool,
        onRefresh: discover.load,
      );
    } else {
      body = LayoutBuilder(
        builder: (context, box) {
          // The designed card is 350 x 404; keep that shape on tall phones,
          // leaving room above for the drink that breaks out of it.
          final width = box.maxWidth - AppSizes.gutter * 2;
          final height = (box.maxHeight - 64).clamp(240.0, width * 404 / 350);
          return Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: width,
              height: height,
              child: SwipeDeck<PoolCard>(
                key: _deckKey,
                items: deck,
                onSwiped: _onSwiped,
                cardBuilder: (context, card, drag) =>
                    PoolCardView(card: card, drag: drag),
                backBuilder: (context, card) =>
                    PoolCardView(card: card, elevated: false),
              ),
            ),
          );
        },
      );
    }

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          DiscoverHeader(count: deck.length, onRefresh: discover.load),
          if (!discover.mood.isEverything)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.gutter,
                12,
                AppSizes.gutter,
                0,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: InputChip(
                  label: Text(_moodLabel(discover.mood)),
                  onDeleted: () => discover.setMood(const Mood()),
                  deleteButtonTooltipMessage: Strings.clearMood,
                  backgroundColor: AppTheme.lime,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.ink,
                  ),
                ),
              ),
            ),
          Expanded(child: body),
          if (deck.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.gutter,
                26,
                AppSizes.gutter,
                0,
              ),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.close_rounded,
                    tooltip: Strings.skipPool,
                    size: AppSizes.actionButton,
                    onPressed: () =>
                        _deckKey.currentState?.swipe(SwipeDirection.left),
                  ),
                  const SizedBox(width: AppSizes.gap),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => widget.screen.onOpen(deck.first),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(
                          AppSizes.actionButton,
                        ),
                        side: const BorderSide(color: AppTheme.line),
                        shape: const StadiumBorder(),
                        foregroundColor: AppTheme.muted,
                      ),
                      child: Text(
                        Strings.positionDetails(
                          discover.position,
                          discover.total,
                        ),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSizes.gap),
                  CircleIconButton(
                    icon: Icons.check_rounded,
                    tooltip: Strings.joinPool,
                    size: AppSizes.actionButton,
                    filled: true,
                    onPressed: () =>
                        _deckKey.currentState?.swipe(SwipeDirection.right),
                  ),
                ],
              ),
            ),
          SizedBox(
            height:
                AppSizes.navClearance +
                MediaQuery.paddingOf(context).bottom -
                10,
          ),
        ],
      ),
    );
  }
}
