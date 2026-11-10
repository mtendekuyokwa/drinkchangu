import 'package:flutter/material.dart';

import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../models/drink_category.dart';
import 'drink_icon.dart';

/// A drink you can pick: white, or black with a lime tick when picked. The
/// glass pokes out of the top.
class DrinkTile extends StatelessWidget {
  const DrinkTile({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final DrinkCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: category.label,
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
            alignment: Alignment.center,
            children: [
              Positioned(top: -10, child: DrinkIcon(category, height: 64)),
              Positioned(
                bottom: 16,
                child: Text(
                  category.label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppTheme.card : AppTheme.ink,
                  ),
                ),
              ),
              if (selected)
                Positioned(
                  right: 10,
                  top: 10,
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
