import 'package:flutter/material.dart';

import '../../common/models/drink_category.dart';
import '../../common/widgets/drink_icon.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';

/// A drink on the Mood screen, with how many pools nearby pour it.
class MoodDrinkTile extends StatelessWidget {
  const MoodDrinkTile({
    super.key,
    required this.category,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final DrinkCategory category;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppTheme.card : AppTheme.ink;
    return Semantics(
      button: true,
      selected: selected,
      label: '${category.label}, ${Strings.poolsCount(count)}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: selected ? AppTheme.ink : AppTheme.card,
            borderRadius: BorderRadius.circular(AppSizes.radiusTile),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                right: 10,
                top: -12,
                child: DrinkIcon(category, height: 72),
              ),
              Positioned(
                left: 18,
                bottom: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.label,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                    Text(
                      Strings.poolsCount(count),
                      style: TextStyle(
                        fontSize: 12,
                        color: selected ? AppTheme.onInkMuted : AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Positioned(
                  left: 14,
                  top: 12,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: AppTheme.lime,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: AppTheme.ink,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
