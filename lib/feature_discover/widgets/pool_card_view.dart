import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../common/functions/format.dart';
import '../../common/widgets/avatar.dart';
import '../../common/widgets/drink_icon.dart';
import '../../common/widgets/sticker.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_pools/models/pool_card.dart';

/// The deck card: drink breaking out of the corner, when and where, how full
/// the glass is, and who's in. [drag] (-1 to 1) fades in the stamps.
class PoolCardView extends StatelessWidget {
  const PoolCardView({
    super.key,
    required this.card,
    this.drag = 0,
    this.elevated = true,
  });

  final PoolCard card;
  final double drag;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final h = box.maxHeight;
        return Semantics(
          container: true,
          label: _summary,
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.card,
              borderRadius: BorderRadius.circular(AppSizes.radiusCard),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.ink.withValues(alpha: elevated ? 0.10 : 0.05),
                  blurRadius: elevated ? 40 : 30,
                  offset: Offset(0, elevated ? 18 : 10),
                ),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  right: -18,
                  top: -h * 0.14,
                  child: ExcludeSemantics(
                    child: DrinkIcon(
                      card.category,
                      hero: true,
                      height: h * 0.6,
                    ),
                  ),
                ),
                Positioned(
                  left: 22,
                  top: 22,
                  width: box.maxWidth * 0.58,
                  child: _Copy(card: card),
                ),
                Positioned(
                  right: 22,
                  top: h * 0.485,
                  child: card.locked
                      ? const Sticker(
                          Strings.verifiedOnly,
                          color: AppTheme.ink,
                          textColor: AppTheme.lime,
                          degrees: -8,
                          fontSize: 12,
                        )
                      : Sticker(
                          Strings.percentFull(card.percentFull),
                          degrees: -8,
                          fontSize: 12,
                        ),
                ),
                Positioned(
                  left: 20,
                  top: h * 0.53,
                  child: _Stamp(
                    Strings.stampIn,
                    opacity: math.max(0, drag),
                    lime: true,
                    degrees: -12,
                  ),
                ),
                Positioned(
                  right: 20,
                  top: h * 0.53,
                  child: _Stamp(
                    Strings.stampNext,
                    opacity: math.max(0, -drag),
                    lime: false,
                    degrees: 12,
                  ),
                ),
                Positioned(
                  left: 22,
                  right: 22,
                  bottom: 22,
                  child: _Bottom(card: card),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String get _summary {
    final when = card.isLive ? Strings.liveParty : whenLabel(card.meetupAt);
    return '${card.title}, ${card.subtitle}. $when at ${card.buyAt.name}. '
        '${Strings.percentFull(card.percentFull)}, ${Strings.goingOf(card.people.count, card.people.max)}.';
  }
}

class _Copy extends StatelessWidget {
  const _Copy({required this.card});

  final PoolCard card;

  @override
  Widget build(BuildContext context) {
    const big = TextStyle(
      fontSize: 32,
      height: 1.03,
      letterSpacing: -1,
      color: AppTheme.ink,
    );
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (card.isLive)
            _Pill(
              background: AppTheme.ink,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppTheme.lime,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      Strings.liveRound(card.party!.round),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.card,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            _Pill(
              background: AppTheme.butter,
              child: Text(
                whenLabel(card.meetupAt),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Text(
            card.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: big.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(
            card.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: big.copyWith(fontWeight: FontWeight.w300),
          ),
          const SizedBox(height: 14),
          Text.rich(
            TextSpan(
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              children: [
                TextSpan(text: card.buyAt.name),
                if (!card.meetsWhereItBuys || card.meetAt == null) ...[
                  const WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(Icons.arrow_forward_rounded, size: 12),
                    ),
                  ),
                  TextSpan(text: card.meetName ?? Strings.privatePlace),
                ],
              ],
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (card.distanceKm != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                distanceLabel(card.distanceKm!),
                style: const TextStyle(fontSize: 12, color: AppTheme.muted),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bottom extends StatelessWidget {
  const _Bottom({required this.card});

  final PoolCard card;

  @override
  Widget build(BuildContext context) {
    final crewRating = card.crewRating?.average;
    return ExcludeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text.rich(
                    TextSpan(
                      style: const TextStyle(
                        fontSize: 28,
                        height: 1.07,
                        letterSpacing: -0.9,
                        fontWeight: FontWeight.w700,
                      ),
                      children: [
                        TextSpan(text: mwkShort(card.pledgedMwk)),
                        TextSpan(
                          text: ' / ${mwkShort(card.priceMwk)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w300,
                            color: AppTheme.soft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  Strings.mwkPledgedHint,
                  style: TextStyle(fontSize: 12, color: AppTheme.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AvatarStack(
                people: [for (final p in card.crew) (p.name, p.photoUrl)],
              ),
              const SizedBox(height: 4),
              Text(
                crewRating != null
                    ? Strings.crewStars(crewRating.toStringAsFixed(1))
                    : Strings.goingOf(card.people.count, card.people.max),
                style: const TextStyle(fontSize: 11, color: AppTheme.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.background, required this.child});

  final Color background;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(13),
      ),
      child: SizedBox(
        height: 26,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [Flexible(child: child)],
          ),
        ),
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp(
    this.text, {
    required this.opacity,
    required this.lime,
    required this.degrees,
  });

  final String text;
  final double opacity;
  final bool lime;
  final double degrees;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Opacity(
        opacity: opacity,
        child: Transform.rotate(
          angle: degrees * math.pi / 180,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: lime ? AppTheme.lime : AppTheme.card,
              border: Border.all(color: AppTheme.ink, width: 3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
