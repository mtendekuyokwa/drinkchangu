import 'package:flutter/material.dart';

import '../../common/widgets/headline.dart';
import '../../common/widgets/ink_button.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';

/// "Stop this pool?". Answers the reason code, '' for no reason, or null to
/// keep it going.
Future<String?> showStopPoolSheet(BuildContext context, {required int people}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _StopPoolSheet(people: people),
  );
}

class _StopPoolSheet extends StatefulWidget {
  const _StopPoolSheet({required this.people});

  final int people;

  @override
  State<_StopPoolSheet> createState() => _StopPoolSheetState();
}

class _StopPoolSheetState extends State<_StopPoolSheet> {
  String? _reason;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.gutter,
          0,
          AppSizes.gutter,
          16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Headline(
              light: Strings.stopThis,
              bold: Strings.poolQ,
              size: 34,
            ),
            const SizedBox(height: 12),
            Text(
              Strings.stopBody(widget.people),
              style: const TextStyle(
                fontSize: 14,
                height: 1.4,
                color: AppTheme.muted,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              Strings.stopReasonPrompt,
              style: TextStyle(fontSize: 13, color: AppTheme.muted),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final MapEntry(key: code, value: label)
                    in Strings.stopReasons.entries)
                  ChoiceChip(
                    label: Text(label),
                    selected: _reason == code,
                    onSelected: (on) =>
                        setState(() => _reason = on ? code : null),
                    showCheckmark: false,
                    selectedColor: AppTheme.butter,
                    backgroundColor: AppTheme.card,
                    side: BorderSide(
                      color: _reason == code ? AppTheme.butter : AppTheme.line,
                    ),
                    shape: const StadiumBorder(),
                    labelStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.ink,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            InkButton(
              label: Strings.stopNow,
              icon: Icons.block_rounded,
              background: AppTheme.danger,
              accent: AppTheme.card,
              onPressed: () => Navigator.pop(context, _reason ?? ''),
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.ink,
                  minimumSize: const Size(48, 48),
                ),
                child: const Text(
                  Strings.keepGoing,
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
