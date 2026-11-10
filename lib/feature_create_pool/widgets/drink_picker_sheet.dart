import 'package:flutter/material.dart';

import '../../common/functions/format.dart';
import '../../common/models/drink_category.dart';
import '../../common/widgets/drink_icon.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../models/venue.dart';

/// Every listed price nearby, filterable by drink.
Future<VenuePrice?> showDrinkPicker(
  BuildContext context, {
  required List<Venue> venues,
  VenuePrice? current,
}) {
  return showModalBottomSheet<VenuePrice>(
    context: context,
    isScrollControlled: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      builder: (context, scroll) =>
          _DrinkPicker(venues: venues, current: current, scroll: scroll),
    ),
  );
}

class _DrinkPicker extends StatefulWidget {
  const _DrinkPicker({
    required this.venues,
    required this.current,
    required this.scroll,
  });

  final List<Venue> venues;
  final VenuePrice? current;
  final ScrollController scroll;

  @override
  State<_DrinkPicker> createState() => _DrinkPickerState();
}

class _DrinkPickerState extends State<_DrinkPicker> {
  DrinkCategory? _filter;

  @override
  Widget build(BuildContext context) {
    final categories = {
      for (final v in widget.venues)
        for (final p in v.prices) p.category,
    };
    return ListView(
      controller: widget.scroll,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        const Text(
          Strings.pickDrink,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in [
              null,
              ...DrinkCategory.values.where(categories.contains),
            ])
              ChoiceChip(
                label: Text(c?.label ?? Strings.everything),
                selected: _filter == c,
                onSelected: (_) => setState(() => _filter = c),
                showCheckmark: false,
                selectedColor: AppTheme.ink,
                backgroundColor: AppTheme.card,
                side: BorderSide(
                  color: _filter == c ? AppTheme.ink : AppTheme.line,
                ),
                shape: const StadiumBorder(),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _filter == c ? AppTheme.card : AppTheme.ink,
                ),
              ),
          ],
        ),
        for (final venue in widget.venues)
          if (venue.prices.any(
            (p) => _filter == null || p.category == _filter,
          )) ...[
            Padding(
              padding: const EdgeInsets.only(top: 18, bottom: 8),
              child: Text(
                [
                  venue.name,
                  venue.typeLabel,
                  if (venue.distanceKm != null)
                    distanceLabel(venue.distanceKm!),
                ].join(' · '),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.muted,
                ),
              ),
            ),
            for (final price in venue.prices)
              if (_filter == null || price.category == _filter)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: price.id == widget.current?.id
                        ? AppTheme.lime
                        : AppTheme.card,
                    borderRadius: BorderRadius.circular(20),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      leading: DrinkIcon(price.category, height: 44),
                      title: Text(
                        price.drinkName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(sizeLabel(price.sizeMl)),
                      trailing: Text(
                        '${mwk(price.priceMwk)} MWK',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      onTap: () => Navigator.pop(context, price),
                    ),
                  ),
                ),
          ],
      ],
    );
  }
}
