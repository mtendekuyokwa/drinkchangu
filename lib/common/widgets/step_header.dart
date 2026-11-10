import 'package:flutter/material.dart';

import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import 'circle_icon_button.dart';

/// Back button, segmented progress and "2 of 3", for multi-step flows.
class StepHeader extends StatelessWidget {
  const StepHeader({
    super.key,
    required this.step,
    required this.total,
    required this.onBack,
  });

  final int step;
  final int total;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
            onPressed: onBack,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Semantics(
              label: Strings.stepOf(step, total),
              excludeSemantics: true,
              child: Row(
                children: [
                  for (var i = 1; i <= total; i++) ...[
                    if (i > 1) const SizedBox(width: AppSizes.gapSmall),
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        height: 5,
                        decoration: BoxDecoration(
                          color: i <= step ? AppTheme.ink : AppTheme.track,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          ExcludeSemantics(
            child: Text(
              Strings.stepOf(step, total),
              style: const TextStyle(fontSize: 12, color: AppTheme.muted),
            ),
          ),
        ],
      ),
    );
  }
}
