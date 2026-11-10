import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/models/budget.dart';
import '../../common/models/drink_category.dart';
import '../../common/widgets/circle_icon_button.dart';
import '../../common/widgets/ink_button.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_discover/models/mood.dart';
import '../../feature_discover/providers/discover_provider.dart';
import '../../feature_login/functions/account_api.dart';
import '../../feature_login/providers/session_provider.dart';
import '../../common/functions/app_services.dart';
import '../widgets/mood_drink_tile.dart';

/// What the user wants to drink now. Narrows the deck, or leads into
/// starting a pool. Answers true if they asked to start their own.
class MoodScreen extends StatefulWidget {
  const MoodScreen({super.key});

  /// Pushes the screen with the shell's deck, which lives below the
  /// navigator and so isn't visible to new routes on its own.
  static Future<MoodResult?> open(BuildContext context) {
    final discover = context.read<DiscoverProvider>();
    return Navigator.of(context).push(
      MaterialPageRoute<MoodResult>(
        fullscreenDialog: true,
        builder: (_) => ChangeNotifierProvider.value(
          value: discover,
          child: const MoodScreen(),
        ),
      ),
    );
  }

  @override
  State<MoodScreen> createState() => _MoodScreenState();
}

/// The picks, and whether to start a pool with them rather than browse.
typedef MoodResult = ({Mood mood, bool startPool});

class _MoodScreenState extends State<MoodScreen> {
  late final Set<DrinkCategory> _drinks = {
    ...context.read<DiscoverProvider>().mood.drinks,
  };
  late MoodWhen _when = context.read<DiscoverProvider>().mood.when;
  late Budget? _budget = context.read<SessionProvider>().me?.budget;

  Mood get _mood => Mood(drinks: _drinks, when: _when);

  Future<void> _setBudget(Budget budget) async {
    setState(() => _budget = budget);
    final session = context.read<SessionProvider>();
    final result = await AccountApi(context.read<AppServices>().api)
        .update({'budget': budget.wire});
    if (result.ok && mounted) session.setMe(result.value!);
  }

  @override
  Widget build(BuildContext context) {
    final discover = context.watch<DiscoverProvider>();
    final now = DateTime.now();
    final matching = discover.all.where((c) => _mood.matches(c, now)).length;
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
                  Text(
                    Strings.picked(_drinks.length),
                    style: const TextStyle(fontSize: 13, color: AppTheme.muted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.gutter,
                ),
                children: [
                  const SizedBox(height: 26),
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
                        TextSpan(text: '${Strings.whatsThe}\n'),
                        TextSpan(
                          text: Strings.mood,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.ink,
                          ),
                        ),
                        TextSpan(text: ' ${Strings.tonightQ}'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: AppSizes.gap,
                    crossAxisSpacing: AppSizes.gap,
                    childAspectRatio: 1.75,
                    clipBehavior: Clip.none,
                    children: [
                      for (final drink in DrinkCategory.pickable)
                        MoodDrinkTile(
                          category: drink,
                          count: discover.countFor(drink, _when),
                          selected: _drinks.contains(drink),
                          onTap: () => setState(() {
                            if (!_drinks.remove(drink)) _drinks.add(drink);
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _ChipRow<MoodWhen>(
                    label: Strings.when,
                    values: MoodWhen.values,
                    labelOf: (w) => w.label,
                    selected: _when,
                    onPick: (w) => setState(() => _when = w),
                  ),
                  const SizedBox(height: 18),
                  _ChipRow<Budget>(
                    label: Strings.myShare,
                    values: Budget.values,
                    labelOf: (b) => b.label,
                    selected: _budget,
                    onPick: _setBudget,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.gutter,
                0,
                AppSizes.gutter,
                8,
              ),
              child: InkButton(
                label: Strings.showPools(matching),
                subtitle: matching == 0 ? null : Strings.showPoolsHint,
                onPressed: matching == 0
                    ? null
                    : () => Navigator.pop(context, (
                        mood: _mood,
                        startPool: false,
                      )),
              ),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, (mood: _mood, startPool: true)),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.muted,
                minimumSize: const Size(48, 48),
              ),
              child: const Text.rich(
                TextSpan(
                  text: Strings.orStartMyOwn,
                  children: [
                    TextSpan(
                      text: Strings.startMyOwnPool,
                      style: TextStyle(
                        color: AppTheme.ink,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ChipRow<T> extends StatelessWidget {
  const _ChipRow({
    required this.label,
    required this.values,
    required this.labelOf,
    required this.selected,
    required this.onPick,
  });

  final String label;
  final List<T> values;
  final String Function(T) labelOf;
  final T? selected;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppTheme.muted),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final value in values)
              ChoiceChip(
                label: Text(labelOf(value)),
                selected: value == selected,
                onSelected: (_) => onPick(value),
                showCheckmark: false,
                selectedColor: AppTheme.ink,
                backgroundColor: AppTheme.card,
                side: BorderSide(
                  color: value == selected ? AppTheme.ink : AppTheme.line,
                ),
                shape: const StadiumBorder(),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: value == selected ? AppTheme.card : AppTheme.ink,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
