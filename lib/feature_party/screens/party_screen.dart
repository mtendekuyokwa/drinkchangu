import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/functions/app_services.dart';
import '../../common/functions/format.dart';
import '../../common/widgets/avatar.dart';
import '../../common/widgets/circle_icon_button.dart';
import '../../common/widgets/drink_icon.dart';
import '../../common/widgets/ink_button.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_create_pool/functions/venues_api.dart';
import '../../feature_create_pool/widgets/drink_picker_sheet.dart';
import '../../feature_pools/models/pool_card.dart';
import '../../feature_pools/widgets/pledge_sheet.dart';
import '../models/party.dart';
import '../providers/party_provider.dart';

/// A live party: how long it's been going, who's here, the rounds. Hosts
/// post rounds and confirm suggestions; anyone can suggest one.
class PartyScreen extends StatelessWidget {
  const PartyScreen({
    super.key,
    required this.partyId,
    required this.onOpenRound,
  });

  final String partyId;
  final void Function(PoolCard round) onOpenRound;

  static Future<void> open(
    BuildContext context, {
    required String partyId,
    required void Function(PoolCard) onOpenRound,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PartyScreen(partyId: partyId, onOpenRound: onOpenRound),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          PartyProvider(api: context.read<AppServices>().api, partyId: partyId)
            ..load(),
      child: _Party(onOpenRound: onOpenRound),
    );
  }
}

class _Party extends StatelessWidget {
  const _Party({required this.onOpenRound});

  final void Function(PoolCard round) onOpenRound;

  Future<void> _run(
    BuildContext context,
    Future<dynamic> future, {
    String? done,
  }) async {
    final result = await future;
    if (!context.mounted) return;
    if (!result.ok) {
      showSnack(context, result.message as String);
    } else if (done != null) {
      showSnack(context, done);
    }
  }

  Future<void> _newRound(BuildContext context, Party party) async {
    final provider = context.read<PartyProvider>();
    final venueId = party.rounds.first.card.buyAt.id;
    final venue = await VenuesApi(context.read<AppServices>().api)
        .venue(venueId);
    if (!context.mounted) return;
    if (!venue.ok) {
      showSnack(context, venue.message!);
      return;
    }
    final price = await showDrinkPicker(context, venues: [venue.value!]);
    if (price == null || !context.mounted) return;
    final share = (price.priceMwk / 4 / 500).ceil() * 500;
    final pledge = await showPledgeSheet(
      context,
      card: _draftCard(price.priceMwk, price.drinkName, party),
      current: share.clamp(500, price.priceMwk),
      action: party.canManage ? Strings.postRound : Strings.suggestRound,
    );
    if (pledge == null || !context.mounted) return;
    await _run(
      context,
      provider.round(venuePriceId: price.id, pledgeMwk: pledge),
      done: party.canManage ? Strings.roundPosted : Strings.roundSuggested,
    );
  }

  /// The pledge sheet works off a pool card; a new round doesn't have one yet.
  PoolCard _draftCard(int price, String drink, Party party) {
    final base = party.rounds.first.card;
    return PoolCard(
      id: 'new',
      status: 'OPEN',
      drinkName: drink,
      category: base.category,
      sizeMl: base.sizeMl,
      priceMwk: price,
      pledgedMwk: 0,
      percentFull: 0,
      meetupAt: DateTime.now().add(const Duration(minutes: 20)),
      verifiedOnly: false,
      locked: false,
      buyAt: base.buyAt,
      meetAt: base.meetAt,
      people: const PoolPeople(
        count: 0,
        max: 10,
        spotsLeft: 10,
        verifiedCount: 0,
      ),
      host: base.host,
      hostRating: base.hostRating,
      crew: const [],
    );
  }

  Future<void> _end(BuildContext context) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.canvas,
        title: const Text(
          Strings.endPartyQ,
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: const Text(Strings.endPartyBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: AppTheme.ink),
            child: const Text(Strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.ink),
            child: const Text(Strings.endNow),
          ),
        ],
      ),
    );
    if (sure == true && context.mounted) {
      await _run(context, context.read<PartyProvider>().end());
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PartyProvider>();
    final party = provider.party;
    if (party == null) {
      return Scaffold(
        body: provider.error != null
            ? LoadError(message: provider.error!, onRetry: provider.load)
            : const Center(
                child: CircularProgressIndicator(color: AppTheme.ink),
              ),
      );
    }
    final elapsed = DateTime.now().difference(party.startedAt);
    final current = party.rounds
        .where((r) => !r.suggested && !r.finished)
        .lastOrNull;
    final suggestions = [
      for (final r in party.rounds)
        if (r.suggested) r,
    ];
    final role = party.hosting
        ? Strings.youreTheHost
        : party.canManage
        ? Strings.youreCohost
        : Strings.youreHere2;
    final placeWords = party.placeName.split(' ');
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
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
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  if (party.live && party.here)
                    Flexible(
                      child: Container(
                        height: 32,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.ink,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppTheme.lime,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                Strings.liveYourRole(role),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.card,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppTheme.ink,
                onRefresh: provider.load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.gutter,
                    18,
                    AppSizes.gutter,
                    20,
                  ),
                  children: [
                    if (!party.live)
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.ink,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Text(
                          Strings.partyOver,
                          style: TextStyle(
                            color: AppTheme.card,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    const Text(
                      Strings.partyAt,
                      style: TextStyle(fontSize: 13, color: AppTheme.muted),
                    ),
                    Text.rich(
                      TextSpan(
                        style: const TextStyle(
                          fontSize: 44,
                          height: 1.02,
                          letterSpacing: -1.8,
                          fontWeight: FontWeight.w700,
                        ),
                        children: [
                          TextSpan(text: placeWords.first),
                          if (placeWords.length > 1)
                            TextSpan(
                              text: ' ${placeWords.skip(1).join(' ')}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w300,
                                color: AppTheme.soft,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _Stat(
                          value:
                              '${elapsed.inHours}:${(elapsed.inMinutes % 60).toString().padLeft(2, '0')}',
                          label: Strings.hoursIn,
                        ),
                        const SizedBox(width: AppSizes.gap),
                        _Stat(
                          value: '${party.hereCount}',
                          label: Strings.hereNow,
                        ),
                        const SizedBox(width: AppSizes.gap),
                        _Stat(
                          value:
                              'R${party.rounds.where((r) => !r.suggested).length}',
                          label: Strings.roundLabel,
                        ),
                      ],
                    ),
                    if (party.hosting && party.live) ...[
                      const SizedBox(height: 14),
                      Material(
                        color: AppTheme.card,
                        borderRadius: BorderRadius.circular(22),
                        clipBehavior: Clip.antiAlias,
                        child: SwitchListTile(
                          value: party.openToJoin,
                          onChanged: provider.busy
                              ? null
                              : (on) =>
                                    _run(context, provider.setOpenToJoin(on)),
                          title: const Text(
                            Strings.openToJoin,
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(Strings.openToJoinSub),
                          activeTrackColor: AppTheme.ink,
                          activeThumbColor: AppTheme.lime,
                        ),
                      ),
                    ],
                    if (party.cohost != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Avatar(
                            name: party.cohost!.person.name,
                            photoUrl: party.cohost!.person.photoUrl,
                            size: 36,
                            ringWidth: 0,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            party.cohost!.person.firstName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const Text(
                            ' · ${Strings.coHostCanPost}',
                            style: TextStyle(color: AppTheme.muted),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 22),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Expanded(
                          child: Text.rich(
                            TextSpan(
                              style: TextStyle(
                                fontSize: 22,
                                letterSpacing: -0.6,
                                fontWeight: FontWeight.w300,
                                color: AppTheme.soft,
                              ),
                              children: [
                                TextSpan(text: '${Strings.the} '),
                                TextSpan(
                                  text: Strings.rounds,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Text(
                          Strings.soFar(
                            party.rounds.where((r) => !r.suggested).length,
                          ),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (final round in party.rounds.where((r) => !r.suggested))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _RoundRow(
                          round: round,
                          current: round == current,
                          onTap: () => onOpenRound(round.card),
                        ),
                      ),
                    for (final round in suggestions)
                      _Suggestion(
                        round: round,
                        canManage: party.canManage,
                        busy: provider.busy,
                        onConfirm: () =>
                            _run(context, provider.confirm(round.card.id)),
                        onDecline: () =>
                            _run(context, provider.decline(round.card.id)),
                      ),
                    if (party.live && party.here)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: OutlinedButton.icon(
                          onPressed: provider.busy
                              ? null
                              : () => _newRound(context, party),
                          icon: const Icon(Icons.add_rounded),
                          label: Text(
                            party.canManage
                                ? Strings.postRound
                                : Strings.suggestRound,
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.ink,
                            backgroundColor: AppTheme.card,
                            side: const BorderSide(color: AppTheme.line),
                            minimumSize: const Size.fromHeight(52),
                            shape: const StadiumBorder(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (party.live && party.here)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.gutter,
                  0,
                  AppSizes.gutter,
                  16,
                ),
                child: party.hosting
                    ? InkButton(
                        label: Strings.endNow,
                        icon: Icons.nightlight_round,
                        busy: provider.busy,
                        onPressed: () => _end(context),
                      )
                    : TextButton(
                        onPressed: provider.busy
                            ? null
                            : () => _run(context, provider.leave()),
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.muted,
                          minimumSize: const Size(48, 48),
                        ),
                        child: const Text(Strings.leaveParty),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppTheme.muted),
          ),
        ],
      ),
    ),
  );
}

class _RoundRow extends StatelessWidget {
  const _RoundRow({
    required this.round,
    required this.current,
    required this.onTap,
  });

  final Round round;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final card = round.card;
    return Material(
      color: current ? AppTheme.lime : AppTheme.card,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
          child: Row(
            children: [
              DrinkIcon(card.category, height: 48),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Strings.roundAt(round.number, clock(card.meetupAt)),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.muted,
                      ),
                    ),
                    Text(
                      card.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                round.finished || card.status == 'LIVE'
                    ? Strings.finished
                    : Strings.percentFull(card.percentFull),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Suggestion extends StatelessWidget {
  const _Suggestion({
    required this.round,
    required this.canManage,
    required this.busy,
    required this.onConfirm,
    required this.onDecline,
  });

  final Round round;
  final bool canManage;
  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final card = round.card;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.ink,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            Strings.nextRound,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              color: AppTheme.lime,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              DrinkIcon(card.category, height: 48),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Strings.roundSuggestedBy(round.number),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.onInkMuted,
                      ),
                    ),
                    Text(
                      card.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.card,
                      ),
                    ),
                    Text(
                      '${mwkShort(card.pledgedMwk)} / ${mwkShort(card.priceMwk)} MWK · ${Strings.percentFull(card.percentFull)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.onInkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (canManage) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: busy ? null : onConfirm,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.lime,
                      foregroundColor: AppTheme.ink,
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      Strings.confirmRound,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: busy ? null : onDecline,
                  style: TextButton.styleFrom(foregroundColor: AppTheme.card),
                  child: const Text(Strings.notNow),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
