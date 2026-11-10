import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/functions/app_services.dart';
import '../../common/widgets/circle_icon_button.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_login/providers/session_provider.dart';

/// Greeting, radius, refresh; then "Find your round / Swipe to join" with
/// how many pools are in the deck.
class DiscoverHeader extends StatelessWidget {
  const DiscoverHeader({
    super.key,
    required this.count,
    required this.onRefresh,
  });

  final int count;
  final VoidCallback onRefresh;

  static const _bold = TextStyle(
    fontWeight: FontWeight.w700,
    color: AppTheme.ink,
  );

  String _greeting(DateTime now) => now.hour < 12
      ? Strings.goodMorning
      : now.hour < 17
      ? Strings.goodAfternoon
      : Strings.goodEvening;

  @override
  Widget build(BuildContext context) {
    final radius = context.select<SessionProvider, double>(
      (s) => s.me?.radiusKm ?? 5,
    );
    final demo = context.read<AppServices>().demo;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.gutter,
        22,
        AppSizes.gutter,
        0,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _greeting(DateTime.now()),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.muted,
                      ),
                    ),
                    Text(
                      Strings.withinKm(radius.round()),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (demo)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.butter,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    Strings.demoBadge,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              CircleIconButton(
                icon: Icons.refresh_rounded,
                tooltip: Strings.refresh,
                onPressed: onRefresh,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontSize: 32,
                      height: 1.09,
                      letterSpacing: -1,
                      fontWeight: FontWeight.w300,
                      color: AppTheme.soft,
                    ),
                    children: [
                      TextSpan(text: '${Strings.findYour} '),
                      TextSpan(text: Strings.round, style: _bold),
                      TextSpan(text: '\n'),
                      TextSpan(text: Strings.swipe, style: _bold),
                      TextSpan(text: ' ${Strings.toJoin}'),
                    ],
                  ),
                ),
              ),
              Semantics(
                label: '$count ${Strings.tonightTag}',
                excludeSemantics: true,
                child: Row(
                  children: [
                    Text(
                      '$count',
                      style: const TextStyle(
                        fontSize: 56,
                        height: 0.93,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -2.6,
                      ),
                    ),
                    const SizedBox(width: 6),
                    RotatedBox(
                      quarterTurns: 3,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.butter,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Text(
                          Strings.tonightTag,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
