import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/functions/app_services.dart';
import '../../common/functions/format.dart';
import '../../common/widgets/circle_icon_button.dart';
import '../../common/widgets/ink_button.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../functions/venues_api.dart';
import '../widgets/price_sheet.dart';

/// "Add a spot": a bar, shop or lodge that isn't listed, pinned where you
/// stand, with the prices you saw. Pops true once added.
class AddVenueScreen extends StatefulWidget {
  const AddVenueScreen({super.key});

  static Future<bool?> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute<bool>(builder: (_) => const AddVenueScreen()));

  @override
  State<AddVenueScreen> createState() => _AddVenueScreenState();
}

class _AddVenueScreenState extends State<AddVenueScreen> {
  final _name = TextEditingController();
  final _area = TextEditingController();
  String _type = 'BAR';
  final List<PriceDraft> _prices = [];
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _area.dispose();
    super.dispose();
  }

  Future<void> _addPrice() async {
    final price = await showPriceSheet(context);
    if (price != null) setState(() => _prices.add(price));
  }

  Future<void> _save() async {
    final services = context.read<AppServices>();
    setState(() => _saving = true);
    final located = await services.locate();
    final at = located.at;
    if (at == null) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, located.error ?? Strings.locationOff);
      }
      return;
    }
    final result = await VenuesApi(services.api).create(
      name: _name.text.trim(),
      type: _type,
      lat: at.lat,
      lng: at.lng,
      area: _area.text.trim(),
      prices: _prices,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (!result.ok) {
      showSnack(context, result.message!);
      return;
    }
    showSnack(context, Strings.spotAdded);
    Navigator.pop(context, true);
  }

  InputDecoration _decoration(String label, {String? hint}) => InputDecoration(
    labelText: label,
    hintText: hint,
    counterText: '',
    filled: true,
    fillColor: AppTheme.card,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: BorderSide.none,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final ready = _name.text.trim().length >= 2;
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
                ],
              ),
            ),
            Expanded(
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
                        TextSpan(text: '${Strings.addA} '),
                        TextSpan(
                          text: Strings.spot,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _name,
                    maxLength: 60,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => setState(() {}),
                    decoration: _decoration(
                      Strings.venueName,
                      hint: Strings.venueNameHint,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final MapEntry(key: code, value: label)
                          in Strings.venueTypes.entries)
                        ChoiceChip(
                          label: Text(label),
                          selected: _type == code,
                          onSelected: (_) => setState(() => _type = code),
                          showCheckmark: false,
                          selectedColor: AppTheme.ink,
                          backgroundColor: AppTheme.card,
                          side: BorderSide(
                            color: _type == code ? AppTheme.ink : AppTheme.line,
                          ),
                          shape: const StadiumBorder(),
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: _type == code ? AppTheme.card : AppTheme.ink,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _area,
                    maxLength: 40,
                    textCapitalization: TextCapitalization.words,
                    decoration: _decoration(Strings.areaHint),
                  ),
                  const SizedBox(height: 6),
                  const Row(
                    children: [
                      Icon(
                        Icons.my_location_rounded,
                        size: 16,
                        color: AppTheme.muted,
                      ),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          Strings.usesWhereYouAre,

                          style: TextStyle(fontSize: 12, color: AppTheme.muted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    Strings.pricesYouSaw,
                    style: TextStyle(fontSize: 13, color: AppTheme.muted),
                  ),
                  const SizedBox(height: 8),
                  if (_prices.isNotEmpty)
                    Material(
                      color: AppTheme.card,
                      borderRadius: BorderRadius.circular(22),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (final (i, p) in _prices.indexed)
                            ListTile(
                              title: Text(
                                '${p.drinkName}, ${sizeLabel(p.sizeMl)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(p.category.label),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    mwk(p.priceMwk),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: Strings.delete,
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                    onPressed: () =>
                                        setState(() => _prices.removeAt(i)),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _addPrice,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.ink,
                      side: const BorderSide(color: AppTheme.line),
                      minimumSize: const Size.fromHeight(48),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      Strings.addDrink,
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    Strings.shownUnverified,
                    style: TextStyle(fontSize: 13, color: AppTheme.muted),
                  ),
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
                label: Strings.addSpot,
                subtitle: ready ? null : Strings.needVenueName,
                busy: _saving,
                onPressed: ready ? _save : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
