import 'package:flutter/material.dart';

import '../../common/models/drink_category.dart';
import '../../common/widgets/drink_icon.dart';
import '../../common/widgets/headline.dart';
import '../../common/widgets/ink_button.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';

/// No pools nearby: nudge towards starting one.
class DeckEmpty extends StatelessWidget {
  const DeckEmpty({
    super.key,
    required this.onStartPool,
    required this.onRefresh,
  });

  final VoidCallback onStartPool;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppTheme.ink,
      onRefresh: () async => onRefresh(),
      child: ListView(
        padding: const EdgeInsets.all(AppSizes.gutter),
        children: [
          const SizedBox(height: 30),
          const Center(
            child: ExcludeSemantics(
              child: DrinkIcon(DrinkCategory.gin, hero: true, height: 180),
            ),
          ),
          const SizedBox(height: 26),
          const Headline(
            light: Strings.deckEmptyLight,
            bold: Strings.deckEmptyBold,
            size: 34,
          ),
          const SizedBox(height: 10),
          const Text(
            Strings.deckEmptyBody,
            style: TextStyle(fontSize: 15, height: 1.4, color: AppTheme.muted),
          ),
          const SizedBox(height: 24),
          InkButton(label: Strings.startAPool, onPressed: onStartPool),
        ],
      ),
    );
  }
}
