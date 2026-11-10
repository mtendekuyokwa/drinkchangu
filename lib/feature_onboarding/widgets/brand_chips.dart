import 'package:flutter/material.dart';

import '../../constants/app_theme.dart';
import '../../constants/strings.dart';

/// Suggested brands plus any the user typed. Picked ones turn butter yellow.
class BrandChips extends StatelessWidget {
  const BrandChips({super.key, required this.selected, required this.onToggle});

  final List<String> selected;
  final ValueChanged<String> onToggle;

  Future<void> _addOther(BuildContext context) async {
    final controller = TextEditingController();
    final name = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                autofocus: true,
                maxLength: 40,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: Strings.brandHint,
                  counterText: '',
                  filled: true,
                  fillColor: AppTheme.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: AppTheme.line),
                  ),
                ),
                onSubmitted: (v) => Navigator.pop(context, v),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.ink,
                foregroundColor: AppTheme.lime,
                minimumSize: const Size(64, 56),
                shape: const StadiumBorder(),
              ),
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text(
                Strings.add,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (name != null && name.trim().isNotEmpty) onToggle(name.trim());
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
