import 'package:flutter/material.dart';

import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';

/// The 44 pt round white button with a hairline border (back, filters).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = AppSizes.iconButton,
    this.filled = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;

  /// Black with a lime icon, for the positive action in a pair.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled ? AppTheme.ink : AppTheme.card,
        shape: CircleBorder(
          side: filled
              ? BorderSide.none
              : const BorderSide(color: AppTheme.line),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              icon,
              size: size * 0.42,
              color: filled ? AppTheme.lime : AppTheme.ink,
              semanticLabel: tooltip,
            ),
          ),
        ),
      ),
    );
  }
}
