import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/functions/app_services.dart';
import '../../common/models/person.dart';
import '../../common/widgets/avatar.dart';
import '../../common/widgets/circle_icon_button.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/fonts.dart';
import '../../constants/strings.dart';
import '../../feature_pools/functions/pools_api.dart';
import '../functions/crews_api.dart';
import '../models/crew.dart';
import '../widgets/crew_name_dialog.dart';
import '../widgets/friend_picker_sheet.dart';

/// Your crews, and a nudge to save last night's people as one.
class CrewsScreen extends StatefulWidget {
  const CrewsScreen({super.key, required this.onRound});

  /// "Round": start a pool with this crew invited.
  final void Function(Crew crew) onRound;

  static Future<void> open(
    BuildContext context, {
    required void Function(Crew) onRound,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => CrewsScreen(onRound: onRound)),
  );

  @override
  State<CrewsScreen> createState() => _CrewsScreenState();
}

class _CrewsScreenState extends State<CrewsScreen> {
  late final CrewsApi _api = CrewsApi(context.read<AppServices>().api);
  List<Crew>? _crews;
  String? _error;

  /// The most recent finished pool, if everyone rated each other 4+.
  ({String poolId, List<Person> people})? _drinkAgain;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final crews = await _api.mine();
    final again = await _findDrinkAgain();
    if (!mounted) return;
    setState(() {
      _crews = crews.value;
      _error = crews.message;
      _drinkAgain = again;
    });
  }

  Future<({String poolId, List<Person> people})?> _findDrinkAgain() async {
    final mine = await PoolsApi(context.read<AppServices>().api).mine();
    final last = mine.value?.past.where((p) => p.status == 'ENDED').firstOrNull;
    if (last == null) return null;
    final offer = await _api.drinkAgain(last.id);
    final value = offer.value;
    if (value == null || !value.eligible) return null;
    return (poolId: last.id, people: value.people);
  }

  Future<void> _saveDrinkAgain() async {
    final again = _drinkAgain!;
    final name = await askCrewName(context);
    if (name == null || !mounted) return;
    final result = await _api.saveFromPool(again.poolId, name);
    if (!mounted) return;
    showSnack(context, result.ok ? Strings.crewSaved : result.message!);
    if (result.ok) await _load();
  }

  Future<void> _newCrew() async {
    final friends = await _api.friends();
    if (!mounted) return;
    if (!friends.ok) {
      showSnack(context, friends.message!);
      return;
    }
    final ids = await showFriendPicker(context, friends: friends.value!);
    if (ids == null || !mounted) return;
    final name = await askCrewName(context);
    if (name == null || !mounted) return;
    final result = await _api.create(name, ids);
    if (!mounted) return;
    showSnack(context, result.ok ? Strings.crewSaved : result.message!);
    if (result.ok) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final crews = _crews;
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
                  OutlinedButton(
                    onPressed: _newCrew,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.ink,
                      backgroundColor: AppTheme.card,
                      side: const BorderSide(color: AppTheme.line),
                      shape: const StadiumBorder(),
                      minimumSize: const Size(48, 44),
                    ),
                    child: const Text(
                      Strings.newCrew,
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: crews == null
                  ? (_error != null
                        ? LoadError(message: _error!, onRetry: _load)
                        : const Center(
                            child: CircularProgressIndicator(
                              color: AppTheme.ink,
                            ),
                          ))
                  : RefreshIndicator(
                      color: AppTheme.ink,
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSizes.gutter,
                          22,
                          AppSizes.gutter,
                          24,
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
                                TextSpan(text: '${Strings.your} '),
                                TextSpan(
                                  text: Strings.crews,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          if (_drinkAgain != null) ...[
                            _DrinkAgain(
                              people: _drinkAgain!.people,
                              onSave: _saveDrinkAgain,
                              onDismiss: () =>
                                  setState(() => _drinkAgain = null),
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (crews.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Text(
                                Strings.noCrewsYet,
                                style: TextStyle(
                                  fontSize: 15,
                                  height: 1.4,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ),
                          for (final crew in crews) ...[
                            _CrewCard(
                              crew: crew,
                              onRound: () => widget.onRound(crew),
                            ),
                            const SizedBox(height: 10),
                          ],
                          const SizedBox(height: 10),
                          const Text(
                            Strings.crewPingedFirst,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: AppTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrinkAgain extends StatelessWidget {
  const _DrinkAgain({
    required this.people,
    required this.onSave,
    required this.onDismiss,
  });

  final List<Person> people;
  final VoidCallback onSave;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.lime,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            Strings.lastNight,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            Strings.drinkAgainWith,
            style: TextStyle(
              fontSize: 22,
              height: 1.1,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              AvatarStack(
                people: [for (final p in people) (p.name, p.photoUrl)],
                size: 34,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(Strings.allRated4, style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            children: [
              FilledButton(
                onPressed: onSave,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.ink,
                  foregroundColor: AppTheme.lime,
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  Strings.saveAsCrew,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              TextButton(
                onPressed: onDismiss,
                style: TextButton.styleFrom(foregroundColor: AppTheme.ink),
                child: const Text(Strings.notNow),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CrewCard extends StatelessWidget {
  const _CrewCard({required this.crew, required this.onRound});

  final Crew crew;
  final VoidCallback onRound;

  String? _out(DateTime? at) {
    if (at == null) return null;
    final days = DateTime.now().difference(at).inDays;
    final ago = days < 1
        ? 'today'
        : days < 14
        ? '$days days'
        : '${(days / 7).round()} weeks';
    return days < 1 ? 'out today' : Strings.outAgo(ago);
  }

  @override
  Widget build(BuildContext context) {
    final average = crew.rating?.average;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  crew.name,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  Strings.crewMeta(
                    crew.members.length,
                    average?.toStringAsFixed(1),
                    _out(crew.lastOutAt),
                  ),
                  style: const TextStyle(fontSize: 12, color: AppTheme.muted),
                ),
                const SizedBox(height: 10),
                AvatarStack(
                  people: [
                    for (final p in crew.members.take(5)) (p.name, p.photoUrl),
                  ],
                  size: 30,
                ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: onRound,
            icon: const Icon(Icons.local_bar_rounded, size: 18),
            label: const Text(Strings.round2),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.ink,
              foregroundColor: AppTheme.lime,
              shape: const StadiumBorder(),
              minimumSize: const Size(48, 48),
              textStyle: const TextStyle(
                fontFamily: Fonts.interTight,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
