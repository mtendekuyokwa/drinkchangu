import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../common/models/drink_category.dart';
import '../../common/widgets/ink_button.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../functions/venues_api.dart';

/// "What did it cost?": drink, kind, size and price.
Future<PriceDraft?> showPriceSheet(BuildContext context, {String? venueName}) =>
    showModalBottomSheet<PriceDraft>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PriceSheet(venueName: venueName),
    );

class _PriceSheet extends StatefulWidget {
  const _PriceSheet({this.venueName});

  final String? venueName;

  @override
  State<_PriceSheet> createState() => _PriceSheetState();
}

class _PriceSheetState extends State<_PriceSheet> {
  final _name = TextEditingController();
  final _size = TextEditingController(text: '750');
  final _price = TextEditingController();
  DrinkCategory _category = DrinkCategory.gin;

  @override
  void dispose() {
    _name.dispose();
    _size.dispose();
    _price.dispose();
    super.dispose();
  }

  PriceDraft? get _draft {
    final size = int.tryParse(_size.text);
    final price = int.tryParse(_price.text);
    if (_name.text.trim().length < 2 ||
        size == null ||
        size < 50 ||
        price == null ||
        price <= 0) {
      return null;
    }
    return PriceDraft(
      drinkName: _name.text.trim(),
      category: _category,
      sizeMl: size,
      priceMwk: price,
    );
  }

  InputDecoration _decoration(String label, {String? hint}) => InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: AppTheme.card,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide.none,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.venueName != null)
              Text(
                widget.venueName!,
                style: const TextStyle(fontSize: 13, color: AppTheme.muted),
              ),
            const Text(
              Strings.priceMwk,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              autofocus: true,
              maxLength: 60,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              decoration: _decoration(
                Strings.drinkNameLabel,
                hint: Strings.drinkNameHint,
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in DrinkCategory.values)
                  ChoiceChip(
                    label: Text(c.label),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                    showCheckmark: false,
                    selectedColor: AppTheme.ink,
                    backgroundColor: AppTheme.card,
                    side: BorderSide(
                      color: _category == c ? AppTheme.ink : AppTheme.line,
                    ),
                    shape: const StadiumBorder(),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _category == c ? AppTheme.card : AppTheme.ink,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _size,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() {}),
                    decoration: _decoration(Strings.sizeMl),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() {}),
                    decoration: _decoration(Strings.priceMwk),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            InkButton(
              label: Strings.save,
              icon: Icons.check_rounded,
              onPressed: draft == null
                  ? null
                  : () => Navigator.pop(context, draft),
            ),
          ],
        ),
      ),
    );
  }
}
