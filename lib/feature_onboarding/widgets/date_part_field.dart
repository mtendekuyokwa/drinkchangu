import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';

/// One big numeric box of the birthday (day, month or year). The focused box
/// gets the heavy ink border.
class DatePartField extends StatelessWidget {
  const DatePartField({
    super.key,
    required this.label,
    required this.controller,
    required this.maxLength,
    required this.onChanged,
    this.focusNode,
    this.autofocus = false,
    this.textInputAction = TextInputAction.next,
  });

  final String label;
  final TextEditingController controller;
  final int maxLength;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;
  final bool autofocus;
  final TextInputAction textInputAction;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusField),
      borderSide: BorderSide(color: color, width: width),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 6),
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppTheme.muted),
          ),
        ),
        TextField(
          controller: controller,
          focusNode: focusNode,
          autofocus: autofocus,
          onChanged: onChanged,
          keyboardType: TextInputType.number,
          textInputAction: textInputAction,
          textAlign: TextAlign.center,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(maxLength),
          ],
          style: const TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w700,
            color: AppTheme.ink,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppTheme.card,
            semanticCounterText: label,
            contentPadding: const EdgeInsets.symmetric(vertical: 18),
            enabledBorder: border(AppTheme.line, 1),
            focusedBorder: border(AppTheme.ink, 2),
          ),
        ),
      ],
    );
  }
}
