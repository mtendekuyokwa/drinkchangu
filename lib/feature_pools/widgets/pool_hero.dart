import 'package:flutter/material.dart';

import '../../common/functions/format.dart';
import '../../common/widgets/fill_glass.dart';
import '../../common/widgets/sticker.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../models/pool_card.dart';

/// The glass filled to what's pledged, with the numbers beside it.
class PoolHero extends StatelessWidget {
  const PoolHero({super.key, required this.card});

  final PoolCard card;

  @override
  Widget build(BuildContext context) {
    final spots = card.people.spotsLeft;
    return SizedBox(
      height: 300,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            child: FillGlass(
              fraction: card.priceMwk == 0
                  ? 0
                  : card.pledgedMwk / card.priceMwk,
              category: card.category,
            ),
          ),
          Positioned(
            left: 206,
            right: 12,
            top: 52,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    mwkShort(card.pledgedMwk),
                    style: const TextStyle(
                      fontSize: 54,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -2.4,
                    ),
                  ),
                ),
                Text(
                  Strings.ofTotalMwk(mwkShort(card.priceMwk)),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w300,
                    color: AppTheme.soft,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 22),
                Sticker(
                  spots > 0 ? Strings.spotsLeft(spots) : Strings.noSpotsLeft,
                  color: AppTheme.butter,
                  degrees: -7,
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.only(left: 30),
                  child: Sticker(
                    card.isLive ? Strings.liveNow : whenLabel(card.meetupAt),
                    degrees: 5,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  card.stillNeeded > 0
                      ? Strings.toFill(mwkShort(card.stillNeeded))
                      : Strings.glassFull,
                  style: const TextStyle(fontSize: 12, color: AppTheme.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
