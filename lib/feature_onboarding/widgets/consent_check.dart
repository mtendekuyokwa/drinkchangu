import 'package:flutter/material.dart';

import '../../constants/app_theme.dart';

/// A rounded-square checkbox with a sentence beside it.
class ConsentCheck extends StatelessWidget {
  const ConsentCheck({
    super.key,
    required this.value,
    required this.label,
    required this.onChanged,
  });

  final bool value;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                checked: value,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: value ? AppTheme.ink : AppTheme.card,
                    borderRadius: BorderRadius.circular(8),
                    border: value
                        ? null
                        : Border.all(color: AppTheme.onInkMuted, width: 1.5),
                  ),
                  child: value
                      ? const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: AppTheme.lime,
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppTheme.muted,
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
