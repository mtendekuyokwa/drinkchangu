import 'package:flutter/material.dart';

import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';

/// The main call to action: a black 64 pt pill with a lime circle at the
/// end. [onPressed] null disables it; [busy] swaps the arrow for a spinner.
class InkButton extends StatelessWidget {
  const InkButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.subtitle,
    this.leading,
    this.busy = false,
    this.icon = Icons.arrow_forward_rounded,
    this.background = AppTheme.ink,
    this.foreground = AppTheme.card,
    this.accent = AppTheme.lime,
  });

  final String label;
  final String? subtitle;
  final Widget? leading;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData icon;
  final Color background;
  final Color foreground;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    return Semantics(
      button: true,
      enabled: enabled,
      label: subtitle == null ? label : '$label, $subtitle',
      excludeSemantics: true,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: onPressed == null ? 0.45 : 1,
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSizes.radiusPill),
            onTap: enabled ? onPressed : null,
            child: SizedBox(
              height: AppSizes.actionButton,
              child: Padding(
                padding: EdgeInsets.only(
                  left: leading == null ? 26 : 10,
                  right: 8,
                ),
                child: Row(
                  children: [
                    if (leading != null) ...[
                      leading!,
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: foreground,
                            ),
                          ),
                          if (subtitle != null)
                            Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.onInkMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: AppTheme.ink,
                              ),
                            )
                          : Icon(icon, color: AppTheme.ink, size: 24),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
