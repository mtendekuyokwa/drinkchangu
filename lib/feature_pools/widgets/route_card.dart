import 'package:flutter/material.dart';

import '../../common/functions/format.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../models/pool_detail.dart';

/// 1. where you meet and pay, 2. where you drink (the same place, another
/// venue, or a private address members can see).
class RouteCard extends StatelessWidget {
  const RouteCard({super.key, required this.pool});

  final PoolDetail pool;

  @override
  Widget build(BuildContext context) {
    final card = pool.card;
    final distance = card.distanceKm == null
        ? null
        : distanceLabel(card.distanceKm!);
    final String drinkName;
    final String drinkHint;
    if (card.meetAt == null) {
      drinkName = pool.privateAddress ?? Strings.privateAddressHidden;
      drinkHint = pool.privateAddress == null
          ? Strings.privateAddressHint
          : Strings.drinksHere;
    } else if (card.meetsWhereItBuys) {
      drinkName = card.buyAt.name;
      drinkHint = Strings.drinksHere;
    } else {
      drinkName = card.meetAt!.name;
      drinkHint = distance == null
          ? Strings.drinksHere
          : Strings.drinksAt(distance);
    }
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSizes.gutter,
        22,
        AppSizes.gutter,
        0,
      ),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Stop(
            number: 1,
            title: card.buyAt.name,
            hint: Strings.meetAndPay,
            time: clock(card.meetupAt),
            dark: true,
          ),
          Container(
            margin: const EdgeInsets.only(left: 17, top: 4, bottom: 4),
            width: 2,
            height: 18,
            color: const Color(0xFFD6D6D0),
          ),
          _Stop(number: 2, title: drinkName, hint: drinkHint, dark: false),
          if (pool.mine != null &&
              pool.mine!.freeToLeaveUntil.isAfter(DateTime.now())) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFEFEFEC)),
            const SizedBox(height: 12),
            Text(
              Strings.freeToBackOut(clock(pool.mine!.freeToLeaveUntil)),
              style: const TextStyle(fontSize: 12, color: AppTheme.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({
    required this.number,
    required this.title,
    required this.hint,
    required this.dark,
    this.time,
  });

  final int number;
  final String title;
  final String hint;
  final bool dark;
  final String? time;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: dark ? AppTheme.ink : AppTheme.lime,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            '$number',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: dark ? AppTheme.card : AppTheme.ink,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                hint,
                style: const TextStyle(fontSize: 13, color: AppTheme.muted),
              ),
            ],
          ),
        ),
        if (time != null)
          Text(
            time!,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
      ],
    );
  }
}
