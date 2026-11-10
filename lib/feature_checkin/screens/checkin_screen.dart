import 'package:flutter/material.dart';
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
import '../functions/checkin_api.dart';
import '../models/checkin_sheet.dart';

/// "How was the crew?": mark who came and rate them. Answers can be changed
/// for a week.
class CheckinScreen extends StatefulWidget {
  const CheckinScreen({super.key, required this.poolId});

  final String poolId;

  static Future<void> open(BuildContext context, {required String poolId}) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => CheckinScreen(poolId: poolId),
        ),
      );

  @override
  State<CheckinScreen> createState() => _CheckinScreenState();
}

class _CheckinScreenState extends State<CheckinScreen> {
  late final CheckinApi _api = CheckinApi(context.read<AppServices>().api);
  CheckinSheet? _sheet;
  String? _error;
  bool _sending = false;
  final Map<String, bool> _came = {};
  final Map<String, int> _stars = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await _api.sheet(widget.poolId);
    if (!mounted) return;
    setState(() {
      _sheet = result.value;
      _error = result.message;
      for (final p in result.value?.people ?? const <CheckinPerson>[]) {
        final came =
            p.came ??
            (p.knownFromTill == null ? null : p.knownFromTill == 'SHOWED');
        if (came != null) _came[p.id] = came;
        if (p.stars != null) _stars[p.id] = p.stars!;
      }
    });
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    final result = await _api.submit(widget.poolId, [
      for (final MapEntry(key: id, value: came) in _came.entries)
        (userId: id, came: came, stars: came ? _stars[id] : null),
    ]);
    if (!mounted) return;
    setState(() => _sending = false);
    showSnack(context, result.ok ? Strings.ratingsSent : result.message!);
    if (result.ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final sheet = _sheet;
    return Scaffold(
      body: SafeArea(
        child: sheet == null
            ? (_error != null
                  ? LoadError(message: _error!, onRetry: _load)
                  : const Center(
                      child: CircularProgressIndicator(color: AppTheme.ink),
                    ))
            : Column(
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
                        Expanded(
                          child: Text(
                            '${sheet.drinkName} · ${whenLabel(sheet.meetupAt)}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.muted,
                            ),
                          ),
                        ),
                        CircleIconButton(
                          icon: Icons.close_rounded,
                          tooltip: Strings.close,
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSizes.gutter,
                        18,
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
                              TextSpan(
                                text: '${Strings.howWas}\n${Strings.theLower} ',
                              ),
                              TextSpan(
                                text: Strings.theCrewQ,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          Strings.checkinBody,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: AppTheme.muted,
                          ),
                        ),
                        const SizedBox(height: 18),
                        for (final p in sheet.people) ...[
                          _PersonCard(
                            person: p,
                            came: _came[p.id],
                            stars: _stars[p.id],
                            onCame: (came) =>
                                setState(() => _came[p.id] = came),
                            onStars: (stars) =>
                                setState(() => _stars[p.id] = stars),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSizes.gutter,
                      0,
                      AppSizes.gutter,
                      16,
                    ),
                    child: InkButton(
                      label: Strings.sendRatings,
                      busy: _sending,
                      onPressed: _came.isEmpty ? null : _send,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({
    required this.person,
    required this.came,
    required this.stars,
    required this.onCame,
    required this.onStars,
  });

  final CheckinPerson person;
  final bool? came;
  final int? stars;
  final ValueChanged<bool> onCame;
  final ValueChanged<int> onStars;

  @override
  Widget build(BuildContext context) {
    Widget toggle(String label, bool value) {
      final on = came == value;
      return ChoiceChip(
        label: Text(label),
        selected: on,
        onSelected: (_) => onCame(value),
        showCheckmark: false,
        selectedColor: value ? AppTheme.lime : AppTheme.ink,
        backgroundColor: AppTheme.canvas,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: on && !value ? AppTheme.card : AppTheme.ink,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Avatar(
                name: person.name,
                photoUrl: person.photoUrl,
                size: 42,
                ringWidth: 0,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.name.split(' ').first,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${mwk(person.pledgeMwk)} MWK',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              toggle(Strings.came, true),
              const SizedBox(width: 8),
              toggle(Strings.noShow, false),
            ],
          ),
          if (came == true) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => onStars(i),
                    tooltip: '$i ${Strings.rateStars}',
                    icon: Icon(
                      (stars ?? 0) >= i
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: (stars ?? 0) >= i
                          ? AppTheme.ink
                          : AppTheme.onInkMuted,
                      size: 30,
                    ),
                  ),
                const SizedBox(width: 6),
                if (stars != null)
                  Flexible(
                    child: Text(
                      Strings.starWords[stars! - 1],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
