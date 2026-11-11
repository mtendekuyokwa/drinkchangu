import 'package:flutter/material.dart';

import '../../common/functions/format.dart';
import '../../common/models/drink_category.dart';
import '../../common/widgets/drink_icon.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../functions/venues_api.dart';
import '../models/venue.dart';
import 'price_sheet.dart';

/// Every listed price nearby, filterable by drink. With [api], each venue
/// offers "+ Add a price" and unconfirmed prices a "Confirm"; [onChanged]
/// runs after either so the caller can reload.
Future<VenuePrice?> showDrinkPicker(
  BuildContext context, {
  required List<Venue> venues,
  VenuePrice? current,
  VenuesApi? api,
  VoidCallback? onChanged,
}) {
  return showModalBottomSheet<VenuePrice>(
    context: context,
    isScrollControlled: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      builder: (context, scroll) => _DrinkPicker(
        venues: venues,
        current: current,
        scroll: scroll,
        api: api,
        onChanged: onChanged,
      ),
    ),
  );
}

class _DrinkPicker extends StatefulWidget {
  const _DrinkPicker({
    required this.venues,
    required this.current,
    required this.scroll,
    this.api,
    this.onChanged,
  });

  final List<Venue> venues;
  final VenuePrice? current;
  final ScrollController scroll;
  final VenuesApi? api;
  final VoidCallback? onChanged;

  @override
  State<_DrinkPicker> createState() => _DrinkPickerState();
}

class _DrinkPickerState extends State<_DrinkPicker> {
  DrinkCategory? _filter;

  /// Prices confirmed while the sheet is open.
  final Set<String> _confirmed = {};

  Future<void> _addPrice(Venue venue) async {
    final api = widget.api!;
    final price = await showPriceSheet(context, venueName: venue.name);
    if (price == null || !mounted) return;
    final result = await api.reportPrice(venue.id, price);
    if (!mounted) return;
    showSnack(context, result.ok ? Strings.priceAdded : result.message!);
    if (result.ok) {
      Navigator.pop(context);
      widget.onChanged?.call();
    }
  }

  Future<void> _confirm(VenuePrice price) async {
    final result = await widget.api!.confirmPrice(price.id);
    if (!mounted) return;
    showSnack(
      context,
      result.ok ? Strings.priceConfirmedThanks : result.message!,
    );
    if (result.ok) {
      setState(() => _confirmed.add(price.id));
      widget.onChanged?.call();
    }
  }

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
        for (final venue in widget.venues) ...[
          Padding(
            padding: const EdgeInsets.only(top: 18, bottom: 8),
            child: Row(
              children: [
                Expanded(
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
                if (widget.api != null)
                  TextButton(
                    onPressed: () => _addPrice(venue),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.ink,
                      minimumSize: const Size(48, 40),
                    ),
                    child: const Text(
                      Strings.addPrice,
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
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
                    subtitle: Text(
                      price.verified || _confirmed.contains(price.id)
                          ? sizeLabel(price.sizeMl)
                          : '${sizeLabel(price.sizeMl)} · ${Strings.priceUnconfirmed}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${mwk(price.priceMwk)} MWK',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (widget.api != null &&
                            !price.verified &&
                            !_confirmed.contains(price.id))
                          IconButton(
                            tooltip: Strings.confirmPriceHint,
                            icon: const Icon(Icons.task_alt_rounded),
                            onPressed: () => _confirm(price),
                          ),
                      ],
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
