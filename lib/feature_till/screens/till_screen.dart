import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/functions/app_services.dart';
import '../../common/functions/format.dart';
import '../../common/widgets/avatar.dart';
import '../../common/widgets/circle_icon_button.dart';
import '../../common/widgets/ink_button.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_login/providers/session_provider.dart';
import '../functions/till_api.dart';
import '../models/till.dart';
import '../providers/till_provider.dart';
import '../widgets/missing_sheet.dart';

/// Everyone meets at the buy-at venue, taps "I'm here", and the app works
/// out exactly what each person pays. The host enters the till price and
/// settles up.
class TillScreen extends StatelessWidget {
  const TillScreen({
    super.key,
    required this.poolId,
    required this.place,
    required this.canManage,
  });

  final String poolId;
  final String place;
  final bool canManage;

  static Future<void> open(
    BuildContext context, {
    required String poolId,
    required String place,
    required bool canManage,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          TillScreen(poolId: poolId, place: place, canManage: canManage),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          TillProvider(api: context.read<AppServices>().api, poolId: poolId)
            ..load(),
      child: _Till(place: place, canManage: canManage),
    );
  }
}

class _Till extends StatelessWidget {
  const _Till({required this.place, required this.canManage});

  final String place;
  final bool canManage;

  Future<void> _run(
    BuildContext context,
    Future<dynamic> Function() action,
  ) async {
    final result = await action();
    if (context.mounted && !result.ok) {
      showSnack(context, result.message as String);
    }
  }

  Future<void> _enterPrice(BuildContext context, Till till) async {
    final controller = TextEditingController(
      text: '${till.tillPriceMwk ?? till.listedPriceMwk}',
    );
    final value = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.canvas,
        title: const Text(
          Strings.tillPriceQ,
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            hintText: Strings.tillPriceHint,
            suffixText: 'MWK',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: AppTheme.ink),
            child: const Text(Strings.cancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, int.tryParse(controller.text)),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.ink),
            child: const Text(Strings.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null && value > 0 && context.mounted) {
      await _run(context, () => context.read<TillProvider>().setPrice(value));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TillProvider>();
    final till = provider.till;
    final myId = context.select<SessionProvider, String?>((s) => s.me?.id);
    if (till == null) {
      return Scaffold(
        body: provider.error != null
            ? LoadError(message: provider.error!, onRetry: provider.load)
            : const Center(
                child: CircularProgressIndicator(color: AppTheme.ink),
              ),
      );
    }
    final me = till.people.where((p) => p.id == myId).firstOrNull;
    final counted = [
      for (final p in till.people)
        if (!p.noShow) p,
    ];
    final priceDiffers =
        till.tillPriceMwk != null && till.tillPriceMwk != till.listedPriceMwk;
    final everyoneHere = till.missing.isEmpty;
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
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${clock(DateTime.now())} · $place',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.muted,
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
                    22,
                    AppSizes.gutter,
                    20,
                  ),
                  children: [
                    const Text.rich(
                      TextSpan(
                        style: TextStyle(
                          fontSize: 40,
                          height: 1.05,
                          letterSpacing: -1.5,
                          fontWeight: FontWeight.w300,
                          color: AppTheme.soft,
                        ),
                        children: [
                          TextSpan(text: '${Strings.atThe} '),
                          TextSpan(
                            text: Strings.till,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _Arrivals(
                      till: till,
                      me: me,
                      onArrive: () => _run(context, provider.arrive),
                      busy: provider.busy,
                    ),
                    const SizedBox(height: 12),
                    if (priceDiffers)
                      _PriceCheck(till: till, people: counted.length)
                    else if (canManage && !till.paid)
                      OutlinedButton.icon(
                        onPressed: () => _enterPrice(context, till),
                        icon: const Icon(Icons.receipt_long_rounded),
                        label: const Text(Strings.setTillPrice),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.ink,
                          backgroundColor: AppTheme.card,
                          side: BorderSide.none,
                          minimumSize: const Size.fromHeight(52),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    const SizedBox(height: 12),
                    _Shares(till: till, myId: myId),
                    if (canManage && !everyoneHere && !till.paid)
                      Center(
                        child: TextButton(
                          onPressed: () async {
                            final option = await showMissingSheet(
                              context,
                              till: till,
                            );
                            if (option != null && context.mounted) {
                              await _run(
                                context,
                                () => provider.resolve(option),
                              );
                              if (option == TillOption.stop &&
                                  context.mounted) {
                                Navigator.pop(context);
                              }
                            }
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.ink,
                            minimumSize: const Size(48, 48),
                          ),
                          child: const Text(
                            Strings.somebodyMissing,
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    if (till.waitUntil != null &&
                        till.waitUntil!.isAfter(DateTime.now()))
                      Center(
                        child: Text(
                          Strings.waitingUntil(clock(till.waitUntil!)),
                          style: const TextStyle(color: AppTheme.muted),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.gutter,
                0,
                AppSizes.gutter,
                16,
              ),
              child: till.paid
                  ? const InkButton(
                      label: Strings.paidDone,
                      icon: Icons.check_rounded,
                      onPressed: null,
                    )
                  : canManage
                  ? InkButton(
                      label: Strings.wevePaid,
                      subtitle: everyoneHere
                          ? '${mwk(till.totalMwk)} MWK · ${Strings.wevePaidSub}'
                          : Strings.waitingForEveryone,
                      icon: Icons.check_rounded,
                      busy: provider.busy,
                      onPressed: everyoneHere
                          ? () => _run(context, provider.paid)
                          : null,
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _Arrivals extends StatelessWidget {
  const _Arrivals({
    required this.till,
    required this.me,
    required this.onArrive,
    required this.busy,
  });

  final Till till;
  final TillPerson? me;
  final VoidCallback onArrive;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            Strings.hereOf(till.arrivedCount, till.countedCount),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final p in till.people)
                Semantics(
                  label:
                      '${p.name}, ${p.noShow
                          ? Strings.noShow
                          : p.arrived
                          ? Strings.here
                          : Strings.onTheWay}',
                  excludeSemantics: true,
                  child: SizedBox(
                    width: 52,
                    child: Column(
                      children: [
                        Opacity(
                          opacity: p.arrived ? 1 : 0.4,
                          child: Avatar(
                            name: p.name,
                            photoUrl: p.photoUrl,
                            size: 44,
                            ringWidth: p.arrived ? 2 : 0,
                            ring: AppTheme.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          p.noShow
                              ? Strings.noShow
                              : p.arrived
                              ? Strings.here
                              : Strings.onTheWay,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: p.arrived ? AppTheme.ink : AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (me != null && !me!.arrived && !me!.noShow && !till.paid) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: busy ? null : onArrive,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.lime,
                  foregroundColor: AppTheme.ink,
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text(Strings.imHere),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PriceCheck extends StatelessWidget {
  const _PriceCheck({required this.till, required this.people});

  final Till till;
  final int people;

  @override
  Widget build(BuildContext context) {
    final diff = till.tillPriceMwk! - till.listedPriceMwk;
    final each = people == 0 ? 0 : (diff / people).ceil();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.butter,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            Strings.priceCheck,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            Strings.tillSays(mwk(till.tillPriceMwk!), mwk(till.listedPriceMwk)),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          if (diff > 0)
            Text(
              Strings.tillDiff(mwk(diff), mwk(each), people),
              style: const TextStyle(fontSize: 13),
            ),
        ],
      ),
    );
  }
}

class _Shares extends StatelessWidget {
  const _Shares({required this.till, required this.myId});

  final Till till;
  final String? myId;

  @override
  Widget build(BuildContext context) {
    final payers = [
      for (final p in till.people)
        if (!p.noShow) p,
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        children: [
          for (final p in payers)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      p.id == myId ? Strings.you : p.firstName,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: p.id == myId
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (p.extraMwk != 0)
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Text(
                        '${p.extraMwk > 0 ? '+' : '−'}${mwk(p.extraMwk.abs())}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: p.extraMwk > 0
                              ? AppTheme.danger
                              : const Color(0xFF3E8E1F),
                        ),
                      ),
                    ),
                  Text(
                    mwk(p.amountMwk),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          const Divider(color: Color(0xFFEFEFEC)),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    Strings.totalAtTill,
                    style: TextStyle(fontSize: 15, color: AppTheme.muted),
                  ),
                ),
                Text(
                  '${mwk(till.totalMwk)} MWK',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
