import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/functions/app_services.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/fonts.dart';
import '../../constants/strings.dart';
import '../../feature_checkin/screens/checkin_screen.dart';
import '../../feature_crews/screens/bring_crew_screen.dart';
import '../../feature_party/functions/party_api.dart';
import '../../feature_party/screens/party_screen.dart';
import '../../feature_till/screens/till_screen.dart';
import '../models/pool_detail.dart';
import '../screens/pool_screen.dart';

/// What a member can do as the meetup gets close and after: the till, the
/// party, and "How was the crew?".
class PoolLifeActions extends StatelessWidget {
  const PoolLifeActions({
    super.key,
    required this.pool,
    required this.onVerify,
    required this.onChanged,
  });

  final PoolDetail pool;
  final VoidCallback onVerify;
  final Future<void> Function() onChanged;

  Future<void> _startParty(BuildContext context) async {
    final result = await PartyApi(context.read<AppServices>().api)
        .start(pool.card.id);
    if (!context.mounted) return;
    if (!result.ok) {
      showSnack(context, result.message!);
      return;
    }
    await onChanged();
    if (context.mounted) await _openParty(context, result.value!.id);
  }

  Future<void> _openParty(BuildContext context, String partyId) =>
      PartyScreen.open(
        context,
        partyId: partyId,
        onOpenRound: (round) =>
            PoolScreen.open(context, poolId: round.id, onVerify: onVerify),
      );

  @override
  Widget build(BuildContext context) {
    if (!pool.joined) return const SizedBox.shrink();
    final card = pool.card;
    final now = DateTime.now();
    final untilMeetup = card.meetupAt.difference(now);
    final active = const ['OPEN', 'FUNDED', 'LIVE'].contains(card.status);
    final actions = <Widget>[
      if (pool.canManage && const ['OPEN', 'FUNDED'].contains(card.status))
        _Action(
          icon: Icons.group_add_rounded,
          label: Strings.bringCrew,
          onTap: () async {
            await BringCrewScreen.open(context, pool: pool);
            await onChanged();
          },
        ),
      if (active && untilMeetup < const Duration(hours: 1))
        _Action(
          icon: Icons.point_of_sale_rounded,
          label: Strings.atTheTill,
          onTap: () async {
            await TillScreen.open(
              context,
              poolId: card.id,
              place: card.buyAt.name,
              canManage: pool.canManage,
            );
            await onChanged();
          },
        ),
      if (card.party != null)
        _Action(
          icon: Icons.celebration_rounded,
          label: Strings.goToParty,
          onTap: () => _openParty(context, card.party!.id),
        )
      else if (pool.hosting && active && untilMeetup < const Duration(hours: 2))
        _Action(
          icon: Icons.celebration_rounded,
          label: Strings.startTheParty,
          onTap: () => _startParty(context),
        ),
      if (card.status == 'ENDED' ||
          (card.status == 'LIVE' && untilMeetup.isNegative))
        _Action(
          icon: Icons.star_rounded,
          label: Strings.howWasTheCrew,
          onTap: () => CheckinScreen.open(context, poolId: card.id),
        ),
    ];
    if (actions.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.gutter,
        12,
        AppSizes.gutter,
        0,
      ),
      child: Wrap(spacing: 8, runSpacing: 8, children: actions),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.ink,
        foregroundColor: AppTheme.lime,
        minimumSize: const Size(48, 48),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: Fonts.interTight,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
