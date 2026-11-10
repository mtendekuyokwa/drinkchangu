import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../common/functions/format.dart';
import '../../common/widgets/circle_icon_button.dart';
import '../../common/widgets/headline.dart';
import '../../common/widgets/ink_button.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../models/pool_card.dart';

/// Asks how much to chip in. Any amount works, up to what the glass still
/// needs. Answers the amount, or null if dismissed.
Future<int?> showPledgeSheet(
  BuildContext context, {
  required PoolCard card,
  int? current,
  String action = Strings.imIn,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (context) =>
        _PledgeSheet(card: card, current: current, action: action),
  );
}

class _PledgeSheet extends StatefulWidget {
  const _PledgeSheet({
    required this.card,
    required this.current,
    required this.action,
  });

  final PoolCard card;

  /// The pledge being changed, when already a member.
  final int? current;
  final String action;

  @override
  State<_PledgeSheet> createState() => _PledgeSheetState();
}

class _PledgeSheetState extends State<_PledgeSheet> {
  static const _step = 500;
  late int _amount =
      widget.current ?? widget.card.suggestedPledge.clamp(_step, _max);

  /// Most you can put in: what's still needed, plus your own pledge if you're
  /// changing it.
  int get _max {
    final room = widget.card.stillNeeded + (widget.current ?? 0);
    return room < _step ? _step : room;
  }

  void _set(int value) {
    final next = value.clamp(_step, _max);
    if (next != _amount) HapticFeedback.selectionClick();
    setState(() => _amount = next);
  }

  @override
  Widget build(BuildContext context) {
    final card = widget.card;
    final quick = <(String, int)>{
      (Strings.evenShare, card.suggestedPledge.clamp(_step, _max)),
      (Strings.fillTheGlass, _max),
    }.toList();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.gutter,
          0,
          AppSizes.gutter,
          16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${card.title} · ${whenLabel(card.meetupAt)}',
              style: const TextStyle(fontSize: 13, color: AppTheme.muted),
            ),
            const SizedBox(height: 8),
            const Headline(
              light: Strings.chipIn,
              bold: Strings.howMuch,
              size: 34,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                CircleIconButton(
                  icon: Icons.remove_rounded,
                  tooltip: Strings.lowerPledge,
                  size: 56,
                  onPressed: _amount > _step
                      ? () => _set(_amount - _step)
                      : null,
                ),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    label: '${mwk(_amount)} MWK',
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        FittedBox(
                          child: Text(
                            mwk(_amount),
                            style: const TextStyle(
                              fontSize: 52,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -2,
                            ),
                          ),
                        ),
                        const Text(
                          'MWK',
                          style: TextStyle(fontSize: 13, color: AppTheme.muted),
                        ),
                      ],
                    ),
                  ),
                ),
                CircleIconButton(
                  icon: Icons.add_rounded,
                  tooltip: Strings.raisePledge,
                  size: 56,
                  filled: true,
                  onPressed: _amount < _max
                      ? () => _set(_amount + _step)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              children: [
                for (final (label, value) in quick)
                  ChoiceChip(
                    label: Text('$label · ${mwkShort(value)}'),
                    selected: _amount == value,
                    onSelected: (_) => _set(value),
                    showCheckmark: false,
                    selectedColor: AppTheme.lime,
                    backgroundColor: AppTheme.card,
                    side: const BorderSide(color: AppTheme.line),
                    shape: const StadiumBorder(),
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.ink,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              '${Strings.stillNeeded(mwk(card.stillNeeded))}. '
              '${Strings.freeToBackOut(clock(card.meetupAt.subtract(const Duration(hours: 2))))}',
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                color: AppTheme.muted,
              ),
            ),
            const SizedBox(height: 18),
            InkButton(
              label: widget.action,
              subtitle: '${mwk(_amount)} MWK',
              icon: Icons.check_rounded,
              onPressed: () => Navigator.pop(context, _amount),
            ),
          ],
        ),
      ),
    );
  }
}
