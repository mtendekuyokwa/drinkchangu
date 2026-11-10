import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../common/functions/format.dart';
import '../../common/widgets/circle_icon_button.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../models/pool_detail.dart';
import 'pledge_sheet.dart';

/// The floating bar at the bottom of a pool. Not in it yet: pick an amount
/// and "I'm in". In it: your pledge, a way to change it, and the chat once
/// the glass is full.
class PoolActionsBar extends StatefulWidget {
  const PoolActionsBar({
    super.key,
    required this.pool,
    required this.busy,
    required this.onJoin,
    required this.onChangePledge,
    required this.onOpenChat,
  });

  final PoolDetail pool;
  final bool busy;
  final ValueChanged<int> onJoin;
  final ValueChanged<int> onChangePledge;
  final VoidCallback onOpenChat;

  @override
  State<PoolActionsBar> createState() => _PoolActionsBarState();
}

class _PoolActionsBarState extends State<PoolActionsBar> {
  static const _step = 500;
  late int _amount = widget.pool.card.suggestedPledge;

  int get _max => widget.pool.card.stillNeeded < _step
      ? _step
      : widget.pool.card.stillNeeded;

  void _set(int value) {
    HapticFeedback.selectionClick();
    setState(() => _amount = value.clamp(_step, _max));
  }

  Future<void> _change() async {
    final mine = widget.pool.mine!;
    final amount = await showPledgeSheet(
      context,
      card: widget.pool.card,
      current: mine.pledgeMwk,
      action: Strings.save,
    );
    if (amount != null && amount != mine.pledgeMwk) {
      widget.onChangePledge(amount);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pool = widget.pool;
    final mine = pool.mine;
    final canJoin = pool.card.status == 'OPEN' || pool.card.isLive;
    if (mine == null && !canJoin) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      height: 72,
      padding: const EdgeInsets.fromLTRB(10, 0, 8, 0),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(36),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140E0E0E),
            blurRadius: 30,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: mine == null
          ? _joinRow()
          : _memberRow(mine.pledgeMwk, pool.card.isFunded),
    );
  }

  Widget _joinRow() {
    return Row(
      children: [
        CircleIconButton(
          icon: Icons.remove_rounded,
          tooltip: Strings.lowerPledge,
          size: 40,
          onPressed: _amount > _step ? () => _set(_amount - _step) : null,
        ),
        SizedBox(
          width: 70,
          child: Semantics(
            liveRegion: true,
            label: '${mwk(_amount)} MWK',
            excludeSemantics: true,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  child: Text(
                    mwk(_amount),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                const Text(
                  'MWK',
                  style: TextStyle(fontSize: 10, color: AppTheme.muted),
                ),
              ],
            ),
          ),
        ),
        CircleIconButton(
          icon: Icons.add_rounded,
          tooltip: Strings.raisePledge,
          size: 40,
          onPressed: _amount < _max ? () => _set(_amount + _step) : null,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _BlackPill(
            label: Strings.imIn,
            busy: widget.busy,
            onTap: () => widget.onJoin(_amount),
          ),
        ),
      ],
    );
  }

  Widget _memberRow(int pledge, bool funded) {
    return Row(
      children: [
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                Strings.yourPledge,
                maxLines: 1,
                style: TextStyle(fontSize: 11, color: AppTheme.muted),
              ),
              Text(
                '${mwk(pledge)} MWK',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        if (funded)
          SizedBox(
            width: 190,
            child: _BlackPill(
              label: Strings.openChat,
              busy: false,
              onTap: widget.onOpenChat,
            ),
          )
        else
          OutlinedButton(
            onPressed: widget.busy ? null : _change,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(110, 56),
              foregroundColor: AppTheme.ink,
              side: const BorderSide(color: AppTheme.line),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              Strings.change,
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }
}

class _BlackPill extends StatelessWidget {
  const _BlackPill({
    required this.label,
    required this.busy,
    required this.onTap,
  });

  final String label;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.ink,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: busy ? null : onTap,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 6, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.card,
                    ),
                  ),
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppTheme.lime,
                    shape: BoxShape.circle,
                  ),
                  child: busy
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppTheme.ink,
                          ),
                        )
                      : const Icon(Icons.arrow_forward_rounded, size: 22),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
