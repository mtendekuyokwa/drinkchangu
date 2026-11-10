import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_theme.dart';
import '../../constants/strings.dart';

/// Asks for one line of text. The dialog owns its controller, so it stays
/// valid while the dialog animates away. Answers the trimmed text, or null.
Future<String?> showTextPrompt(
  BuildContext context, {
  required String title,
  String? body,
  String? hint,
  String initial = '',
  String? suffix,
  int? maxLength,
  TextInputType? keyboardType,
  List<TextInputFormatter>? inputFormatters,
  TextCapitalization capitalization = TextCapitalization.none,
  String confirmLabel = Strings.save,
  Color confirmColor = AppTheme.ink,
  bool Function(String text)? canConfirm,
}) async {
  final text = await showDialog<String>(
    context: context,
    builder: (_) => _TextPrompt(
      title: title,
      body: body,
      hint: hint,
      initial: initial,
      suffix: suffix,
      maxLength: maxLength,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      capitalization: capitalization,
      confirmLabel: confirmLabel,
      confirmColor: confirmColor,
      canConfirm: canConfirm ?? (t) => t.trim().isNotEmpty,
    ),
  );
  final trimmed = text?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

class _TextPrompt extends StatefulWidget {
  const _TextPrompt({
    required this.title,
    required this.body,
    required this.hint,
    required this.initial,
    required this.suffix,
    required this.maxLength,
    required this.keyboardType,
    required this.inputFormatters,
    required this.capitalization,
    required this.confirmLabel,
    required this.confirmColor,
    required this.canConfirm,
  });

  final String title;
  final String? body;
  final String? hint;
  final String initial;
  final String? suffix;
  final int? maxLength;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization capitalization;
  final String confirmLabel;
  final Color confirmColor;
  final bool Function(String text) canConfirm;

  @override
  State<_TextPrompt> createState() => _TextPromptState();
}

class _TextPromptState extends State<_TextPrompt> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ok = widget.canConfirm(_controller.text);
    return AlertDialog(
      backgroundColor: AppTheme.canvas,
      title: Text(
        widget.title,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.body != null) ...[
            Text(widget.body!),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _controller,
            autofocus: true,
            maxLength: widget.maxLength,
            keyboardType: widget.keyboardType,
            inputFormatters: widget.inputFormatters,
            textCapitalization: widget.capitalization,
            onChanged: (_) => setState(() {}),
            onSubmitted: (v) {
              if (widget.canConfirm(v)) Navigator.pop(context, v);
            },
            decoration: InputDecoration(
              hintText: widget.hint,
              suffixText: widget.suffix,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: AppTheme.ink),
          child: const Text(Strings.cancel),
        ),
        FilledButton(
          onPressed: ok ? () => Navigator.pop(context, _controller.text) : null,
          style: FilledButton.styleFrom(backgroundColor: widget.confirmColor),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
