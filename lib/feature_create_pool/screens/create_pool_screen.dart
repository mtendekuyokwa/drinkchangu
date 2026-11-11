import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/functions/app_services.dart';
import '../../common/functions/format.dart';
import '../../common/models/drink_category.dart';
import '../../common/widgets/circle_icon_button.dart';
import '../../common/widgets/drink_icon.dart';
import '../../common/widgets/ink_button.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_crews/models/crew.dart';
import '../../feature_login/providers/session_provider.dart';
import '../../feature_pools/models/pool_detail.dart';
import '../models/pool_draft.dart';
import '../functions/venues_api.dart';
import '../providers/create_pool_provider.dart';
import 'add_venue_screen.dart';
import '../widgets/drink_picker_sheet.dart';
import '../widgets/venue_picker_sheet.dart';

/// "Start a pool". Answers the new pool, or null if they backed out.
class CreatePoolScreen extends StatelessWidget {
  const CreatePoolScreen({super.key, this.wanted, this.crew});

  final DrinkCategory? wanted;

  /// Invited when the pool is posted.
  final Crew? crew;

  static Future<PoolDetail?> open(
    BuildContext context, {
    DrinkCategory? wanted,
    Crew? crew,
  }) => Navigator.of(context).push(
    MaterialPageRoute<PoolDetail>(
      builder: (_) => CreatePoolScreen(wanted: wanted, crew: crew),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionProvider>().me;
    return ChangeNotifierProvider(
      create: (context) => CreatePoolProvider(
        api: context.read<AppServices>().api,
        locate: context.read<AppServices>().locate,
        savedLocation: me?.lat != null && me?.lng != null
            ? (lat: me!.lat!, lng: me.lng!)
            : null,
        wanted: wanted,
        crewId: crew?.id,
      )..load(),
      child: _CreatePool(crew: crew),
    );
  }
}

class _CreatePool extends StatelessWidget {
  const _CreatePool({this.crew});

  final Crew? crew;

  Future<void> _post(BuildContext context) async {
    final result = await context.read<CreatePoolProvider>().post();
    if (!context.mounted) return;
    if (!result.ok) {
      showSnack(context, result.message!);
      return;
    }
    HapticFeedback.heavyImpact();
    Navigator.pop(context, result.value);
  }

  Future<void> _addSpot(BuildContext context) async {
    final provider = context.read<CreatePoolProvider>();
    final added = await AddVenueScreen.open(context);
    if (added == true) await provider.load();
  }

  Future<void> _pickTime(BuildContext context) async {
    final provider = context.read<CreatePoolProvider>();
    final now = DateTime.now();
    final initial =
        provider.draft.meetupAt ?? now.add(const Duration(hours: 1));
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (picked == null) return;
    var at = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
    if (at.isBefore(now)) at = at.add(const Duration(days: 1));
    provider.setTime(at);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CreatePoolProvider>();
    final draft = provider.draft;
    final price = draft.price;
    final wanted = draft.wanted;
    Widget body;
    if (provider.loading) {
      body = const Center(
        child: CircularProgressIndicator(color: AppTheme.ink),
      );
    } else if (price == null) {
      body = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          LoadError(
            message: provider.error ?? Strings.noVenuesNearby,
            onRetry: provider.load,
          ),
          TextButton(
            onPressed: () => _addSpot(context),
            style: TextButton.styleFrom(foregroundColor: AppTheme.ink),
            child: const Text(
              Strings.cantFindIt,
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      );
    } else {
      final now = DateTime.now();
      final inAnHour = CreatePoolProvider.inAboutAnHour(now);
      final tonight = DateTime(now.year, now.month, now.day, 20);
      final showTonight =
          tonight.difference(now) >= const Duration(minutes: 30);
      final at = draft.meetupAt;
      final pickedOther =
          at != null && at != inAnHour && !(showTonight && at == tonight);
      body = ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.gutter,
          0,
          AppSizes.gutter,
          24,
        ),
        children: [
          const SizedBox(height: 24),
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
                TextSpan(text: '${Strings.startA} '),
                TextSpan(
                  text: Strings.pool,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _DrinkCard(
            onChange: () async {
              final picked = await showDrinkPicker(
                context,
                venues: provider.nearby,
                current: price,
                api: VenuesApi(context.read<AppServices>().api),
                onChanged: provider.load,
              );
              if (picked != null) provider.setPrice(picked);
            },
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => _addSpot(context),
              style: TextButton.styleFrom(foregroundColor: AppTheme.ink),
              child: const Text(
                Strings.cantFindIt,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const _WhereCard(),
          const SizedBox(height: 22),
          _Label(Strings.when),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Choice(
                label: Strings.inOneHour,
                selected: at == inAnHour,
                onTap: () => provider.setTime(inAnHour),
              ),
              if (showTonight)
                _Choice(
                  label: Strings.tonightAt(clock(tonight)),
                  selected: at == tonight,
                  onTap: () => provider.setTime(tonight),
                ),
              _Choice(
                label: pickedOther ? whenLabel(at) : Strings.pickTime,
                selected: pickedOther,
                onTap: () => _pickTime(context),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _Stepper(
                  label: Strings.maxPeople,
                  value: '${draft.maxPeople}',
                  onLess: draft.maxPeople > CreatePoolProvider.minPeople
                      ? () => provider.setMaxPeople(draft.maxPeople - 1)
                      : null,
                  onMore: draft.maxPeople < CreatePoolProvider.maxPeople
                      ? () => provider.setMaxPeople(draft.maxPeople + 1)
                      : null,
                ),
              ),
              const SizedBox(width: AppSizes.gap),
              Expanded(
                child: _Stepper(
                  label: Strings.youChipInMwk,
                  value: mwk(draft.pledgeMwk),

                  onLess: draft.pledgeMwk > CreatePoolProvider.step
                      ? () => provider.setPledge(
                          draft.pledgeMwk - CreatePoolProvider.step,
                        )
                      : null,
                  onMore: draft.pledgeMwk < price.priceMwk
                      ? () => provider.setPledge(
                          draft.pledgeMwk + CreatePoolProvider.step,
                        )
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
            decoration: BoxDecoration(
              color: AppTheme.card,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        Strings.verifiedPeopleOnly,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        draft.mustBeVerifiedOnly
                            ? Strings.privateNeedsVerified
                            : Strings.lockedForUnverified,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: draft.verifiedOnly || draft.mustBeVerifiedOnly,
                  onChanged: draft.mustBeVerifiedOnly
                      ? null
                      : provider.setVerifiedOnly,
                  activeTrackColor: AppTheme.ink,
                  activeThumbColor: AppTheme.lime,
                ),
              ],
            ),
          ),
        ],
      );
    }

    final problem = provider.problem;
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
                  const SizedBox(width: 14),
                  if (crew != null)
                    Text(
                      Strings.withCrew(crew!.name),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else if (wanted != null)
                    Text(
                      Strings.inTheMoodFor(wanted.label),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.muted,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(child: body),
            if (price != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.gutter,
                  0,
                  AppSizes.gutter,
                  16,
                ),
                child: InkButton(
                  label: Strings.postPool,
                  subtitle: problem,
                  busy: provider.posting,
                  onPressed: problem == null ? () => _post(context) : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DrinkCard extends StatelessWidget {
  const _DrinkCard({required this.onChange});

  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final price = context.watch<CreatePoolProvider>().draft.price!;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppTheme.canvas,
              borderRadius: BorderRadius.circular(18),
            ),
            alignment: Alignment.center,
            child: DrinkIcon(price.category, height: 56),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${price.drinkName}, ${sizeLabel(price.sizeMl)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${mwk(price.priceMwk)} MWK',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: price.verified
                            ? const Color(0xFF6BBF3A)
                            : AppTheme.butter,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        price.verified
                            ? Strings.priceConfirmed
                            : Strings.priceUnconfirmed,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onChange,
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.ink,
              minimumSize: const Size(48, 48),
            ),
            child: const Text(
              Strings.change,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WhereCard extends StatelessWidget {
  const _WhereCard();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CreatePoolProvider>();
    final draft = provider.draft;
    final price = draft.price!;
    final buyVenue = provider.nearby.firstWhere((v) => v.id == price.venueId);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Stop(
            number: 1,
            label: Strings.buyAt,
            title: buyVenue.name,
            trailing: buyVenue.typeLabel,
            dark: true,
          ),
          const SizedBox(height: 14),
          if (draft.meet == MeetKind.private)
            Row(
              children: [
                const _Dot(number: 2, dark: false),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    initialValue: draft.address,
                    onChanged: provider.setAddress,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: Strings.addressHint,
                      counterText: '',
                      isDense: true,
                      filled: true,
                      fillColor: AppTheme.canvas,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: draft.meet == MeetKind.venue
                  ? () async {
                      final venue = await showVenuePicker(
                        context,
                        venues: provider.drinkVenues,
                      );
                      if (venue != null) provider.setMeetVenue(venue);
                    }
                  : null,
              child: _Stop(
                number: 2,
                label: Strings.drinkAt,
                title: draft.meet == MeetKind.same
                    ? buyVenue.name
                    : (draft.meetVenue?.name ?? Strings.pickVenue),
                trailing:
                    draft.meet == MeetKind.venue && draft.meetVenue != null
                    ? [
                        draft.meetVenue!.typeLabel,
                        if (draft.meetVenue!.distanceKm != null)
                          '${draft.meetVenue!.distanceKm} km',
                      ].join(' · ')
                    : null,
                dark: false,
              ),
            ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (kind, label) in [
                (MeetKind.same, Strings.samePlace),
                (MeetKind.venue, Strings.aVenue),
                (MeetKind.private, Strings.privatePlaceOption),
              ])
                _Choice(
                  label: label,
                  selected: draft.meet == kind,
                  onTap: () => provider.setMeet(kind),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({
    required this.number,
    required this.label,
    required this.title,
    required this.dark,
    this.trailing,
  });

  final int number;
  final String label;
  final String title;
  final String? trailing;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Dot(number: number, dark: dark),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: AppTheme.muted),
              ),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(fontSize: 12, color: AppTheme.muted),
          ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.number, required this.dark});

  final int number;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: dark ? AppTheme.ink : AppTheme.lime,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        '$number',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: dark ? AppTheme.card : AppTheme.ink,
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13, color: AppTheme.muted),
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: AppTheme.ink,
      backgroundColor: AppTheme.card,
      side: BorderSide(color: selected ? AppTheme.ink : AppTheme.line),
      shape: const StadiumBorder(),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: selected ? AppTheme.card : AppTheme.ink,
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.onLess,
    required this.onMore,
  });

  final String label;
  final String value;
  final VoidCallback? onLess;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppTheme.muted),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              CircleIconButton(
                icon: Icons.remove_rounded,
                tooltip: '${Strings.fewer} · $label',
                size: 34,
                onPressed: onLess,
              ),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              CircleIconButton(
                icon: Icons.add_rounded,
                tooltip: '${Strings.more} · $label',
                size: 34,
                onPressed: onMore,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
