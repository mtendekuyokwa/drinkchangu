import 'package:flutter/material.dart';

import '../../common/widgets/text_prompt.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';

/// Suggested brands plus any the user typed. Picked ones turn butter yellow.
class BrandChips extends StatelessWidget {
  const BrandChips({super.key, required this.selected, required this.onToggle});

  final List<String> selected;
  final ValueChanged<String> onToggle;

  Future<void> _addOther(BuildContext context) async {
    final name = await showTextPrompt(
      context,
      title: Strings.otherBrand.replaceFirst('+ ', ''),
      hint: Strings.brandHint,
      maxLength: 40,
      capitalization: TextCapitalization.words,
      confirmLabel: Strings.add,
    );
    if (name != null) onToggle(name);
  }

  @override
  Widget build(BuildContext context) {
    final brands = [
      ...Strings.suggestedBrands,
      ...selected.where((b) => !Strings.suggestedBrands.contains(b)),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final brand in brands)
          _Chip(
            label: brand,
            picked: selected.contains(brand),
            onTap: () => onToggle(brand),
          ),
        _Chip(
          label: Strings.otherBrand,
          dashed: true,
          onTap: () => _addOther(context),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.onTap,
    this.picked = false,
    this.dashed = false,
  });

  final String label;
  final bool picked;
  final bool dashed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: picked,
      child: Material(
        color: picked
            ? AppTheme.butter
            : (dashed ? Colors.transparent : AppTheme.card),
        shape: StadiumBorder(
          side: BorderSide(
            color: picked
                ? AppTheme.butter
                : (dashed ? AppTheme.onInkMuted : AppTheme.line),
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            height: 38,
            padding: EdgeInsets.only(left: picked ? 10 : 14, right: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (picked) ...[
                  const Icon(Icons.check_rounded, size: 16),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: picked ? FontWeight.w600 : FontWeight.w400,
                    color: dashed ? AppTheme.muted : AppTheme.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
